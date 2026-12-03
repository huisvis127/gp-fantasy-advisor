param(
    [Parameter(Mandatory = $true)] [string] $BundlePath,
    [Parameter(Mandatory = $true)] [string] $UploadCertificatePath,
    [string] $JarsignerPath
)

$ErrorActionPreference = 'Stop'
$bundle = (Resolve-Path -LiteralPath $BundlePath).Path
$certificate = [Security.Cryptography.X509Certificates.X509Certificate2]::CreateFromPem(
    [IO.File]::ReadAllText((Resolve-Path -LiteralPath $UploadCertificatePath).Path)
)
if (-not $JarsignerPath) {
    $jdkDirectory = if ($env:JAVA_HOME) { $env:JAVA_HOME } else { Join-Path $env:ProgramFiles 'Android/Android Studio/jbr' }
    $JarsignerPath = Join-Path $jdkDirectory 'bin/jarsigner.exe'
}
if (-not (Test-Path -LiteralPath $JarsignerPath)) { throw 'Official JDK jarsigner not found.' }
$verification = & $JarsignerPath '-J-Duser.language=en' '-J-Duser.country=US' -verify $bundle 2>&1
if ($LASTEXITCODE -ne 0 -or ($verification -join "`n") -notmatch 'jar verified\.' -or ($verification -join "`n") -match 'unsigned entries') {
    throw 'App Bundle signature verification failed, or the bundle contains unsigned entries.'
}
Add-Type -AssemblyName System.IO.Compression.FileSystem
Add-Type -AssemblyName System.Security.Cryptography.Pkcs
$archive = [IO.Compression.ZipFile]::OpenRead($bundle)
try {
    foreach ($entry in @('BundleConfig.pb', 'base/manifest/AndroidManifest.xml')) {
        if (-not $archive.GetEntry($entry)) { throw "Not an Android App Bundle: missing $entry." }
    }
    $signatures = @($archive.Entries | Where-Object { $_.FullName -match '^META-INF/[^/]+\.(RSA|DSA|EC)$' })
    if ($signatures.Count -ne 1) { throw 'Expected exactly one upload signer.' }
    $stream = $signatures[0].Open()
    $memory = [IO.MemoryStream]::new()
    try { $stream.CopyTo($memory) } finally { $stream.Dispose() }
    $cms = [Security.Cryptography.Pkcs.SignedCms]::new()
    $cms.Decode($memory.ToArray())
    $memory.Dispose()
    if ($cms.SignerInfos.Count -ne 1) { throw 'Expected one certificate signer.' }
    $actualCertificate = $cms.SignerInfos[0].Certificate
    if ($actualCertificate.GetCertHashString([Security.Cryptography.HashAlgorithmName]::SHA256) -ne $certificate.GetCertHashString([Security.Cryptography.HashAlgorithmName]::SHA256)) {
        throw 'The bundle signer does not match the private upload key certificate.'
    }
    if ($actualCertificate.Subject -match 'CN=Android Debug') { throw 'Debug-signed bundles cannot be submitted to Play.' }
} finally { $archive.Dispose(); $certificate.Dispose() }
& (Join-Path $PSScriptRoot 'check-android-elf-16k.ps1') $bundle
Write-Output 'Bundle structure, JAR signature, upload certificate and native ELF alignment verified.'
Write-Output ('SHA-256: ' + (Get-FileHash -LiteralPath $bundle -Algorithm SHA256).Hash)
Write-Output 'Confirm package, version, generated APK alignment and delivery in Play Console before release.'
