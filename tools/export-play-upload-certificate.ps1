param(
    [string] $OutputPath,
    [string] $KeytoolPath
)

$ErrorActionPreference = 'Stop'
$taskRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
if (-not $OutputPath) { $OutputPath = Join-Path $taskRoot 'dist/play-upload-certificate.pem' }
$propertiesPath = Join-Path $taskRoot 'android/key.properties'
if (-not (Test-Path -LiteralPath $propertiesPath)) { throw 'Missing private signing configuration.' }
$properties = @{}
foreach ($line in [IO.File]::ReadAllLines($propertiesPath)) {
    if ($line -match '^\s*([^#][^=]*)=(.*)$') { $properties[$matches[1].Trim()] = $matches[2].Trim() }
}
foreach ($name in @('storeFile', 'storePassword', 'keyAlias')) {
    if (-not $properties[$name]) { throw "Signing configuration is missing '$name'." }
}
$keyPath = if ([IO.Path]::IsPathRooted($properties.storeFile)) {
    $properties.storeFile
} else { Join-Path (Join-Path $taskRoot 'android/app') $properties.storeFile }
if (-not (Test-Path -LiteralPath $keyPath)) { throw 'Upload keystore not found.' }
if (-not $KeytoolPath) {
    $jdkDirectory = if ($env:JAVA_HOME) { $env:JAVA_HOME } else { Join-Path $env:ProgramFiles 'Android/Android Studio/jbr' }
    $KeytoolPath = Join-Path $jdkDirectory 'bin/keytool.exe'
}
if (-not (Test-Path -LiteralPath $KeytoolPath)) { throw 'Official JDK keytool not found.' }
New-Item -ItemType Directory -Force -Path (Split-Path -Parent $OutputPath) | Out-Null
$secretPath = Join-Path $env:TEMP ([guid]::NewGuid().ToString() + '.txt')
$identity = [Security.Principal.WindowsIdentity]::GetCurrent().Name
New-Item -ItemType File -Path $secretPath | Out-Null
$acl = Get-Acl -LiteralPath $secretPath
$acl.SetAccessRuleProtection($true, $false)
$acl.SetOwner([Security.Principal.NTAccount]::new($identity))
$acl.SetAccessRule([Security.AccessControl.FileSystemAccessRule]::new($identity, 'FullControl', 'Allow'))
Set-Acl -LiteralPath $secretPath -AclObject $acl
try {
    [IO.File]::WriteAllText($secretPath, $properties.storePassword, [Text.Encoding]::ASCII)
    $keytoolOutput = & $KeytoolPath -exportcert -rfc -alias $properties.keyAlias -keystore $keyPath -storepass:file $secretPath -file $OutputPath 2>&1
    if ($LASTEXITCODE -ne 0) { throw 'Cannot export upload certificate: check the keystore, alias and private password.' }
    if (-not ([IO.File]::ReadAllText($OutputPath).Contains('-----BEGIN CERTIFICATE-----'))) {
        throw 'The exported public certificate is not valid PEM.'
    }
} finally {
    Remove-Item -LiteralPath $secretPath -Force -ErrorAction SilentlyContinue
    $properties.Clear()
}
Write-Output "Public upload certificate exported: $OutputPath"
