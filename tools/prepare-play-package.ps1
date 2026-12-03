param([string] $PlayBundle)

$ErrorActionPreference = 'Stop'
$taskRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$pubspec = [IO.File]::ReadAllText((Join-Path $taskRoot 'pubspec.yaml'))
if ($pubspec -notmatch '(?m)^version:\s*([0-9.]+)\+([0-9]+)\s*$') { throw 'Cannot read the release version.' }
$version = $matches[1]
$versionCode = [int]$matches[2]
$output = Join-Path $taskRoot "dist/Google-Play-Polewise-car-$version"
New-Item -ItemType Directory -Force -Path $output | Out-Null
$allowed = [Collections.Generic.List[object]]::new()
function Add-PackageFile([string] $Source, [string] $Relative) {
    $destination = Join-Path $output $Relative
    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $destination) | Out-Null
    Copy-Item -LiteralPath (Join-Path $taskRoot $Source) -Destination $destination -Force
    $allowed.Add(@{ Path = $destination; Entry = $Relative.Replace('\', '/') })
}

# Explicit allowlist: private keys, passwords, credentials, configuration and
# arbitrary files already placed in the output directory never enter this ZIP.
foreach ($doc in @('LISTA-SUBIDA.md', 'PREPARACION-PLAY.md', 'FIREBASE.md', "VALIDACION-LOCAL-$version.md")) {
    Add-PackageFile "docs/play/$doc" $doc
}
foreach ($doc in @('ficha-es-ES.txt', 'ficha-en-US.txt', 'ficha-listing.json', 'ficha-preview.html', 'REVISION-FICHA.md', 'SUBIDA-CONSOLE-2026-10-12.md', 'CONTENIDO-CONSOLE-2026-10-13.md', 'novedades-es-ES.txt', 'acceso-revision.md', 'pruebas-publicacion.md', 'formularios-console.md')) {
    Add-PackageFile "docs/play/entrega/$doc" $doc
}
foreach ($asset in @('app-icon-512.png', 'feature-graphic-1024x500.png', 'screenshot-home.png', 'screenshot-calendar.png', 'screenshot-championship-drivers.png', 'screenshot-championship-teams.png', 'README.md')) {
    Add-PackageFile "docs/play/assets/$asset" "imagenes/$asset"
}
foreach ($page in @('index.html', 'ayuda.html', 'borrar-datos.html')) {
    Add-PackageFile "docs/play/site/$page" "web/$page"
}
Add-PackageFile 'assets/privacy.txt' 'privacidad.txt'
$publicCertificate = Join-Path $taskRoot 'dist/play-upload-certificate.pem'
if (-not (Test-Path -LiteralPath $publicCertificate)) { throw 'Export the public upload certificate before preparing the package.' }
Add-PackageFile 'dist/play-upload-certificate.pem' 'certificado-publico-subida.pem'

$bundleIncluded = $false
if ($PlayBundle) {
    $PlayBundle = (Resolve-Path -LiteralPath $PlayBundle).Path
    & (Join-Path $PSScriptRoot 'check-play-bundle.ps1') -BundlePath $PlayBundle -UploadCertificatePath $publicCertificate
    $destination = Join-Path $output "Polewise-car-$version.aab"
    Copy-Item -LiteralPath $PlayBundle -Destination $destination -Force
    $allowed.Add(@{ Path = $destination; Entry = "Polewise-car-$version.aab" })
    $bundleIncluded = $true
}

$readme = @"
POLEWISE CAR — MATERIAL PARA GOOGLE PLAY
Versión de código: $version+$versionCode
Paquete Android: com.polewisecar.fantasy

Estado: materiales locales; ficha guardada en Console. No se ha enviado a revisión ni publicado.
AAB incluido: $bundleIncluded

Empieza por LISTA-SUBIDA.md. Los textos e imágenes están preparados.
La política pública ya está publicada y guardada en Console.
Faltan finalizar formularios, introducir las credenciales de prueba y
completar las pruebas de la distribución de Play antes del envío.
La recepción real de eventos de Firebase sigue pendiente de comprobar
en una instalación del paquete configurado, con consentimiento y sin él.

El certificado PEM es público. La clave privada y sus contraseñas NO están
en esta carpeta ni en el ZIP. La APK local firmada con Debug tampoco se
incluye como artefacto publicable en Play.

Si hay un AAB incluido, confirmar paquete y versión en Play Console antes
de usarlo. El ZIP reúne materiales: no se sube como aplicación.
"@
$readmePath = Join-Path $output 'LEEME.txt'
[IO.File]::WriteAllText($readmePath, $readme, [Text.UTF8Encoding]::new($false))
$allowed.Add(@{ Path = $readmePath; Entry = 'LEEME.txt' })
$inventory = @{
    app = 'Polewise car'; package = 'com.polewisecar.fantasy'; version = $version; versionCode = $versionCode
    bundleIncluded = $bundleIncluded; published = $false
    files = @($allowed | ForEach-Object { @{ file = $_.Entry; sha256 = (Get-FileHash -LiteralPath $_.Path -Algorithm SHA256).Hash } })
}
$inventoryPath = Join-Path $output 'archivos.json'
[IO.File]::WriteAllText($inventoryPath, ($inventory | ConvertTo-Json -Depth 5), [Text.UTF8Encoding]::new($false))
$allowed.Add(@{ Path = $inventoryPath; Entry = 'archivos.json' })
Add-Type -AssemblyName System.IO.Compression
$zipPath = Join-Path $taskRoot "dist/Google-Play-Polewise-car-$version.zip"
$file = [IO.File]::Open($zipPath, [IO.FileMode]::Create, [IO.FileAccess]::ReadWrite)
$zip = [IO.Compression.ZipArchive]::new($file, [IO.Compression.ZipArchiveMode]::Create)
try {
    foreach ($entry in $allowed) {
        [IO.Compression.ZipFileExtensions]::CreateEntryFromFile($zip, $entry.Path, $entry.Entry) | Out-Null
    }
} finally { $zip.Dispose(); $file.Dispose() }
Write-Output "Material directory: $output"
Write-Output "Material ZIP: $zipPath"
Write-Output "Play bundle included: $bundleIncluded. Account/review steps still require completion."
