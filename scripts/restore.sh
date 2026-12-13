#!/usr/bin/env bash
# Starts SQL Server 2022 in Docker and builds the SocialMediaDB database.
# Re-running is safe: base bootstrap is skipped when dbo.Customer exists and every
# migration is idempotent.
set -euo pipefail

cd "$(dirname "$0")/.."

if ! command -v docker >/dev/null 2>&1; then
  echo "Docker CLI not found. Install Docker Desktop and try again." >&2
  exit 1
fi

if [ ! -f .env ]; then
  if command -v openssl >/dev/null 2>&1; then
    secret="$(openssl rand -hex 12)"
  else
    secret="$(date +%s%N | cut -c1-24)"
  fi
  generated_password="Smdb${secret}9!"
  sed "s|^MSSQL_SA_PASSWORD=.*|MSSQL_SA_PASSWORD=${generated_password}|" .env.example > .env
  echo "Created .env with generated SA password: ${generated_password}"
fi

SA_PASSWORD="$(grep -E '^MSSQL_SA_PASSWORD=' .env | head -n1 | cut -d= -f2- | tr -d '\r')"
SA_PASSWORD="${SA_PASSWORD%\"}"
SA_PASSWORD="${SA_PASSWORD#\"}"

if [ -z "${SA_PASSWORD}" ]; then
  echo "MSSQL_SA_PASSWORD is empty. Set it in .env (see .env.example)." >&2
  exit 1
fi

MSSQL_PORT="${MSSQL_PORT:-$(grep -E '^MSSQL_PORT=' .env | head -n1 | cut -d= -f2- | tr -d '\r')}"
MSSQL_PORT="${MSSQL_PORT:-1433}"

echo "Starting SQL Server 2022 (port ${MSSQL_PORT})..."
docker compose up -d --wait

cid="$(docker compose ps -q sqlserver | head -n1)"
if [ -z "${cid}" ]; then
  echo "The sqlserver container is not running. Run: docker compose logs sqlserver" >&2
  exit 1
fi

sqlcmd='/opt/mssql-tools18/bin/sqlcmd'
docker exec -u 0 "${cid}" rm -rf /var/opt/mssql/restore
docker exec "${cid}" mkdir -p /var/opt/mssql/restore/migrations
docker cp DATABASES/sql "${cid}:/var/opt/mssql/restore/sql"
docker cp MIGRATIONS "${cid}:/var/opt/mssql/restore/migrations/MIGRATIONS"

run_sql() {
  local db="$1"
  local file="$2"
  echo "  -> $(basename "${file}")"
  docker exec "${cid}" "${sqlcmd}" -S localhost -U sa -P "${SA_PASSWORD}" -C -b -x -d "${db}" -i "${file}"
}

has_schema="$(docker exec "${cid}" "${sqlcmd}" -S localhost -U sa -P "${SA_PASSWORD}" -C -h -1 -W \
  -Q "SET NOCOUNT ON; SELECT CASE WHEN OBJECT_ID(N'SocialMediaDB.dbo.Customer') IS NULL THEN 0 ELSE 1 END" | tr -d '[:space:]')"

if [ "${has_schema}" != "1" ]; then
  echo "Creating SocialMediaDB from SQL sources..."
  run_sql master /var/opt/mssql/restore/sql/00_create_database.sql
  run_sql SocialMediaDB /var/opt/mssql/restore/sql/01_schema.sql
  run_sql SocialMediaDB /var/opt/mssql/restore/sql/02_programmability.sql
  run_sql SocialMediaDB /var/opt/mssql/restore/sql/03_seed_customers.sql
  run_sql SocialMediaDB /var/opt/mssql/restore/sql/04_seed_reference.sql
else
  echo "SocialMediaDB already exists; skipping the base bootstrap."
fi

echo "Applying migrations..."
while IFS= read -r migration; do
  run_sql SocialMediaDB "/var/opt/mssql/restore/migrations/MIGRATIONS/$(basename "${migration}")"
done < <(find MIGRATIONS -maxdepth 1 -name '*.sql' | sort)

echo "Verifying..."
docker exec "${cid}" "${sqlcmd}" -S localhost -U sa -P "${SA_PASSWORD}" -C -b -d SocialMediaDB -W \
  -Q "SET NOCOUNT ON; SELECT (SELECT COUNT(*) FROM sys.tables WHERE is_ms_shipped = 0) AS [tables], (SELECT COUNT(*) FROM dbo.Customer) AS [customers]"

echo ""
echo "SocialMediaDB is ready."
echo "  Server   : localhost,${MSSQL_PORT}"
echo "  Database : SocialMediaDB"
echo "  User     : sa"
echo "  Password : .env (MSSQL_SA_PASSWORD)"
echo ""
echo "Optional: restore SocialMediaDB_Advanced / SocialMediaDB_Edu in SSMS from DATABASES/*.bak."
echo "BasicMedia_DB.bak is an incomplete backup set and cannot be restored."
