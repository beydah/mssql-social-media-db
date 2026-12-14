#!/usr/bin/env bash
# Verifies a running SocialMediaDB container.
#
# Runs database/tests/smoke_test.sql and prints the schema summary. The smoke
# test fails when the table count, seed data, migration ledger or any repaired
# defect does not match the expected state.
#
# Usage:
#   ./scripts/verify.sh
#   ./scripts/verify.sh <container-id> <sa-password> <port>   # called by setup.sh
set -euo pipefail

cd "$(dirname "$0")/.."

cid="${1:-}"
SA_PASSWORD="${2:-}"
MSSQL_PORT="${3:-}"

if [ -z "${cid}" ]; then
  if ! command -v docker >/dev/null 2>&1; then
    echo "Docker CLI not found. Install Docker Desktop and try again." >&2
    exit 1
  fi
  cid="$(docker compose ps -q sqlserver | head -n1)"
  if [ -z "${cid}" ]; then
    echo "The sqlserver container is not running. Run ./scripts/setup.sh first." >&2
    exit 1
  fi
fi

if [ -z "${SA_PASSWORD}" ]; then
  if [ ! -f .env ]; then
    echo ".env not found. Run ./scripts/setup.sh first." >&2
    exit 1
  fi
  SA_PASSWORD="$(grep -E '^MSSQL_SA_PASSWORD=' .env | head -n1 | cut -d= -f2- | tr -d '\r')"
  SA_PASSWORD="${SA_PASSWORD%\"}"
  SA_PASSWORD="${SA_PASSWORD#\"}"
fi

if [ -z "${SA_PASSWORD}" ]; then
  echo "MSSQL_SA_PASSWORD is empty. Set it in .env (see .env.example)." >&2
  exit 1
fi

if [ -z "${MSSQL_PORT}" ]; then
  MSSQL_PORT="$(grep -E '^MSSQL_PORT=' .env 2>/dev/null | head -n1 | cut -d= -f2- | tr -d '\r')"
  MSSQL_PORT="${MSSQL_PORT:-1433}"
fi

sqlcmd='/opt/mssql-tools18/bin/sqlcmd'
test_path='/var/opt/mssql/restore/tests/smoke_test.sql'

if ! docker exec "${cid}" test -f "${test_path}"; then
  docker exec "${cid}" mkdir -p /var/opt/mssql/restore/tests
  docker cp database/tests/smoke_test.sql "${cid}:/var/opt/mssql/restore/tests/smoke_test.sql"
fi

echo "Running smoke test..."
docker exec "${cid}" "${sqlcmd}" -S localhost -U sa -P "${SA_PASSWORD}" -C -b -x -d SocialMediaDB -i "${test_path}"

summary="$(docker exec "${cid}" "${sqlcmd}" -S localhost -U sa -P "${SA_PASSWORD}" -C -b -d SocialMediaDB -h -1 -W -s '|' -Q "SET NOCOUNT ON;
SELECT
    (SELECT COUNT(*) FROM sys.tables WHERE is_ms_shipped = 0 AND name <> N'Schema_Migrations'),
    (SELECT COUNT(*) FROM dbo.Customer),
    (SELECT COUNT(*) FROM dbo.Schema_Migrations),
    (SELECT COUNT(*) FROM sys.foreign_keys),
    (SELECT COUNT(*) FROM sys.indexes AS i JOIN sys.tables AS t ON t.object_id = i.object_id WHERE t.is_ms_shipped = 0 AND t.name <> N'Schema_Migrations' AND i.type = 2 AND i.is_primary_key = 0 AND i.is_unique_constraint = 0);" | tr -d '\r' | sed '/^[[:space:]]*$/d' | head -n1)"

IFS='|' read -r tables customers migrations foreign_keys indexes <<< "${summary}"

echo ""
echo "Schema summary"
echo "  Tables       : ${tables}"
echo "  Customers    : ${customers}"
echo "  Migrations   : ${migrations}"
echo "  Foreign keys : ${foreign_keys}"
echo "  Indexes      : ${indexes}"
echo "  Server       : localhost,${MSSQL_PORT}"
echo ""
echo "VERIFY PASSED"
