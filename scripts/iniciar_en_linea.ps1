# Inicia el sistema y publica un link temporal de Cloudflare (trycloudflare.com).
# Uso: powershell -ExecutionPolicy Bypass -File scripts\iniciar_en_linea.ps1
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$python = Join-Path $root 'venv\Scripts\python.exe'
if (-not (Test-Path $python)) {
    throw "No se encontro el entorno virtual. Ejecuta primero scripts\instalar.ps1"
}

$logDir = Join-Path $root 'logs'
New-Item -ItemType Directory -Force -Path $logDir | Out-Null

# Leer el puerto desde .env (por defecto 5000)
$port = 5000
$envFile = Join-Path $root '.env'
if (Test-Path $envFile) {
    $line = Get-Content $envFile | Where-Object { $_ -match '^\s*PORT\s*=' } | Select-Object -First 1
    if ($line) { $port = [int](($line -split '=', 2)[1].Trim()) }
}

# Modo produccion: sin debug ni recarga automatica
$env:FLASK_DEBUG = '0'

# Detener una ejecucion anterior si sigue activa
foreach ($name in 'app.pid', 'tunnel.pid') {
    $pidFile = Join-Path $logDir $name
    if (Test-Path $pidFile) {
        $oldPid = Get-Content $pidFile -ErrorAction SilentlyContinue
        if ($oldPid) { Stop-Process -Id $oldPid -Force -ErrorAction SilentlyContinue }
        Remove-Item $pidFile -ErrorAction SilentlyContinue
    }
}
Start-Sleep -Seconds 1

Write-Host "Iniciando el sistema en http://127.0.0.1:$port ..."
$app = Start-Process -FilePath $python -ArgumentList 'app.py' -WorkingDirectory $root `
    -RedirectStandardOutput (Join-Path $logDir 'app.log') `
    -RedirectStandardError (Join-Path $logDir 'app.err') `
    -WindowStyle Hidden -PassThru
$app.Id | Set-Content (Join-Path $logDir 'app.pid')

$ready = $false
for ($i = 0; $i -lt 30; $i++) {
    Start-Sleep -Milliseconds 500
    try {
        $response = Invoke-WebRequest "http://127.0.0.1:$port/" -UseBasicParsing -TimeoutSec 2
        if ($response.StatusCode -eq 200) { $ready = $true; break }
    } catch { }
}
if (-not $ready) {
    Write-Host "No se pudo iniciar la app. Revisa logs\app.err" -ForegroundColor Red
    exit 1
}

# Buscar cloudflared
$candidates = @(
    'C:\Program Files (x86)\cloudflared\cloudflared.exe',
    'C:\Program Files\cloudflared\cloudflared.exe'
)
$fromPath = Get-Command cloudflared -ErrorAction SilentlyContinue
if ($fromPath) { $candidates += $fromPath.Source }
$cloudflared = $candidates | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1
if (-not $cloudflared) {
    throw "cloudflared no esta instalado. Instalalo con: winget install Cloudflare.cloudflared"
}

Remove-Item (Join-Path $logDir 'tunnel.err'), (Join-Path $logDir 'tunnel.log') -ErrorAction SilentlyContinue
# --protocol http2 evita fallos cuando la red bloquea QUIC (UDP 7844)
$tunnel = Start-Process -FilePath $cloudflared `
    -ArgumentList 'tunnel', '--url', "http://127.0.0.1:$port", '--no-autoupdate', '--protocol', 'http2' `
    -RedirectStandardOutput (Join-Path $logDir 'tunnel.log') `
    -RedirectStandardError (Join-Path $logDir 'tunnel.err') `
    -WindowStyle Hidden -PassThru
$tunnel.Id | Set-Content (Join-Path $logDir 'tunnel.pid')

Write-Host "Creando el link publico..."
$link = $null
for ($i = 0; $i -lt 60; $i++) {
    Start-Sleep -Seconds 1
    if (Test-Path (Join-Path $logDir 'tunnel.err')) {
        $match = Select-String -Path (Join-Path $logDir 'tunnel.err') -Pattern 'https://[a-z0-9-]+\.trycloudflare\.com' |
            Select-Object -First 1
        if ($match) { $link = $match.Matches[0].Value; break }
    }
}

if (-not $link) {
    Write-Host "No se pudo obtener el link. Revisa logs\tunnel.err" -ForegroundColor Red
    exit 1
}

# Comprobar que el link responde
$publicOk = $false
for ($i = 0; $i -lt 20; $i++) {
    try {
        if ((Invoke-WebRequest $link -UseBasicParsing -TimeoutSec 10).StatusCode -eq 200) { $publicOk = $true; break }
    } catch { Start-Sleep -Seconds 2 }
}

Write-Host ""
Write-Host "==========================================================" -ForegroundColor Green
Write-Host "  LINK PUBLICO: $link" -ForegroundColor Green
Write-Host "==========================================================" -ForegroundColor Green
if (-not $publicOk) {
    Write-Host "El link aun no responde; espera unos segundos y recarga." -ForegroundColor Yellow
}
Write-Host ""
Write-Host "La app y el tunel siguen activos aunque cierres esta ventana."
Write-Host "Este link deja de funcionar si apagas la PC o ejecutas scripts\detener_en_linea.ps1."
Write-Host "Cada vez que lo inicies de nuevo, el link cambia."
