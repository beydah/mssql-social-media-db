#requires -Version 5.1
<#
.SYNOPSIS
    Verifies a running SocialMediaDB container.

.DESCRIPTION
    Runs database/tests/smoke_test.sql and prints the schema summary. The smoke
    test raises an error when the table count, seed data, migration ledger or any
    repaired defect does not match the expected state.

    The stack must already be running (./scripts/setup.ps1). This script is
    read-only apart from the rolled-back transactions inside the smoke test.

.PARAMETER Port
    Host port used only for the summary output. Defaults to MSSQL_PORT in .env.

.EXAMPLE
    ./scripts/verify.ps1
#>
[CmdletBinding()]
param(
    [int]$Port = 0
)

$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $PSScriptRoot
Set-Location -LiteralPath $root

if (-not (Get-Command docker -ErrorAction SilentlyContinue)) {
    throw 'Docker CLI not found. Install Docker Desktop and try again.'
}

$envFile = Join-Path $root '.env'
if (-not (Test-Path -LiteralPath $envFile)) {
    throw '.env not found. Run ./scripts/setup.ps1 first.'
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
$effectivePort = if ($Port -gt 0) { $Port } elseif ($settings['MSSQL_PORT']) { [int]$settings['MSSQL_PORT'] } else { 1433 }

$cid = docker compose ps -q sqlserver
if (-not $cid) {
    throw 'The sqlserver container is not running. Run ./scripts/setup.ps1 first.'
}
$cid = ($cid | Select-Object -First 1).Trim()

$sqlcmd = '/opt/mssql-tools18/bin/sqlcmd'

$testPath = '/var/opt/mssql/restore/tests/smoke_test.sql'
$testExists = docker exec $cid test -f $testPath
if ($LASTEXITCODE -ne 0) {
    docker exec $cid mkdir -p /var/opt/mssql/restore/tests | Out-Null
    docker cp (Join-Path $root 'database\tests\smoke_test.sql') "${cid}:/var/opt/mssql/restore/tests/smoke_test.sql"
    if ($LASTEXITCODE -ne 0) {
        throw 'Could not copy database/tests/smoke_test.sql into the container.'
    }
}

Write-Host 'Running smoke test...' -ForegroundColor Cyan
docker exec $cid $sqlcmd -S localhost -U sa -P $saPassword -C -b -x -d SocialMediaDB -i $testPath
if ($LASTEXITCODE -ne 0) {
    throw 'Smoke test failed. See the error above.'
}

function Invoke-SqlRows {
    param([string]$Query)
    $output = docker exec $cid $sqlcmd -S localhost -U sa -P $saPassword -C -b -d SocialMediaDB -h -1 -W -Q "SET NOCOUNT ON; $Query"
    if ($LASTEXITCODE -ne 0) {
        throw "SQL query failed: $Query"
    }
    return @($output | Where-Object { $_.Trim() -ne '' })
}

$summary = Invoke-SqlRows @'
SELECT
    (SELECT COUNT(*) FROM sys.tables WHERE is_ms_shipped = 0 AND name <> N'Schema_Migrations') AS Tables,
    (SELECT COUNT(*) FROM dbo.Customer) AS Customers,
    (SELECT COUNT(*) FROM dbo.Schema_Migrations) AS Migrations,
    (SELECT COUNT(*) FROM sys.foreign_keys) AS ForeignKeys,
    (SELECT COUNT(*) FROM sys.indexes AS i
     JOIN sys.tables AS t ON t.object_id = i.object_id
     WHERE t.is_ms_shipped = 0 AND t.name <> N'Schema_Migrations'
       AND i.type = 2 AND i.is_primary_key = 0 AND i.is_unique_constraint = 0) AS Indexes
'@

$values = ($summary | Out-String).Trim() -split '\s+'
Write-Host ''
Write-Host 'Schema summary' -ForegroundColor Green
Write-Host ("  Tables       : {0}" -f $values[0])
Write-Host ("  Customers    : {0}" -f $values[1])
Write-Host ("  Migrations   : {0}" -f $values[2])
Write-Host ("  Foreign keys : {0}" -f $values[3])
Write-Host ("  Indexes      : {0}" -f $values[4])
Write-Host ("  Server       : localhost,{0}" -f $effectivePort)
Write-Host ''
Write-Host 'VERIFY PASSED' -ForegroundColor Green
