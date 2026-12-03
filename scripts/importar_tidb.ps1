# Importa el esquema y los datos de prueba en TiDB Cloud usando el cliente MySQL local.
# Uso: powershell -ExecutionPolicy Bypass -File scripts\importar_tidb.ps1
$ErrorActionPreference = 'Stop'

$root = Split-Path -Parent $PSScriptRoot
$mysql = 'C:\Program Files\MySQL\MySQL Server 8.0\bin\mysql.exe'
if (-not (Test-Path $mysql)) {
    $cmd = Get-Command mysql.exe -ErrorAction SilentlyContinue
    if (-not $cmd) { throw "No se encontro mysql.exe. Instala MySQL o usa el SQL Editor de TiDB." }
    $mysql = $cmd.Source
}

$hostName = Read-Host "Host de TiDB (ej. gateway01.us-east-1.prod.aws.tidbcloud.com)"
$user = Read-Host "Usuario de TiDB (ej. xxxxxxxx.root)"
$database = Read-Host "Base de datos [gestion_aulas]"
if ([string]::IsNullOrWhiteSpace($database)) { $database = 'gestion_aulas' }
$portText = Read-Host "Puerto [4000]"
if ([string]::IsNullOrWhiteSpace($portText)) { $portText = '4000' }
$port = [int]$portText

$secure = Read-Host "Contrasena de TiDB" -AsSecureString
$bstr = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
$password = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr)
[Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr)

$cnf = [System.IO.Path]::GetTempFileName()
try {
    @"
[client]
user=$user
password=$password
host=$hostName
port=$port
ssl-mode=REQUIRED
"@ | Set-Content -Path $cnf -Encoding ASCII

    Write-Host "Probando conexion..."
    $test = & $mysql --defaults-extra-file=$cnf $database -N -B -e "SELECT 1;"
    if ($LASTEXITCODE -ne 0) { throw "No se pudo conectar. Revisa host, usuario, contrasena y la lista de IPs de TiDB." }

    $schema = (Join-Path $root 'database\schema.sql').Replace('\', '/')
    $seed = (Join-Path $root 'database\seed.sql').Replace('\', '/')

    Write-Host "Creando tablas..."
    & $mysql --defaults-extra-file=$cnf $database -e "source $schema"
    if ($LASTEXITCODE -ne 0) { throw "Fallo al crear las tablas." }

    $count = (& $mysql --defaults-extra-file=$cnf $database -N -B -e "SELECT COUNT(*) FROM administracion;").Trim()
    if ($count -eq '0') {
        Write-Host "Cargando datos de prueba..."
        & $mysql --defaults-extra-file=$cnf $database -e "source $seed"
        if ($LASTEXITCODE -ne 0) { throw "Fallo al cargar los datos de prueba." }
    } else {
        Write-Host "La base ya tiene datos; no se cargan de nuevo."
    }

    $materias = (& $mysql --defaults-extra-file=$cnf $database -N -B -e "SELECT COUNT(*) FROM materias;").Trim()
    Write-Host ""
    Write-Host "LISTO. Materias en la base: $materias" -ForegroundColor Green
    Write-Host "Ahora configura estas variables en Render:"
    Write-Host "  DB_HOST=$hostName"
    Write-Host "  DB_PORT=$port"
    Write-Host "  DB_USER=$user"
    Write-Host "  DB_NAME=$database"
    Write-Host "  DB_PASSWORD=(la que escribiste)"
}
finally {
    Remove-Item $cnf -ErrorAction SilentlyContinue
}
