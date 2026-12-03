param(
    [Parameter(Mandatory = $true, Position = 0)]
    [string] $Artifact
)

$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$artifactPath = (Resolve-Path -LiteralPath $Artifact).Path
$archive = [System.IO.Compression.ZipFile]::OpenRead($artifactPath)
$nativeCount = 0
$failures = [System.Collections.Generic.List[string]]::new()

try {
    foreach ($entry in $archive.Entries | Where-Object { $_.FullName.EndsWith('.so', [StringComparison]::OrdinalIgnoreCase) }) {
        $nativeCount++
        $stream = $entry.Open()
        try {
            $memory = [System.IO.MemoryStream]::new()
            $stream.CopyTo($memory)
            $bytes = $memory.ToArray()
            $memory.Dispose()
        } finally {
            $stream.Dispose()
        }
        if ($bytes.Length -lt 64 -or $bytes[0] -ne 0x7f -or $bytes[1] -ne 0x45 -or $bytes[2] -ne 0x4c -or $bytes[3] -ne 0x46) {
            $failures.Add("$($entry.FullName): invalid or truncated ELF")
            continue
        }
        if ($bytes[5] -ne 1) {
            $failures.Add("$($entry.FullName): expected little-endian ELF")
            continue
        }

        if ($bytes[4] -eq 2) {
            $programHeaderOffset = [BitConverter]::ToUInt64($bytes, 32)
            $entrySize = [BitConverter]::ToUInt16($bytes, 54)
            $entryCount = [BitConverter]::ToUInt16($bytes, 56)
            $alignOffset = 48
        } elseif ($bytes[4] -eq 1) {
            $programHeaderOffset = [BitConverter]::ToUInt32($bytes, 28)
            $entrySize = [BitConverter]::ToUInt16($bytes, 42)
            $entryCount = [BitConverter]::ToUInt16($bytes, 44)
            $alignOffset = 28
        } else {
            $failures.Add("$($entry.FullName): unsupported ELF class $($bytes[4])")
            continue
        }

        if ($entrySize -lt ($alignOffset + 4) -or ($programHeaderOffset + ($entrySize * $entryCount)) -gt $bytes.Length) {
            $failures.Add("$($entry.FullName): invalid program header table")
            continue
        }
        for ($i = 0; $i -lt $entryCount; $i++) {
            $headerOffset = [int]($programHeaderOffset + ($entrySize * $i))
            if ([BitConverter]::ToUInt32($bytes, $headerOffset) -ne 1) { continue } # PT_LOAD
            $alignment = if ($bytes[4] -eq 2) {
                [BitConverter]::ToUInt64($bytes, $headerOffset + $alignOffset)
            } else {
                [BitConverter]::ToUInt32($bytes, $headerOffset + $alignOffset)
            }
            if ($alignment -lt 16384 -or ($alignment -band ($alignment - 1)) -ne 0) {
                $failures.Add("$($entry.FullName): PT_LOAD alignment $alignment is below 16 KB or not a power of two")
            }
        }
    }
} finally {
    $archive.Dispose()
}

if ($nativeCount -eq 0) { throw "No native .so libraries found in $artifactPath; artifact check is inconclusive." }
if ($failures.Count -gt 0) { throw ($failures -join [Environment]::NewLine) }
Write-Output "16 KB ELF load alignment passed for $nativeCount native libraries in $artifactPath"
