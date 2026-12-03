param(
    [string] $FlutterExecutable = 'D:\temp\codex-flutter-sdk\bin\flutter.bat'
)

$ErrorActionPreference = 'Stop'
$repoRoot = Resolve-Path (Join-Path $PSScriptRoot '..')
$configPaths = @(
    (Join-Path $repoRoot 'android\app\google-services.json'),
    (Join-Path $repoRoot 'android\app\src\release\google-services.json')
)
$configPath = $configPaths | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if (-not $configPath) {
    throw 'Missing Firebase config. Add a console-generated google-services.json for com.polewisecar.fantasy.'
}
$config = Get-Content -LiteralPath $configPath -Raw | ConvertFrom-Json
if (-not ($config.client | Where-Object { $_.client_info.android_client_info.package_name -eq 'com.polewisecar.fantasy' })) {
    throw "Firebase config '$configPath' has no client for com.polewisecar.fantasy."
}

$propertiesPath = Join-Path $repoRoot 'android\key.properties'
if (-not (Test-Path -LiteralPath $propertiesPath)) {
    throw 'Missing android/key.properties. Run tools/prepare-play-signing.ps1 to create a private upload key.'
}
$properties = @{}
Get-Content -LiteralPath $propertiesPath | ForEach-Object {
    if ($_ -match '^\s*([^#][^=]*)=(.*)$') { $properties[$matches[1].Trim()] = $matches[2].Trim() }
}
foreach ($name in @('storeFile', 'storePassword', 'keyAlias', 'keyPassword')) {
    if (-not $properties[$name]) { throw "android/key.properties is missing '$name'." }
}
$keystorePath = if ([IO.Path]::IsPathRooted($properties.storeFile)) {
    $properties.storeFile
} else {
    Join-Path (Join-Path $repoRoot 'android\app') $properties.storeFile
}
if (-not (Test-Path -LiteralPath $keystorePath)) { throw "Upload keystore not found at '$keystorePath'." }
if (-not (Test-Path -LiteralPath $FlutterExecutable)) { throw "Flutter executable not found: $FlutterExecutable" }

$certificatePath = Join-Path $repoRoot 'dist/play-upload-certificate.pem'
& (Join-Path $PSScriptRoot 'export-play-upload-certificate.ps1') -OutputPath $certificatePath

Push-Location $repoRoot
$previousStoreRelease = $env:ORG_GRADLE_PROJECT_storeRelease
$env:ORG_GRADLE_PROJECT_storeRelease = 'true'
try {
    & $FlutterExecutable build appbundle --release
    if ($LASTEXITCODE -ne 0) { throw "Flutter store build failed with exit code $LASTEXITCODE" }
} finally {
    if ($null -eq $previousStoreRelease) {
        Remove-Item Env:ORG_GRADLE_PROJECT_storeRelease -ErrorAction SilentlyContinue
    } else {
        $env:ORG_GRADLE_PROJECT_storeRelease = $previousStoreRelease
    }
    Pop-Location
}

$bundlePath = Join-Path $repoRoot 'build\app\outputs\bundle\release\app-release.aab'
if (-not (Test-Path -LiteralPath $bundlePath)) { throw 'Flutter completed without creating the expected Play App Bundle.' }
& (Join-Path $PSScriptRoot 'check-play-bundle.ps1') -BundlePath $bundlePath -UploadCertificatePath $certificatePath
& (Join-Path $PSScriptRoot 'check-android-jni-abi.ps1') -MappingPath (Join-Path $repoRoot 'build/app/outputs/mapping/release/mapping.txt')
Write-Output "Store bundle created: $bundlePath"
