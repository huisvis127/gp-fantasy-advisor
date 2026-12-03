param([Parameter(ValueFromRemainingArguments = $true)] [string[]] $FirebaseArguments)

$ErrorActionPreference = 'Stop'
$taskRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$cliPath = Join-Path $taskRoot '.local/firebase-cli/node_modules/firebase-tools/lib/bin/firebase.js'
if (-not (Test-Path -LiteralPath $cliPath)) { throw 'Install the official firebase-tools package in .local/firebase-cli first.' }
$authDirectory = Join-Path $taskRoot '.local/firebase-auth-polewise-car'
if (-not (Test-Path -LiteralPath $authDirectory)) {
New-Item -ItemType Directory -Force -Path $authDirectory | Out-Null
$authAcl = [Security.AccessControl.DirectorySecurity]::new()
$authAcl.SetAccessRuleProtection($true, $false)
$authIdentity = [Security.Principal.WindowsIdentity]::GetCurrent().User
$authAcl.AddAccessRule([Security.AccessControl.FileSystemAccessRule]::new(
    $authIdentity, 'FullControl', 'ContainerInherit,ObjectInherit', 'None', 'Allow'
))
Set-Acl -LiteralPath $authDirectory -AclObject $authAcl
}
$previousConfigDirectory = $env:XDG_CONFIG_HOME
try {
    # Isolate credentials from unrelated projects and keep them Git-ignored.
    $env:XDG_CONFIG_HOME = $authDirectory
    & node $cliPath @FirebaseArguments
    if ($LASTEXITCODE -ne 0) { throw "Firebase CLI exited with code $LASTEXITCODE." }
} finally {
    if ($null -eq $previousConfigDirectory) {
        Remove-Item Env:XDG_CONFIG_HOME -ErrorAction SilentlyContinue
    } else {
        $env:XDG_CONFIG_HOME = $previousConfigDirectory
    }
}
