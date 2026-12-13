# SQL source scripts

These scripts are the version-controllable source of the database, extracted from
`AdvancedMedia_DB.bak` with `mssql-scripter` on 2026-12-13.

| Order | File | Contents |
| :--- | :--- | :--- |
| 1 | `00_create_database.sql` | Creates `SocialMediaDB` with `Turkish_CI_AS` and enables read-committed snapshot |
| 2 | `01_schema.sql` | 25 tables, primary/unique keys, defaults, check constraints, 54 foreign keys |
| 3 | `02_programmability.sql` | `dbo.Create_User` plus the SSMS diagram helper procedures |
| 4 | `03_seed_customers.sql` | 560 demo customers from `EduMedia_DB` |
| 5 | `04_seed_reference.sql` | Minimal language, location and lookup rows (needed by `Create_User`) |

`sysdiagrams` and its helper procedures are excluded from `01_schema.sql` because
they are SSMS tooling, not application schema. They remain in `02_programmability.sql`
only because the original backup contained them; you can skip that file if you do
not use database diagrams.

## Run with sqlcmd in the container

```bash
docker exec -i social-media-db /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -b -x -d master \
  -i /var/opt/mssql/restore/sql/00_create_database.sql

docker exec -i social-media-db /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -b -x -d SocialMediaDB \
  -i /var/opt/mssql/restore/sql/01_schema.sql
```

Then repeat for `02_programmability.sql`, `03_seed_customers.sql` and
`04_seed_reference.sql` with `-d SocialMediaDB`, and apply every file in
`MIGRATIONS/` in name order. The `-x` flag matters: the demo passwords contain
`$(...)` sequences that sqlcmd would otherwise treat as variables.

`scripts/restore.ps1` and `scripts/restore.sh` do all of this in one step.

## Regenerating

The scripts were produced from a restored copy of the backup:

```bash
mssql-scripter --connection-string "$CS" --script-create \
  --file-path 01_schema.sql --include-types Table --exclude-headers
```

The original `.bak` files stay in `DATABASES/`. Note that `BasicMedia_DB.bak` is an
incomplete media set (two families, one file) and cannot be restored; use these SQL
scripts instead.
