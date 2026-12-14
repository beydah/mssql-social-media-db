#requires -Version 5.1
<#
.SYNOPSIS
    Builds the SocialMediaDB development database in Docker.

.DESCRIPTION
    Creates .env with a generated SA password when needed, starts the compose
    stack, copies the database sources into the container and runs:
      database/schema/00_create_database.sql
      database/schema/01_schema.sql
      database/schema/02_programmability.sql
      database/seed/01_customers.sql
      database/seed/02_reference.sql
    Then applies every database/migrations/*.sql file in name order and records
    it in dbo.Schema_Migrations with a SHA-256 checksum.

    Re-running is safe. The base schema is skipped when dbo.Customer exists, the
    seeds are guarded, and every migration is idempotent. A migration whose file
    changed after it was applied stops the run: add a new migration instead.

.PARAMETER Port
    Host port for SQL Server. Defaults to MSSQL_PORT from .env, or 1433.

.PARAMETER SkipVerify
    Skip the smoke test at the end.

.EXAMPLE
    ./scripts/setup.ps1
    ./scripts/setup.ps1 -Port 1434
#>
[CmdletBinding()]
param(
    [int]$Port = 0,
    [switch]$SkipVerify
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath $root

if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    throw 'Docker CLI not found. Install Docker Desktop and try again.'
}
docker compose version *> $null
if ($LASTEXITCODE -ne 0) {
    throw 'Docker Compose v2 is required (docker compose). Update Docker Desktop.'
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
    throw 'MSSQL_SA_PASSWORD is empty. Set it in .env (see .env.example).'
}
if ($Port -gt 0) {
    $env:MSSQL_PORT = [string]$Port
}
$effectivePort = if ($Port -gt 0) { $Port } elseif ($settings['MSSQL_PORT']) { [int]$settings['MSSQL_PORT'] } else { 1433 }

Write-Host "Starting SQL Server 2022 (port $effectivePort)..." -ForegroundColor Cyan
docker compose up -d --wait
if ($LASTEXITCODE -ne 0) {
    throw "docker compose up failed. Is port $effectivePort already in use? See docs/installation.md."
}

$cid = docker compose ps -q sqlserver
if (-not $cid) {
    throw 'The sqlserver container is not running. Run: docker compose logs sqlserver'
}
$cid = ($cid | Select-Object -First 1).Trim()

$sqlcmd = '/opt/mssql-tools18/bin/sqlcmd'

function Invoke-SqlScript {
    param([string]$Database, [string]$Path)
    Write-Host "  -> $(Split-Path -Leaf $Path)"
    docker exec $cid $sqlcmd -S localhost -U sa -P $saPassword -C -b -x -d $Database -i $Path
    if ($LASTEXITCODE -ne 0) {
        throw "SQL script failed: $Path"
    }
}

function Invoke-SqlRows {
    param([string]$Database, [string]$Query)
    $output = docker exec $cid $sqlcmd -S localhost -U sa -P $saPassword -C -b -d $Database -h -1 -W -Q $Query
    if ($LASTEXITCODE -ne 0) {
        throw "SQL query failed: $Query"
    }
    return @($output)
}

function Invoke-SqlScalar {
    param([string]$Database, [string]$Query)
    $rows = Invoke-SqlRows -Database $Database -Query $Query
    return (($rows | Out-String).Trim())
}

Write-Host 'Copying database sources into the container...' -ForegroundColor Cyan
docker exec -u 0 $cid rm -rf /var/opt/mssql/restore
docker exec $cid mkdir -p /var/opt/mssql/restore
if ($LASTEXITCODE -ne 0) {
    throw 'Could not prepare the container folders.'
}
foreach ($folder in @('schema', 'seed', 'migrations', 'security', 'tests')) {
    docker cp (Join-Path $root "database\$folder") "${cid}:/var/opt/mssql/restore/$folder"
    if ($LASTEXITCODE -ne 0) {
        throw "Could not copy database/$folder into the container."
    }
}

$hasCustomer = Invoke-SqlScalar -Database 'master' -Query "SET NOCOUNT ON; SELECT CASE WHEN OBJECT_ID(N'SocialMediaDB.dbo.Customer') IS NULL THEN 0 ELSE 1 END"
if ($hasCustomer -ne '1') {
    Write-Host 'Creating SocialMediaDB from the SQL sources...' -ForegroundColor Cyan
    Invoke-SqlScript 'master' '/var/opt/mssql/restore/schema/00_create_database.sql'
    Invoke-SqlScript 'SocialMediaDB' '/var/opt/mssql/restore/schema/01_schema.sql'
    Invoke-SqlScript 'SocialMediaDB' '/var/opt/mssql/restore/schema/02_programmability.sql'
}
else {
    Write-Host 'SocialMediaDB already exists; skipping the base schema.' -ForegroundColor Yellow
}

$customerCount = [int](Invoke-SqlScalar -Database 'SocialMediaDB' -Query 'SET NOCOUNT ON; SELECT COUNT(*) FROM dbo.Customer')
if ($customerCount -eq 0) {
    Write-Host 'Loading demo data...' -ForegroundColor Cyan
    Invoke-SqlScript 'SocialMediaDB' '/var/opt/mssql/restore/seed/01_customers.sql'
}
Invoke-SqlScript 'SocialMediaDB' '/var/opt/mssql/restore/seed/02_reference.sql'

$migrations = Get-ChildItem -LiteralPath (Join-Path $root 'database\migrations') -Filter '*.sql' | Sort-Object Name
if ($migrations.Count -eq 0) {
    throw 'No migrations found in database/migrations.'
}

Write-Host 'Applying migrations...' -ForegroundColor Cyan

$ledgerExists = Invoke-SqlScalar -Database 'SocialMediaDB' -Query "SET NOCOUNT ON; SELECT CASE WHEN OBJECT_ID(N'dbo.Schema_Migrations', N'U') IS NULL THEN 0 ELSE 1 END"
if ($ledgerExists -ne '1') {
    Invoke-SqlScript 'SocialMediaDB' '/var/opt/mssql/restore/migrations/000_migration_ledger.sql'
    $ledgerHash = (Get-FileHash -LiteralPath (Join-Path $root 'database\migrations\000_migration_ledger.sql') -Algorithm SHA256).Hash
    Invoke-SqlScalar -Database 'SocialMediaDB' -Query "SET NOCOUNT ON; INSERT INTO dbo.Schema_Migrations (Migration, Checksum) VALUES (N'000_migration_ledger.sql', '$ledgerHash');" | Out-Null
}

$applied = @{}
foreach ($row in (Invoke-SqlRows -Database 'SocialMediaDB' -Query 'SET NOCOUNT ON; SELECT Migration, Checksum FROM dbo.Schema_Migrations')) {
    if ($row -match '^(.+?)\s*\|?\s*([0-9A-Fa-f]{64})$') {
        $applied[$Matches[1].Trim()] = $Matches[2].Trim()
    }
}

foreach ($migration in $migrations) {
    $name = $migration.Name
    $hash = (Get-FileHash -LiteralPath $migration.FullName -Algorithm SHA256).Hash
    $containerPath = "/var/opt/mssql/restore/migrations/$name"

    if ($applied.ContainsKey($name)) {
        if ($applied[$name] -ine $hash) {
            throw "Migration $name changed after it was applied. Add a new migration file instead of editing it."
        }
        Write-Host "  = $name (already applied)"
        continue
    }

    Invoke-SqlScript 'SocialMediaDB' $containerPath
    $insert = "SET NOCOUNT ON; INSERT INTO dbo.Schema_Migrations (Migration, Checksum) VALUES (N'$name', '$hash');"
    Invoke-SqlScalar -Database 'SocialMediaDB' -Query $insert | Out-Null
}

Write-Host 'Applying database roles...' -ForegroundColor Cyan
Invoke-SqlScript 'SocialMediaDB' '/var/opt/mssql/restore/security/roles.sql'

if (-not $SkipVerify) {
    Write-Host 'Running verification...' -ForegroundColor Cyan
    & (Join-Path $root 'scripts\verify.ps1')
}

$migrationCount = [int](Invoke-SqlScalar -Database 'SocialMediaDB' -Query 'SET NOCOUNT ON; SELECT COUNT(*) FROM dbo.Schema_Migrations')

Write-Host ''
Write-Host 'SocialMediaDB is ready.' -ForegroundColor Green
Write-Host "  Server      : localhost,$effectivePort"
Write-Host '  Database    : SocialMediaDB'
Write-Host '  User        : sa'
Write-Host "  Migrations  : $migrationCount recorded"
Write-Host '  Password    : .env (MSSQL_SA_PASSWORD)'
Write-Host '  Next steps  : docs/README.md'
if ($generatedPassword) {
    Write-Host "  Generated SA password: $generatedPassword" -ForegroundColor Yellow
}
Write-Host ''
Write-Host 'Optional backups are in database/backups/. BasicMedia is incomplete and cannot be restored.'
