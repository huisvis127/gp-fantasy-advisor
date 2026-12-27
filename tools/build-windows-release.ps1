param(
    [string] $FlutterExecutable = 'flutter',
    [string] $MakeAppxExecutable = '',
    [switch] $SkipBuild
)

$ErrorActionPreference = 'Stop'
$repoRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$pubspec = Get-Content -LiteralPath (Join-Path $repoRoot 'pubspec.yaml') -Raw
if ($pubspec -notmatch '(?m)^version:\s*(\d+)\.(\d+)\.(\d+)\+(\d+)\s*$') {
    throw 'Could not read a release version in major.minor.patch+build form from pubspec.yaml.'
}
$version = "$($matches[1]).$($matches[2]).$($matches[3])"
$packageVersion = "$($matches[1]).$($matches[2]).$($matches[3]).$($matches[4])"
$buildNumber = $matches[4]
$packageName = 'PolewiseCar.F1FantasyAdvisor'
$publisher = 'CN=PolewiseCar'
$aumid = 'PolewiseCar.F1FantasyAdvisor'
$toastClsid = '6bf5641c-ea86-41c4-9ca1-f5039f258019'
$exeName = 'PolewiseCar.exe'
$outputDir = Join-Path $repoRoot 'dist\windows'
$buildDir = Join-Path $repoRoot 'build\windows\x64\runner\Release'
$stageDir = Join-Path $repoRoot 'build\windows\msix-staging'

if (-not $MakeAppxExecutable) {
    $sdkBin = Join-Path ${env:ProgramFiles(x86)} 'Windows Kits\10\bin'
    $MakeAppxExecutable = Get-ChildItem -LiteralPath $sdkBin -Filter MakeAppx.exe -Recurse -ErrorAction SilentlyContinue |
        Where-Object { $_.Directory.Name -eq 'x64' } |
        Sort-Object FullName -Descending |
        Select-Object -ExpandProperty FullName -First 1
}
if (-not $MakeAppxExecutable -or -not (Test-Path -LiteralPath $MakeAppxExecutable)) {
    throw 'MakeAppx.exe was not found. Install the Windows 10/11 SDK or pass -MakeAppxExecutable.'
}

if (-not $SkipBuild) {
    if (-not (Get-Command $FlutterExecutable -ErrorAction SilentlyContinue)) {
        throw "Flutter executable not found: $FlutterExecutable"
    }
    Push-Location $repoRoot
    try {
        & $FlutterExecutable build windows --release
        if ($LASTEXITCODE -ne 0) { throw "Flutter Windows release build failed with exit code $LASTEXITCODE" }
    } finally {
        Pop-Location
    }
}

if (-not (Test-Path -LiteralPath (Join-Path $buildDir $exeName))) {
    throw "Flutter completed without creating $buildDir\$exeName"
}
$builtVersion = (Get-Item -LiteralPath (Join-Path $buildDir $exeName)).VersionInfo.ProductVersion
if ($builtVersion -ne "$version+$buildNumber") {
    throw "The Windows executable version ($builtVersion) does not match pubspec.yaml ($version+$buildNumber). Rebuild before packaging."
}
$generatedConfigPath = Join-Path $repoRoot 'windows\flutter\ephemeral\generated_config.cmake'
if (-not (Test-Path -LiteralPath $generatedConfigPath)) {
    throw 'Missing Flutter build configuration. Rebuild the normal Windows app before packaging.'
}
$generatedConfig = Get-Content -LiteralPath $generatedConfigPath -Raw
if ($generatedConfig -notmatch '"FLUTTER_TARGET=([^"]+)"' -or
    ($matches[1] -replace '[\\/]+', '/') -ne 'lib/main.dart') {
    throw 'Only the production entrypoint lib/main.dart can be packaged. Rebuild the normal app first.'
}
if (-not (Test-Path -LiteralPath (Join-Path $repoRoot 'assets\app_icon.png'))) {
    throw 'Missing assets/app_icon.png, required for package branding.'
}

$null = New-Item -ItemType Directory -Path $outputDir -Force
$portableDir = Join-Path $outputDir "PolewiseCar-$version-windows-x64"
$windowsBuildRoot = Join-Path $repoRoot 'build\windows'
$outputDirResolved = (Resolve-Path -LiteralPath $outputDir).Path
$buildRootResolved = (Resolve-Path -LiteralPath $windowsBuildRoot).Path

function Remove-GeneratedDirectorySafely([string] $TargetPath, [string] $ExpectedParent, [string] $ExpectedLeaf) {
    $parentResolved = (Resolve-Path -LiteralPath $ExpectedParent).Path
    $expectedPath = [IO.Path]::GetFullPath((Join-Path $parentResolved $ExpectedLeaf))
    $targetFullPath = [IO.Path]::GetFullPath($TargetPath)
    if (-not [string]::Equals($targetFullPath, $expectedPath, [StringComparison]::OrdinalIgnoreCase)) {
        throw "Refusing to remove an unexpected generated directory: $targetFullPath"
    }
    if (Test-Path -LiteralPath $targetFullPath) {
        $item = Get-Item -LiteralPath $targetFullPath -Force
        if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
            throw "Refusing to recursively remove a reparse point: $targetFullPath"
        }
        $resolvedTarget = (Resolve-Path -LiteralPath $targetFullPath).Path
        if (-not [string]::Equals($resolvedTarget, $expectedPath, [StringComparison]::OrdinalIgnoreCase)) {
            throw "Refusing to recursively remove a redirected path: $resolvedTarget"
        }
        Remove-Item -LiteralPath $resolvedTarget -Recurse -Force
    }
}

Remove-GeneratedDirectorySafely $portableDir $outputDirResolved "PolewiseCar-$version-windows-x64"
$null = New-Item -ItemType Directory -Path $portableDir -Force
Copy-Item -Path (Join-Path $buildDir '*') -Destination $portableDir -Recurse -Force
$stageDir = Join-Path $buildRootResolved 'msix-staging'
Remove-GeneratedDirectorySafely $stageDir $buildRootResolved 'msix-staging'

function Get-VcRuntimeDirectory {
    $redistRoots = [System.Collections.Generic.List[string]]::new()
    if ($env:VCToolsRedistDir) { $redistRoots.Add($env:VCToolsRedistDir) }
    if ($env:VCINSTALLDIR) { $redistRoots.Add((Join-Path $env:VCINSTALLDIR 'Redist\MSVC')) }
    $vswhereCandidates = @(
        (Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'),
        (Join-Path $env:ProgramFiles 'Microsoft Visual Studio\Installer\vswhere.exe')
    )
    foreach ($vswhere in $vswhereCandidates) {
        if (Test-Path -LiteralPath $vswhere) {
            $vsInstall = & $vswhere -latest -products '*' -property installationPath
            if ($vsInstall) { $redistRoots.Add((Join-Path $vsInstall 'VC\Redist\MSVC')) }
            break
        }
    }
    foreach ($redistRoot in $redistRoots) {
        if (-not (Test-Path -LiteralPath $redistRoot)) { continue }
        $runtimeNames = @('msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll')
        # The installed toolset may be newer than VS 2022 (VC143).
        # Accept only release CRT directories for x64 with all required DLLs.
        $versionDirectories = Get-ChildItem -LiteralPath $redistRoot -Directory -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -match '^\d+\.\d+(\.\d+){0,2}$' } |
            Sort-Object { [version]$_.Name } -Descending
        $candidates = @($redistRoot)
        foreach ($rootPath in (@($redistRoot) + @($versionDirectories.FullName))) {
            if (-not $rootPath) { continue }
            $arch = Join-Path $rootPath 'x64'
            $candidates += @(Get-ChildItem -LiteralPath $arch -Directory -ErrorAction SilentlyContinue |
                Where-Object { $_.Name -match '^Microsoft\.VC14[0-9]\.CRT$' } |
                Sort-Object Name -Descending | Select-Object -ExpandProperty FullName)
        }
        foreach ($candidate in $candidates) {
            $missing = @($runtimeNames | Where-Object {
                -not (Test-Path -LiteralPath (Join-Path $candidate $_))
            })
            if ($missing.Count -eq 0) { return $candidate }
        }
    }
    return $null
}

function Add-VcRuntimeDlls([string] $DestinationDirectory, [string] $RuntimeDirectory) {
    $runtimeNames = @('msvcp140.dll', 'vcruntime140.dll', 'vcruntime140_1.dll')
    $missing = @($runtimeNames | Where-Object { -not (Test-Path -LiteralPath (Join-Path $DestinationDirectory $_)) })
    if ($missing.Count -eq 0) { return }
    if (-not $RuntimeDirectory) {
        throw 'The release is missing Visual C++ runtime DLLs and no x64 Visual Studio redistributable folder was found.'
    }
    foreach ($name in $missing) {
        $source = Join-Path $RuntimeDirectory $name
        if (-not (Test-Path -LiteralPath $source)) { throw "Required Visual C++ runtime DLL is missing: $source" }
        Copy-Item -LiteralPath $source -Destination (Join-Path $DestinationDirectory $name) -Force
    }
}

$vcRuntimeDirectory = Get-VcRuntimeDirectory
Add-VcRuntimeDlls $portableDir $vcRuntimeDirectory
$readme = @"
Polewise car $version para Windows x64

Ejecuta PolewiseCar.exe desde esta carpeta. Conserva juntos el EXE, las DLL y la carpeta data.
Para el acceso a F1 Fantasy se necesita Microsoft Edge WebView2 Runtime:
https://developer.microsoft.com/microsoft-edge/webview2/

Esta versión portátil permite usar la aplicación sin instalarla. Los recordatorios programados
requieren la versión instalada como MSIX firmado. El diagnóstico local está disponible;
Firebase Analytics y Crashlytics no están disponibles en Windows.
La cuenta y las preferencias se guardan en el perfil del usuario de Windows.
"@
Set-Content -LiteralPath (Join-Path $portableDir 'LEEME.txt') -Value $readme -Encoding UTF8
$portableZip = Join-Path $outputDir "PolewiseCar-$version-windows-x64-portable.zip"
if (Test-Path -LiteralPath $portableZip) { Remove-Item -LiteralPath $portableZip -Force }
Compress-Archive -LiteralPath $portableDir -DestinationPath $portableZip -CompressionLevel Optimal

$null = New-Item -ItemType Directory -Path $stageDir -Force
Copy-Item -Path (Join-Path $buildDir '*') -Destination $stageDir -Recurse -Force
Add-VcRuntimeDlls $stageDir $vcRuntimeDirectory
$assetDir = Join-Path $stageDir 'Assets'
$null = New-Item -ItemType Directory -Path $assetDir -Force

Add-Type -AssemblyName System.Drawing
$sourceIcon = [System.Drawing.Image]::FromFile((Join-Path $repoRoot 'assets\app_icon.png'))
try {
    foreach ($asset in @(@{ Name = 'StoreLogo.png'; Size = 50 }, @{ Name = 'Square44x44Logo.png'; Size = 44 }, @{ Name = 'Square150x150Logo.png'; Size = 150 })) {
        $bitmap = [System.Drawing.Bitmap]::new($asset.Size, $asset.Size)
        try {
            $graphics = [System.Drawing.Graphics]::FromImage($bitmap)
            try {
                $graphics.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
                $graphics.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::HighQuality
                $graphics.DrawImage($sourceIcon, 0, 0, $asset.Size, $asset.Size)
                $bitmap.Save((Join-Path $assetDir $asset.Name), [System.Drawing.Imaging.ImageFormat]::Png)
            } finally { $graphics.Dispose() }
        } finally { $bitmap.Dispose() }
    }
} finally { $sourceIcon.Dispose() }

$manifest = @'
<?xml version="1.0" encoding="utf-8"?>
<Package xmlns="http://schemas.microsoft.com/appx/manifest/foundation/windows10"
         xmlns:uap="http://schemas.microsoft.com/appx/manifest/uap/windows10"
         xmlns:desktop="http://schemas.microsoft.com/appx/manifest/desktop/windows10"
         xmlns:com="http://schemas.microsoft.com/appx/manifest/com/windows10"
         xmlns:rescap="http://schemas.microsoft.com/appx/manifest/foundation/windows10/restrictedcapabilities"
         IgnorableNamespaces="uap desktop com rescap">
  <Identity Name="__PACKAGE_NAME__" Publisher="__PUBLISHER__" Version="__PACKAGE_VERSION__" ProcessorArchitecture="x64" />
  <Properties>
    <DisplayName>Polewise car</DisplayName>
    <PublisherDisplayName>Polewise car</PublisherDisplayName>
    <Description>Asesor no oficial para F1 Fantasy</Description>
    <Logo>Assets\StoreLogo.png</Logo>
  </Properties>
  <Dependencies>
    <TargetDeviceFamily Name="Windows.Desktop" MinVersion="10.0.17763.0" MaxVersionTested="10.0.26100.0" />
  </Dependencies>
  <Resources><Resource Language="en-us" /></Resources>
  <Applications>
    <Application Id="F1FantasyAdvisor" Executable="PolewiseCar.exe" EntryPoint="Windows.FullTrustApplication">
      <uap:VisualElements DisplayName="Polewise car" Description="Asesor no oficial para F1 Fantasy" BackgroundColor="transparent" Square44x44Logo="Assets\Square44x44Logo.png" Square150x150Logo="Assets\Square150x150Logo.png" />
      <Extensions>
        <desktop:Extension Category="windows.toastNotificationActivation">
          <desktop:ToastNotificationActivation ToastActivatorCLSID="__TOAST_CLSID__" />
        </desktop:Extension>
        <com:Extension Category="windows.comServer">
          <com:ComServer>
            <com:ExeServer Executable="PolewiseCar.exe" DisplayName="Polewise car notification activator">
              <com:Class Id="__TOAST_CLSID__" DisplayName="Polewise car notification activator" />
            </com:ExeServer>
          </com:ComServer>
        </com:Extension>
      </Extensions>
    </Application>
  </Applications>
  <Capabilities>
    <rescap:Capability Name="runFullTrust" />
  </Capabilities>
</Package>
'@
$manifest = $manifest.Replace('__PACKAGE_NAME__', $packageName)
$manifest = $manifest.Replace('__PUBLISHER__', $publisher)
$manifest = $manifest.Replace('__PACKAGE_VERSION__', $packageVersion)
$manifest = $manifest.Replace('__TOAST_CLSID__', $toastClsid)
$manifestPath = Join-Path $stageDir 'AppxManifest.xml'
Set-Content -LiteralPath $manifestPath -Value $manifest -Encoding UTF8
[xml] $parsedManifest = Get-Content -LiteralPath $manifestPath -Raw
$packagePath = Join-Path $outputDir "PolewiseCar-$version-windows-x64-unsigned.msix"
if (Test-Path -LiteralPath $packagePath) { Remove-Item -LiteralPath $packagePath -Force }
& $MakeAppxExecutable pack /d $stageDir /p $packagePath /o
if ($LASTEXITCODE -ne 0) { throw "MakeAppx failed with exit code $LASTEXITCODE" }

Write-Output "Portable package: $portableZip"
Write-Output "Unsigned MSIX: $packagePath"
Write-Output "MSIX identity: $packageName / $publisher; AUMID configured in app: $aumid; toast CLSID: $toastClsid"
Write-Output "Build number: $buildNumber"
