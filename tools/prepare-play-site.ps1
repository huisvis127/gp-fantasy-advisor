$ErrorActionPreference = 'Stop'
$taskProjectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$taskSiteDirectory = Join-Path $taskProjectRoot 'docs/play/site'
New-Item -ItemType Directory -Force -Path $taskSiteDirectory | Out-Null
Copy-Item -LiteralPath (Join-Path $taskProjectRoot 'assets/privacy.html') -Destination (Join-Path $taskSiteDirectory 'index.html')
Write-Output 'Privacy site prepared locally. Deployment requires the chosen Firebase project and authenticated Firebase CLI.'
