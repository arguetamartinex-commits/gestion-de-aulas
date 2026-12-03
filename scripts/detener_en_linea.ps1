# Detiene la app y el tunel iniciados con scripts\iniciar_en_linea.ps1
$root = Split-Path -Parent $PSScriptRoot
$logDir = Join-Path $root 'logs'

foreach ($name in 'app.pid', 'tunnel.pid') {
    $pidFile = Join-Path $logDir $name
    if (Test-Path $pidFile) {
        $processId = Get-Content $pidFile -ErrorAction SilentlyContinue
        if ($processId) {
            Stop-Process -Id $processId -Force -ErrorAction SilentlyContinue
            Write-Host "Detenido proceso $name ($processId)"
        }
        Remove-Item $pidFile -ErrorAction SilentlyContinue
    }
}

Write-Host "Listo. El link publico ya no esta disponible."
