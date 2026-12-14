# Operations Runbook

Day-two tasks for the development database: health checks, backups, restores, resets,
migration failures and troubleshooting.

All commands assume the repository root and a running Docker stack. Replace
`social-media-db` if you changed the container name.

## Set the password variable

The SQL commands read `MSSQL_SA_PASSWORD` from the environment. Load it from `.env`
once per shell:

```bash
export MSSQL_SA_PASSWORD="$(grep -E '^MSSQL_SA_PASSWORD=' .env | cut -d= -f2-)"
```

```powershell
$env:MSSQL_SA_PASSWORD = ((Get-Content .env | Where-Object { $_ -match '^MSSQL_SA_PASSWORD=' }) -split '=', 2)[1].Trim()
```

---

## Health check

```bash
docker compose ps
docker compose logs --tail 50 sqlserver
./scripts/verify.sh
```

```powershell
docker compose ps
docker compose logs --tail 50 sqlserver
./scripts/verify.ps1
```

A healthy stack shows the container as `running (healthy)` and the smoke test prints
`VERIFY PASSED`. If the healthcheck is still starting, wait 30-60 seconds and retry.

Quick SQL check:

```bash
docker exec social-media-db /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -d SocialMediaDB \
  -Q "SELECT COUNT(*) AS customers FROM dbo.Customer; SELECT COUNT(*) AS migrations FROM dbo.Schema_Migrations;"
```

---

## Backup

Create the backup folder once:

```bash
docker exec -u 0 social-media-db mkdir -p /var/opt/mssql/backup
docker exec -u 0 social-media-db chown mssql /var/opt/mssql/backup
```

Take a compressed backup and copy it out:

```bash
docker exec social-media-db /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -b \
  -Q "BACKUP DATABASE SocialMediaDB TO DISK = '/var/opt/mssql/backup/SocialMediaDB.bak' WITH INIT, COMPRESSION, CHECKSUM"

docker cp social-media-db:/var/opt/mssql/backup/SocialMediaDB.bak ./SocialMediaDB.bak
```

Verify the backup:

```bash
docker exec social-media-db /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -b \
  -Q "RESTORE VERIFYONLY FROM DISK = '/var/opt/mssql/backup/SocialMediaDB.bak' WITH CHECKSUM"
```

Backups are not encrypted by default. Store them somewhere with access control and do not
commit them to the repository.

---

## Restore

Restore over a new database name so the original stays available:

```bash
docker cp ./SocialMediaDB.bak social-media-db:/var/opt/mssql/backup/SocialMediaDB.bak
```

```sql
RESTORE DATABASE SocialMediaDB_Restored
FROM DISK = '/var/opt/mssql/backup/SocialMediaDB.bak'
WITH MOVE 'SocialMediaDB' TO '/var/opt/mssql/data/SocialMediaDB_Restored.mdf',
     MOVE 'SocialMediaDB_log' TO '/var/opt/mssql/data/SocialMediaDB_Restored_log.ldf',
     RECOVERY, CHECKSUM;
```

The logical file names come from the original database. List them if the restore complains:

```sql
RESTORE FILELISTONLY FROM DISK = '/var/opt/mssql/backup/SocialMediaDB.bak';
```

---

## Reset the development database

```bash
docker compose down -v
./scripts/setup.sh
```

```powershell
docker compose down -v
./scripts/setup.ps1
```

`down -v` deletes the `mssql-data` volume, including every database and login. Take a
backup first if you added data. The setup script rebuilds 35 tables, 560 customers and
all 14 migration records.

To rebuild without deleting the volume, drop the database and run setup again:

```sql
ALTER DATABASE SocialMediaDB SET SINGLE_USER WITH ROLLBACK IMMEDIATE;
DROP DATABASE SocialMediaDB;
```

```bash
./scripts/setup.sh
```

---

## Migration failure

The runner applies migrations in name order and records each checksum. Common failures:

| Message | Meaning | Action |
| :--- | :--- | :--- |
| `Migration ... changed after it was applied` | An applied file was edited | Restore the original file; put the change in a new numbered migration |
| `SQL script failed: ...` | A migration raised an error | Read the SQL error, fix forward with a new migration, then re-run setup |
| `No migrations found` | Wrong working directory | Run from the repository root |
| `Login failed for user 'sa'` | `.env` and the volume password differ | Reset the volume or run `ALTER LOGIN` |

The ledger is the source of truth:

```sql
SELECT Migration, Checksum, Applied_At, Applied_By
FROM dbo.Schema_Migrations
ORDER BY Migration;
```

Never delete a ledger row to force a re-run. Fix forward.

---

## Roles and logins

The setup script creates the roles but not application logins. Add one login per
application:

```sql
CREATE LOGIN social_app WITH PASSWORD = '<strong-password>';
USE SocialMediaDB;
CREATE USER social_app FOR LOGIN social_app;
ALTER ROLE smdb_reader ADD MEMBER social_app;
ALTER ROLE smdb_writer ADD MEMBER social_app;
ALTER ROLE smdb_executor ADD MEMBER social_app;
```

Rotate a password:

```sql
ALTER LOGIN social_app WITH PASSWORD = '<new-strong-password>';
```

Remove access:

```sql
ALTER ROLE smdb_writer DROP MEMBER social_app;
ALTER ROLE smdb_reader DROP MEMBER social_app;
ALTER ROLE smdb_executor DROP MEMBER social_app;
DROP USER social_app;
DROP LOGIN social_app;
```

---

## Routine maintenance

| Task | Frequency | Command |
| :--- | :--- | :--- |
| Smoke test | After every setup or migration | `./scripts/verify.ps1` |
| Backup | Before migrations and before resets | See [Backup](#backup) |
| Index health | Monthly or after large data loads | `sys.dm_db_index_usage_stats` and `sys.dm_db_index_physical_stats` |
| Fragmentation | Only when above 30% and scans are slow | `ALTER INDEX ... REBUILD` in a maintenance window |
| Log growth | Monitor | `DBCC SQLPERF(LOGSPACE)`; back up or shrink only with a reason |
| Statistics | After large changes | `UPDATE STATISTICS` or let auto-update handle it |

Do not shrink the database file routinely. Grow it in sensible increments and monitor
free space instead.

---

## Troubleshooting

| Symptom | Likely cause | Fix |
| :--- | :--- | :--- |
| Container restarts in a loop | Weak SA password or too little memory | `docker compose logs sqlserver`; use a stronger password and at least 2 GB RAM |
| `port is already allocated` | Another SQL Server or container uses 1433 | Change `MSSQL_PORT` in `.env` |
| `Login failed for user 'sa'` | Volume was initialized with another password | `docker compose down -v` and set up again, or `ALTER LOGIN` |
| Healthcheck timeout | First start is slow | Wait, then check logs; increase Docker memory if needed |
| Smoke test fails on table count | A migration did not apply | Check `dbo.Schema_Migrations` and the setup output |
| `Sqlcmd: Error: Syntax error near ')'` in seed | `$(...)` in demo passwords interpreted as variables | Add `-x` to sqlcmd |
| Restore error 3132 for `basic-media.bak` | Incomplete backup set | Use the SQL sources; the file cannot be repaired |
| Disk full | Docker volume or backups grew | Remove old backups and unused images; `docker system df` |

---

## Clean uninstall

```bash
docker compose down -v
docker image rm mcr.microsoft.com/mssql/server:2022-latest
```

This deletes the database volume. Export anything you need first.
