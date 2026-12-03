<#
.SYNOPSIS
    Crea (o reutiliza) el servicio web de Render en plan Free y muestra la URL fija.

.DESCRIPTION
    Usa la API publica de Render. No necesita el CLI ni Git.
    La app se despliega desde el repositorio publico y se conecta a TiDB Cloud.

.PARAMETER Key
    API key de Render (Account Settings -> API Keys -> Create API Key). Empieza por "rnd_".

.EXAMPLE
    .\scripts\desplegar_render.ps1 -Key rnd_xxxxxxxxxxxxxxxx

.NOTES
    La key es un secreto: no la compartas ni la subas al repositorio.
    Puedes revocarla en Render cuando ya no la necesites.
#>
param(
    [Parameter(Mandatory = $true)][string]$Key,
    [string]$Name = 'gestion-de-aulas',
    [string]$Region = 'singapore',
    [string]$Repo = 'https://github.com/arguetamartinex-commits/gestion-de-aulas',
    [string]$Branch = 'main',
    [string]$DbHost,
    [string]$DbPort,
    [string]$DbUser,
    [string]$DbPassword,
    [string]$DbName
)

$ErrorActionPreference = 'Stop'

# Lee las credenciales de la base desde el .env local (nunca se suben al repositorio).
$dotenv = @{}
$envFile = Join-Path $PSScriptRoot '..\.env'
if (Test-Path $envFile) {
    Get-Content $envFile | ForEach-Object {
        if ($_ -match '^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*?)\s*$') {
            $dotenv[$matches[1]] = $matches[2].Trim('"').Trim("'")
        }
    }
}
if (-not $DbHost) { $DbHost = $dotenv['DB_HOST'] }
if (-not $DbPort) { $DbPort = $dotenv['DB_PORT'] }
if (-not $DbUser) { $DbUser = $dotenv['DB_USER'] }
if (-not $DbPassword) { $DbPassword = $dotenv['DB_PASSWORD'] }
if (-not $DbName) { $DbName = $dotenv['DB_NAME'] }

foreach ($par in @('DbHost', 'DbUser', 'DbPassword', 'DbName')) {
    if (-not (Get-Variable -Name $par -ValueOnly)) {
        throw "Falta $par. Defínelo en el .env o pásalo como parámetro."
    }
}
if (-not $DbPort) { $DbPort = '4000' }
$api = 'https://api.render.com/v1'
$headers = @{ Authorization = "Bearer $Key"; Accept = 'application/json' }

function Invoke-RenderApi {
    param([string]$Method, [string]$Path, $Body)
    $params = @{
        Uri        = "$api$Path"
        Method     = $Method
        Headers    = $headers
        TimeoutSec = 60
    }
    if ($null -ne $Body) {
        $params.ContentType = 'application/json'
        $params.Body = ($Body | ConvertTo-Json -Depth 10 -Compress)
    }
    Invoke-RestMethod @params
}

Write-Host "1/5 Verificando la API key..." -ForegroundColor Cyan
$owners = Invoke-RenderApi -Method 'GET' -Path '/owners?limit=50'
$owner = ($owners | ForEach-Object { $_.owner }) | Select-Object -First 1
if (-not $owner) { throw 'La API key no tiene acceso a ninguna cuenta/workspace.' }
$ownerId = $owner.id
Write-Host "    Cuenta: $($owner.name) ($ownerId)" -ForegroundColor Green

Write-Host "2/5 Buscando un servicio con el nombre '$Name'..." -ForegroundColor Cyan
$existing = Invoke-RenderApi -Method 'GET' -Path "/services?name=$Name&limit=50"
$service = ($existing | ForEach-Object { $_.service } | Where-Object { $_.name -eq $Name }) | Select-Object -First 1

if ($service) {
    Write-Host "    Ya existe: $($service.id)" -ForegroundColor Yellow
}
else {
    Write-Host "3/5 Creando el servicio web (plan Free)..." -ForegroundColor Cyan
    $secret = -join ((1..48) | ForEach-Object { '{0:x}' -f (Get-Random -Maximum 16) })
    $envVars = @(
        @{ key = 'PYTHON_VERSION';   value = '3.12.11' },
        @{ key = 'FLASK_SECRET_KEY'; value = $secret },
        @{ key = 'FLASK_DEBUG';      value = '0' },
        @{ key = 'DB_HOST';          value = $DbHost },
        @{ key = 'DB_PORT';          value = $DbPort },
        @{ key = 'DB_USER';          value = $DbUser },
        @{ key = 'DB_PASSWORD';      value = $DbPassword },
        @{ key = 'DB_NAME';          value = $DbName }
    )

    $body = @{
        type          = 'web_service'
        name          = $Name
        ownerId       = $ownerId
        repo          = $Repo
        branch        = $Branch
        autoDeploy    = 'yes'
        serviceDetails = @{
            env            = 'python'
            plan           = 'free'
            region         = $Region
            healthCheckPath = '/'
            envSpecificDetails = @{
                buildCommand = 'pip install -r requirements.txt gunicorn'
                startCommand = 'gunicorn app:app --bind 0.0.0.0:$PORT --workers 1 --threads 8 --timeout 120'
            }
        }
        envVars       = $envVars
    }

    $service = Invoke-RenderApi -Method 'POST' -Path '/services' -Body $body
    Write-Host "    Creado: $($service.id)" -ForegroundColor Green
}

Write-Host "4/5 Esperando el despliegue..." -ForegroundColor Cyan
$deadline = (Get-Date).AddMinutes(15)
$status = 'desconocido'
do {
    Start-Sleep -Seconds 10
    try {
        $deploys = Invoke-RenderApi -Method 'GET' -Path "/services/$($service.id)/deploys?limit=1"
        $deploy = ($deploys | ForEach-Object { $_.deploy }) | Select-Object -First 1
        if ($deploy) { $status = $deploy.status }
    }
    catch {
        $status = 'consultando...'
    }
    Write-Host "    Estado: $status" -ForegroundColor DarkGray
} while ($status -in @('created', 'build_in_progress', 'update_in_progress', 'pre_deploy_in_progress', 'consultando...', 'desconocido') -and (Get-Date) -lt $deadline)

$url = "https://$Name.onrender.com"
Write-Host "5/5 Listo." -ForegroundColor Cyan
Write-Host ""
Write-Host "    URL fija: $url" -ForegroundColor White
Write-Host "    Estado final: $status" -ForegroundColor $(if ($status -eq 'live') { 'Green' } else { 'Yellow' })
Write-Host ""
Write-Host "    Si el estado no es 'live', revisa 'Events' en el panel de Render." -ForegroundColor DarkGray
Write-Host "    Recuerda que el plan Free duerme tras 15 min sin visitas (tarda ~1 min en despertar)." -ForegroundColor DarkGray
