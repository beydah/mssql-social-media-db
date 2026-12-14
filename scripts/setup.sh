#!/usr/bin/env bash
# Builds the SocialMediaDB development database in Docker.
#
# Creates .env with a generated SA password when needed, starts the compose
# stack, copies the database sources into the container and runs:
#   database/schema/00_create_database.sql
#   database/schema/01_schema.sql
#   database/schema/02_programmability.sql
#   database/seed/01_customers.sql
#   database/seed/02_reference.sql
# Then applies every database/migrations/*.sql file in name order and records
# it in dbo.Schema_Migrations with a SHA-256 checksum.
#
# Re-running is safe. The base schema is skipped when dbo.Customer exists, the
# seeds are guarded, and every migration is idempotent. A migration whose file
# changed after it was applied stops the run: add a new migration instead.
#
# Usage:
#   ./scripts/setup.sh              # build or update the database
#   ./scripts/setup.sh --skip-verify
#   MSSQL_PORT=1434 ./scripts/setup.sh
set -euo pipefail

cd "$(dirname "$0")/.."

skip_verify=false
for arg in "$@"; do
  case "${arg}" in
    --skip-verify) skip_verify=true ;;
    -h|--help)
      sed -n '2,20p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      echo "Unknown argument: ${arg}" >&2
      exit 1
      ;;
  esac
done

if ! command -v docker >/dev/null 2>&1; then
  echo "Docker CLI not found. Install Docker Desktop and try again." >&2
  exit 1
fi

if ! docker compose version >/dev/null 2>&1; then
  echo "Docker Compose v2 is required (docker compose). Update Docker Desktop." >&2
  exit 1
fi

generated_password=""
if [ ! -f .env ]; then
  if command -v openssl >/dev/null 2>&1; then
    secret="$(openssl rand -hex 12)"
  else
    secret="$(date +%s%N | cut -c1-24)"
  fi
  generated_password="Smdb${secret}9!"
  sed "s|^MSSQL_SA_PASSWORD=.*|MSSQL_SA_PASSWORD=${generated_password}|" .env.example > .env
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

run_sql() {
  local db="$1"
  local file="$2"
  echo "  -> $(basename "${file}")"
  docker exec "${cid}" "${sqlcmd}" -S localhost -U sa -P "${SA_PASSWORD}" -C -b -x -d "${db}" -i "${file}"
}

scalar() {
  local db="$1"
  local query="$2"
  docker exec "${cid}" "${sqlcmd}" -S localhost -U sa -P "${SA_PASSWORD}" -C -b -d "${db}" -h -1 -W -Q "SET NOCOUNT ON; ${query}" | tr -d '\r' | sed '/^[[:space:]]*$/d'
}

sha256_file() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum "$1" | cut -d' ' -f1
  elif command -v shasum >/dev/null 2>&1; then
    shasum -a 256 "$1" | cut -d' ' -f1
  else
    echo "Neither sha256sum nor shasum is available." >&2
    exit 1
  fi
}

echo "Copying database sources into the container..."
docker exec -u 0 "${cid}" rm -rf /var/opt/mssql/restore
docker exec "${cid}" mkdir -p /var/opt/mssql/restore
for folder in schema seed migrations security tests; do
  docker cp "database/${folder}" "${cid}:/var/opt/mssql/restore/${folder}"
done

has_customer="$(scalar master "SELECT CASE WHEN OBJECT_ID(N'SocialMediaDB.dbo.Customer') IS NULL THEN 0 ELSE 1 END")"
if [ "${has_customer}" != "1" ]; then
  echo "Creating SocialMediaDB from the SQL sources..."
  run_sql master /var/opt/mssql/restore/schema/00_create_database.sql
  run_sql SocialMediaDB /var/opt/mssql/restore/schema/01_schema.sql
  run_sql SocialMediaDB /var/opt/mssql/restore/schema/02_programmability.sql
else
  echo "SocialMediaDB already exists; skipping the base schema."
fi

customer_count="$(scalar SocialMediaDB 'SELECT COUNT(*) FROM dbo.Customer')"
if [ "${customer_count}" = "0" ]; then
  echo "Loading demo data..."
  run_sql SocialMediaDB /var/opt/mssql/restore/seed/01_customers.sql
fi
run_sql SocialMediaDB /var/opt/mssql/restore/seed/02_reference.sql

migration_count="$(find database/migrations -maxdepth 1 -name '*.sql' | wc -l | tr -d ' ')"
if [ "${migration_count}" = "0" ]; then
  echo "No migrations found in database/migrations." >&2
  exit 1
fi

echo "Applying migrations..."

ledger_exists="$(scalar SocialMediaDB "SELECT CASE WHEN OBJECT_ID(N'dbo.Schema_Migrations', N'U') IS NULL THEN 0 ELSE 1 END")"
if [ "${ledger_exists}" != "1" ]; then
  run_sql SocialMediaDB /var/opt/mssql/restore/migrations/000_migration_ledger.sql
  ledger_hash="$(sha256_file database/migrations/000_migration_ledger.sql | tr '[:lower:]' '[:upper:]')"
  scalar SocialMediaDB "INSERT INTO dbo.Schema_Migrations (Migration, Checksum) VALUES (N'000_migration_ledger.sql', '${ledger_hash}')" >/dev/null
fi

applied_file="$(mktemp "${TMPDIR:-/tmp}/smdb-applied.XXXXXX")"
trap 'rm -f "${applied_file}"' EXIT
while IFS= read -r row; do
  [ -z "${row}" ] && continue
  name="${row%%|*}"
  checksum="${row##*|}"
  checksum="$(echo "${checksum}" | tr -d '[:space:]' | tr '[:lower:]' '[:upper:]')"
  echo "${name}|${checksum}" >> "${applied_file}"
done < <(scalar SocialMediaDB "SELECT Migration + '|' + Checksum FROM dbo.Schema_Migrations")

for migration in $(find database/migrations -maxdepth 1 -name '*.sql' | sort); do
  name="$(basename "${migration}")"
  hash="$(sha256_file "${migration}" | tr '[:lower:]' '[:upper:]')"
  container_path="/var/opt/mssql/restore/migrations/${name}"

  applied_row="$(grep -F "${name}|" "${applied_file}" | head -n1 || true)"
  if [ -n "${applied_row}" ]; then
    applied_hash="${applied_row#*|}"
    if [ "${applied_hash}" != "${hash}" ]; then
      echo "Migration ${name} changed after it was applied. Add a new migration file instead of editing it." >&2
      exit 1
    fi
    echo "  = ${name} (already applied)"
    continue
  fi

  run_sql SocialMediaDB "${container_path}"
  scalar SocialMediaDB "INSERT INTO dbo.Schema_Migrations (Migration, Checksum) VALUES (N'${name}', '${hash}')" >/dev/null
done

echo "Applying database roles..."
run_sql SocialMediaDB /var/opt/mssql/restore/security/roles.sql

if [ "${skip_verify}" = false ]; then
  echo "Running verification..."
  bash ./scripts/verify.sh "${cid}" "${SA_PASSWORD}" "${MSSQL_PORT}"
fi

recorded="$(scalar SocialMediaDB 'SELECT COUNT(*) FROM dbo.Schema_Migrations')"

echo ""
echo "SocialMediaDB is ready."
echo "  Server      : localhost,${MSSQL_PORT}"
echo "  Database    : SocialMediaDB"
echo "  User        : sa"
echo "  Migrations  : ${recorded} recorded"
echo "  Password    : .env (MSSQL_SA_PASSWORD)"
echo "  Next steps  : docs/README.md"
if [ -n "${generated_password}" ]; then
  echo "  Generated SA password: ${generated_password}"
fi
echo ""
echo "Optional backups are in database/backups/. BasicMedia is incomplete and cannot be restored."
