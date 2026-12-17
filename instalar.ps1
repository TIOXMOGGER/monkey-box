$ErrorActionPreference = "Stop"
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

Write-Host ""
Write-Host "  MonkeyBox - Instalador Oficial" -ForegroundColor Cyan
Write-Host "  ------------------------------" -ForegroundColor DarkGray

$installDir = Join-Path $env:LOCALAPPDATA "MonkeyTools"
New-Item -ItemType Directory -Force -Path $installDir | Out-Null
$exePath = Join-Path $installDir "MonkeyBox.exe"

$catalogUrl = "https://raw.githubusercontent.com/TIOXMOGGER/monkey-box/main/catalog.json?t=$([DateTimeOffset]::UtcNow.ToUnixTimeSeconds())"
Write-Host "  [1/3] Buscando versao atual..." -ForegroundColor Gray
$catalogRaw = (Invoke-WebRequest -Uri $catalogUrl -UseBasicParsing).Content
if ($catalogRaw -is [byte[]]) {
    $catalogRaw = [System.Text.Encoding]::UTF8.GetString($catalogRaw)
}
$catalog = $catalogRaw | ConvertFrom-Json

$downloadUrl = $catalog.hub.downloadUrl
$expectedHash = $catalog.hub.sha256.ToLower()
$version = $catalog.hub.version

Write-Host "  [2/3] Baixando MonkeyBox $version..." -ForegroundColor Gray
$tmpPath = "$exePath.download"
Invoke-WebRequest -Uri $downloadUrl -OutFile $tmpPath -UseBasicParsing

$actualHash = (Get-FileHash -Path $tmpPath -Algorithm SHA256).Hash.ToLower()
if ($actualHash -ne $expectedHash) {
    Remove-Item -Path $tmpPath -Force -ErrorAction SilentlyContinue
    throw "Falha ao validar o download do MonkeyBox. Tente novamente em instantes."
}

Get-Process -Name "MonkeyBox", "MonkeyBox_app" -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Start-Sleep -Milliseconds 300
Move-Item -Path $tmpPath -Destination $exePath -Force
Unblock-File -Path $exePath -ErrorAction SilentlyContinue

Write-Host "  [3/3] Criando atalhos na Area de Trabalho e Menu Iniciar..." -ForegroundColor Gray
$wsh = New-Object -ComObject WScript.Shell
$desktopShortcut = Join-Path ([Environment]::GetFolderPath("Desktop")) "MonkeyBox.lnk"
$startMenuDir = [Environment]::GetFolderPath("Programs")
$startShortcut = Join-Path $startMenuDir "MonkeyBox.lnk"

foreach ($lnkPath in @($desktopShortcut, $startShortcut)) {
    $sc = $wsh.CreateShortcut($lnkPath)
    $sc.TargetPath = $exePath
    $sc.WorkingDirectory = $installDir
    $sc.IconLocation = "$exePath,0"
    $sc.Description = "MonkeyBox - Central de aplicativos"
    $sc.Save()
}

if ($env:MONKEYBOX_NO_LAUNCH -ne "1") {
    Write-Host ""
    Write-Host "  Pronto! Abrindo o MonkeyBox..." -ForegroundColor Green
    Start-Process -FilePath $exePath
} else {
    Write-Host "  Pronto! MonkeyBox instalado em $exePath" -ForegroundColor Green
}
