#requires -Version 5.1
<#
.SYNOPSIS
    Starts SQL Server 2022 in Docker and builds the SocialMediaDB database.

.DESCRIPTION
    Creates .env with a generated SA password when needed, starts the compose stack,
    copies the SQL sources into the container and runs:
      00_create_database.sql, 01_schema.sql, 02_programmability.sql,
      03_seed_customers.sql, then every MIGRATIONS/*.sql file in name order.
    Re-running is safe: the base bootstrap is skipped when dbo.Customer already exists
    and all migrations are idempotent.

.PARAMETER Port
    Host port for SQL Server. Defaults to MSSQL_PORT from .env, or 1433.

.EXAMPLE
    ./scripts/restore.ps1
    ./scripts/restore.ps1 -Port 1434
#>
[CmdletBinding()]
param(
    [int]$Port = 0
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath $root

if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    throw "Docker CLI not found. Install Docker Desktop and try again."
}
docker compose version *> $null
if ($LASTEXITCODE -ne 0) {
    throw "Docker Compose v2 is required (docker compose). Update Docker Desktop."
}

$envFile = Join-Path $root '.env'
$generatedPassword = $null
if (-not (Test-Path -LiteralPath $envFile)) {
    $bytes = New-Object byte[] 18
    [System.Security.Cryptography.RandomNumberGenerator]::Create().GetBytes($bytes)
    $secret = ([Convert]::ToBase64String($bytes) -replace '[^A-Za-z0-9]', '')
    $generatedPassword = 'Smdb' + $secret.Substring(0, 20) + '9!'
    Copy-Item -LiteralPath (Join-Path $root '.env.example') -Destination $envFile
    $lines = Get-Content -LiteralPath $envFile | ForEach-Object {
        if ($_ -match '^\s*MSSQL_SA_PASSWORD\s*=') { "MSSQL_SA_PASSWORD=$generatedPassword" } else { $_ }
    }
    Set-Content -LiteralPath $envFile -Value $lines -Encoding ASCII
}

$settings = @{}
foreach ($line in Get-Content -LiteralPath $envFile) {
    if ($line -match '^\s*([A-Za-z_][A-Za-z0-9_]*)\s*=\s*(.*)$') {
        $value = $Matches[2].Trim()
        if ($value.Length -ge 2 -and (($value.StartsWith('"') -and $value.EndsWith('"')) -or ($value.StartsWith("'") -and $value.EndsWith("'")))) {
            $value = $value.Substring(1, $value.Length - 2)
        }
        $settings[$Matches[1]] = $value
    }
}

$saPassword = $settings['MSSQL_SA_PASSWORD']
if ([string]::IsNullOrWhiteSpace($saPassword)) {
    throw "MSSQL_SA_PASSWORD is empty. Set it in .env (see .env.example)."
}
if ($Port -gt 0) {
    $env:MSSQL_PORT = [string]$Port
}
$effectivePort = if ($Port -gt 0) { $Port } elseif ($settings['MSSQL_PORT']) { [int]$settings['MSSQL_PORT'] } else { 1433 }

Write-Host "Starting SQL Server 2022 (port $effectivePort)..." -ForegroundColor Cyan
docker compose up -d --wait
if ($LASTEXITCODE -ne 0) {
    throw "docker compose up failed. Is port $effectivePort already in use? See DOCUMENTS/INSTALLATION.md."
}

$cid = docker compose ps -q sqlserver
if (-not $cid) {
    throw "The sqlserver container is not running. Run: docker compose logs sqlserver"
}
$cid = ($cid | Select-Object -First 1).Trim()

$sqlcmd = '/opt/mssql-tools18/bin/sqlcmd'
docker exec -u 0 $cid rm -rf /var/opt/mssql/restore
docker exec $cid mkdir -p /var/opt/mssql/restore/migrations
if ($LASTEXITCODE -ne 0) { throw "Could not prepare the container folders." }

Write-Host "Copying SQL sources into the container..." -ForegroundColor Cyan
docker cp (Join-Path $root 'DATABASES\sql') "${cid}:/var/opt/mssql/restore/sql"
if ($LASTEXITCODE -ne 0) { throw "Could not copy DATABASES/sql into the container." }
docker cp (Join-Path $root 'MIGRATIONS') "${cid}:/var/opt/mssql/restore/migrations/MIGRATIONS"
if ($LASTEXITCODE -ne 0) { throw "Could not copy MIGRATIONS into the container." }

function Invoke-SqlScript {
    param([string]$Database, [string]$Path)
    Write-Host "  -> $(Split-Path -Leaf $Path)"
    docker exec $cid $sqlcmd -S localhost -U sa -P $saPassword -C -b -x -d $Database -i $Path
    if ($LASTEXITCODE -ne 0) {
        throw "SQL script failed: $Path"
    }
}

$hasSchema = docker exec $cid $sqlcmd -S localhost -U sa -P $saPassword -C -h -1 -W -Q "SET NOCOUNT ON; SELECT CASE WHEN OBJECT_ID(N'SocialMediaDB.dbo.Customer') IS NULL THEN 0 ELSE 1 END"
$hasSchema = ($hasSchema | Out-String).Trim()
if ($hasSchema -ne '1') {
    Write-Host "Creating SocialMediaDB from SQL sources..." -ForegroundColor Cyan
    Invoke-SqlScript 'master' '/var/opt/mssql/restore/sql/00_create_database.sql'
    Invoke-SqlScript 'SocialMediaDB' '/var/opt/mssql/restore/sql/01_schema.sql'
    Invoke-SqlScript 'SocialMediaDB' '/var/opt/mssql/restore/sql/02_programmability.sql'
    Invoke-SqlScript 'SocialMediaDB' '/var/opt/mssql/restore/sql/03_seed_customers.sql'
    Invoke-SqlScript 'SocialMediaDB' '/var/opt/mssql/restore/sql/04_seed_reference.sql'
} else {
    Write-Host "SocialMediaDB already exists; skipping the base bootstrap." -ForegroundColor Yellow
}

Write-Host "Applying migrations..." -ForegroundColor Cyan
$migrations = Get-ChildItem -LiteralPath (Join-Path $root 'MIGRATIONS') -Filter '*.sql' | Sort-Object Name
foreach ($migration in $migrations) {
    Invoke-SqlScript 'SocialMediaDB' "/var/opt/mssql/restore/migrations/MIGRATIONS/$($migration.Name)"
}

Write-Host "Verifying..." -ForegroundColor Cyan
docker exec $cid $sqlcmd -S localhost -U sa -P $saPassword -C -b -d SocialMediaDB -W -Q "SET NOCOUNT ON; SELECT (SELECT COUNT(*) FROM sys.tables WHERE is_ms_shipped = 0) AS [tables], (SELECT COUNT(*) FROM dbo.Customer) AS [customers]"
if ($LASTEXITCODE -ne 0) { throw "Verification query failed." }

Write-Host ""
Write-Host "SocialMediaDB is ready." -ForegroundColor Green
Write-Host "  Server   : localhost,$effectivePort"
Write-Host "  Database : SocialMediaDB"
Write-Host "  User     : sa"
Write-Host "  Password : .env (MSSQL_SA_PASSWORD)"
if ($generatedPassword) {
    Write-Host "  Generated SA password: $generatedPassword" -ForegroundColor Yellow
}
Write-Host ""
Write-Host "Optional: restored backups SocialMediaDB_Advanced / SocialMediaDB_Edu can be created"
Write-Host "with SSMS using DATABASES/AdvancedMedia_DB.bak and DATABASES/EduMedia_DB.bak."
Write-Host "BasicMedia_DB.bak is an incomplete backup set and cannot be restored."
