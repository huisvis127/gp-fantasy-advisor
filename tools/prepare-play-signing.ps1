param(
    [string] $KeytoolPath
)

$ErrorActionPreference = 'Stop'
$androidDir = Join-Path $PSScriptRoot '..\android' | Resolve-Path
$keystorePath = Join-Path $androidDir 'upload-keystore.jks'
$propertiesPath = Join-Path $androidDir 'key.properties'

if ((Test-Path -LiteralPath $keystorePath) -or (Test-Path -LiteralPath $propertiesPath)) {
    throw 'Signing files already exist. This script will not replace or regenerate an upload key.'
}

if (-not $KeytoolPath) {
    $keytool = Get-Command keytool.exe, keytool -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($keytool) { $KeytoolPath = $keytool.Source }
}
if (-not $KeytoolPath) {
    $javaHomes = @(
        $env:JAVA_HOME,
        (Join-Path $env:ProgramFiles 'Android\Android Studio\jbr'),
        (Join-Path $env:ProgramFiles 'Eclipse Adoptium')
    ) | Where-Object { $_ }
    foreach ($javaHome in $javaHomes) {
        $candidate = Join-Path $javaHome 'bin\keytool.exe'
        if (Test-Path -LiteralPath $candidate) { $KeytoolPath = $candidate; break }
        $nested = Get-ChildItem -LiteralPath $javaHome -Filter keytool.exe -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($nested) { $KeytoolPath = $nested.FullName; break }
    }
}
if (-not $KeytoolPath -or -not (Test-Path -LiteralPath $KeytoolPath)) {
    throw 'keytool was not found. Install a JDK or pass -KeytoolPath with the official JDK keytool.exe path.'
}

$bytes = New-Object byte[] 48
[System.Security.Cryptography.RandomNumberGenerator]::Fill($bytes)
$password = [Convert]::ToBase64String($bytes).TrimEnd('=').Replace('+', 'A').Replace('/', 'B')
$secretFile = Join-Path $env:TEMP ([guid]::NewGuid().ToString() + '.txt')
$secretAcl = Get-Acl $env:TEMP
$secretAcl.SetAccessRuleProtection($true, $false)
$identity = [System.Security.Principal.WindowsIdentity]::GetCurrent().Name
$secretAcl.SetOwner([System.Security.Principal.NTAccount]::new($identity))
$secretAcl.SetAccessRule([System.Security.AccessControl.FileSystemAccessRule]::new(
    $identity, 'FullControl', 'Allow'
))
New-Item -ItemType File -Path $secretFile | Out-Null
Set-Acl -LiteralPath $secretFile -AclObject $secretAcl
[System.IO.File]::WriteAllText($secretFile, $password, [System.Text.Encoding]::ASCII)

try {
    & $KeytoolPath -genkeypair -v -keystore $keystorePath -storetype JKS -alias upload `
        -keyalg RSA -keysize 4096 -validity 10000 -dname 'CN=Polewise car Upload' `
        -storepass:file $secretFile -keypass:file $secretFile
    if ($LASTEXITCODE -ne 0) { throw "keytool failed with exit code $LASTEXITCODE" }

    $properties = @"
storeFile=../upload-keystore.jks
storePassword=$password
keyAlias=upload
keyPassword=$password
"@
    [System.IO.File]::WriteAllText($propertiesPath, $properties, [System.Text.Encoding]::ASCII)
    $privateAcl = Get-Acl $propertiesPath
    $privateAcl.SetAccessRuleProtection($true, $false)
    $privateAcl.SetOwner([System.Security.Principal.NTAccount]::new($identity))
    $privateAcl.SetAccessRule([System.Security.AccessControl.FileSystemAccessRule]::new(
        $identity, 'FullControl', 'Allow'
    ))
    Set-Acl -LiteralPath $propertiesPath -AclObject $privateAcl

    $keyAcl = Get-Acl $keystorePath
    $keyAcl.SetAccessRuleProtection($true, $false)
    $keyAcl.SetOwner([System.Security.Principal.NTAccount]::new($identity))
    $keyAcl.SetAccessRule([System.Security.AccessControl.FileSystemAccessRule]::new(
        $identity, 'FullControl', 'Allow'
    ))
    Set-Acl -LiteralPath $keystorePath -AclObject $keyAcl
} catch {
    Remove-Item -LiteralPath $keystorePath, $propertiesPath -Force -ErrorAction SilentlyContinue
    throw
} finally {
    Remove-Item -LiteralPath $secretFile -Force -ErrorAction SilentlyContinue
    [Array]::Clear($bytes, 0, $bytes.Length)
    $password = $null
}

Write-Output 'Created a local Play upload key and android/key.properties. Back up both files securely; never commit them.'
