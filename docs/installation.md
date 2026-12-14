# Installation and Setup

Three ways to get the database running. Docker is the fastest and the only path that also
applies the migrations and records them in the migration ledger.

## Requirements

- **Docker Desktop** with Docker Compose v2 and at least 2 GB of free memory.
- Or **SQL Server 2019+** with **SSMS** or Azure Data Studio.
- The SQL Server container image is `linux/amd64`. On Apple Silicon enable Rosetta
  virtualization in Docker Desktop, or use `mcr.microsoft.com/azure-sql-edge` (some 2022
  features are missing).

---

## Option A: Docker (recommended)

### 1. Clone the repository

```bash
git clone https://github.com/beydah/mssql-social-media-db.git
cd mssql-social-media-db
```

### 2. Run the setup script

Windows PowerShell:

```powershell
./scripts/setup.ps1
```

If the execution policy blocks the script:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\setup.ps1
```

macOS / Linux:

```bash
chmod +x scripts/setup.sh scripts/verify.sh
./scripts/setup.sh
```

### 3. What happens

1. `.env` is created from `.env.example` with a generated, strong SA password when it does
   not exist.
2. `docker compose up -d --wait` starts SQL Server 2022 and waits for its healthcheck.
3. `database/schema`, `database/seed`, `database/migrations`, `database/security` and
   `database/tests` are copied into the container.
4. `00_create_database.sql` creates `SocialMediaDB` with `Turkish_CI_AS` and enables
   read-committed snapshot isolation.
5. `01_schema.sql`, `02_programmability.sql`, `01_customers.sql` and `02_reference.sql`
   load the 25-table base schema, 560 demo customers and the reference rows required by
   `Create_User`.
6. `000_migration_ledger.sql` creates `dbo.Schema_Migrations`, then every remaining
   migration is applied in name order and recorded with a SHA-256 checksum.
7. `database/security/roles.sql` creates the application roles.
8. `scripts/verify.ps1` (or `.sh`) runs `database/tests/smoke_test.sql` and prints a
   schema summary.

Re-running is safe. The base bootstrap is skipped when `dbo.Customer` exists, the seeds
are guarded, and every migration is idempotent. If a migration file changed after it was
applied, the runner stops and asks for a new migration instead of drifting silently.

If you change the password in `.env` after the volume was initialized, the SA password
inside SQL Server does **not** change. Reset the volume (step 6) or run
`ALTER LOGIN sa WITH PASSWORD = ...` inside the container.

### 4. Connect

| Setting | Value |
| :--- | :--- |
| Server | `localhost,1433` |
| Authentication | SQL Server Authentication |
| Login | `sa` |
| Password | `MSSQL_SA_PASSWORD` in `.env` |
| Database | `SocialMediaDB` |
| Encrypt | yes; trust the self-signed certificate in development |

SSMS: enter `localhost,1433`, choose SQL Server Authentication, tick **Trust server
certificate**, then connect.

Command line:

```bash
docker exec -it social-media-db /opt/mssql-tools18/bin/sqlcmd \
  -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -d SocialMediaDB \
  -Q "SELECT COUNT(*) AS customers FROM dbo.Customer"
```

`$MSSQL_SA_PASSWORD` is already set inside the container. On the host, read it from
`.env`.

### 5. Port and password

Change the host port in `.env`:

```dotenv
MSSQL_PORT=1434
```

Then `docker compose up -d`. For a one-off run without editing `.env`:

```powershell
./scripts/setup.ps1 -Port 1434
```

```bash
MSSQL_PORT=1434 ./scripts/setup.sh
```

SQL Server requires at least 8 characters with three of: uppercase, lowercase, digits,
symbols. The generated password satisfies this.

### 6. Verify, reset or stop

```powershell
./scripts/verify.ps1            # smoke test and schema summary
```

```bash
./scripts/verify.sh             # smoke test and schema summary
docker compose down             # stop, keep the database volume
docker compose down -v          # stop and delete all data
docker compose logs -f sqlserver
```

After `down -v`, run the setup script again for a clean database.

---

## Option B: Restore a `.bak` in SSMS

Use this when you want the exact backup contents instead of the SQL scripts.

1. Open SSMS and connect to your instance.
2. Right-click **Databases** > **Restore Database...**
3. Choose **Device** > **...** > **Add** and select a backup from `database/backups/`.
4. On the **Files** page, move the `.mdf` / `.ldf` files to a folder your SQL Server
   service can write to.
5. Click **OK**.

| Backup | Restore as | Notes |
| :--- | :--- | :--- |
| `advanced-media.bak` | `SocialMediaDB_Advanced` | 26 tables including `sysdiagrams`, 8 procedures |
| `edu-media.bak` | `SocialMediaDB_Edu` | Same schema plus 560 customers |
| `basic-media.bak` | - | **Fails with error 3132**: the media set has two families but only one 3.1 MB file is published. Use the SQL scripts. |

Backups do **not** contain the migrations. If you restore `advanced-media.bak` and want
the feature tables, indexes and repairs, run every file in `database/migrations/` in name
order against the restored database. Start with `000_migration_ledger.sql`.

---

## Option C: Run the SQL scripts manually

Use SSMS or `sqlcmd` against an existing SQL Server instance.

1. Create a database named `SocialMediaDB` (or any name) with collation
   `Turkish_CI_AS`.
2. Run, in order, selecting the target database where noted:

   | Script | Database |
   | :--- | :--- |
   | `database/schema/00_create_database.sql` | `master` |
   | `database/schema/01_schema.sql` | `SocialMediaDB` |
   | `database/schema/02_programmability.sql` | `SocialMediaDB` |
   | `database/seed/01_customers.sql` | `SocialMediaDB` |
   | `database/seed/02_reference.sql` | `SocialMediaDB` |
   | `database/migrations/000`-`013` | `SocialMediaDB` |
   | `database/security/roles.sql` | `SocialMediaDB` |

3. When using `sqlcmd`, add `-x`. The demo passwords contain `$(...)` sequences that
   `sqlcmd` would otherwise interpret as scripting variables:

   ```bash
   sqlcmd -S localhost -U sa -P "<password>" -C -b -x -d SocialMediaDB \
     -i "database/schema/01_schema.sql"
   ```

`02_programmability.sql` also installs the SSMS diagram helper procedures. Skip it if you
do not use database diagrams; `007_fix_create_user.sql` still installs the fixed
application procedure.

> Manual execution does not write checksums to `dbo.Schema_Migrations`. If you later run
> `scripts/setup.ps1`, it will apply the migrations again (they are idempotent) and then
> record them.

---

## Verify the installation

The smoke test is the canonical check:

```powershell
./scripts/verify.ps1
```

```bash
./scripts/verify.sh
```

It asserts 35 application tables, 560 customers, at least 14 recorded migrations and the
state of every repair from migrations `007`-`013`. The registration procedure is tested
inside a transaction that is rolled back, so demo data does not change.

Manual equivalent:

```sql
SELECT COUNT(*) AS application_tables
FROM sys.tables
WHERE is_ms_shipped = 0
  AND name <> N'Schema_Migrations';      -- 35 after all migrations

SELECT COUNT(*) AS customers FROM dbo.Customer;                  -- 560
SELECT COUNT(*) AS migrations FROM dbo.Schema_Migrations;        -- 14
```

With only the base scripts (no migrations) the first query returns 25.

---

## Application roles

`database/security/roles.sql` creates three database roles:

| Role | Grants |
| :--- | :--- |
| `smdb_reader` | `SELECT` on schema `dbo` |
| `smdb_writer` | `SELECT`, `INSERT`, `UPDATE`, `DELETE` on schema `dbo` |
| `smdb_executor` | `EXECUTE` on schema `dbo` |

Applications may read the migration ledger but cannot modify it. Create one login per
application and add it to the roles it needs; do not use `sa`. See
[docs/usage.md](usage.md#security-roles).

---

## Troubleshooting

| Symptom | Cause | Fix |
| :--- | :--- | :--- |
| Port already allocated | Another SQL Server or container uses 1433 | Set `MSSQL_PORT` in `.env` or pass `-Port` |
| `Login failed for user 'sa'` | `.env` password changed after the volume was created | `docker compose down -v`, then set up again, or run `ALTER LOGIN` |
| Container exits during startup | Password fails complexity, or less than 2 GB RAM | Check `docker compose logs sqlserver`, use a stronger password |
| Healthcheck timeout | First startup is still initializing, or the host is slow | `docker compose logs -f sqlserver`, wait, then retry |
| Restore error 3132 for Basic | Incomplete media set | Use the SQL sources; the backup cannot be repaired |
| `Sqlcmd: Error: Syntax error near ')'` in the seed | `$(...)` inside demo passwords was treated as a variable | Add `-x` to sqlcmd |
| `permission denied` running `setup.sh` | Script is not executable | `chmod +x scripts/setup.sh scripts/verify.sh` |
| `Migration ... changed after it was applied` | An applied migration file was edited | Restore the file and add a new migration |
| Container name already in use | An old `social-media-db` container exists | `docker rm -f social-media-db` |

More runbooks: [docs/operations.md](operations.md).

---

## Clean uninstall

```bash
docker compose down -v
docker image rm mcr.microsoft.com/mssql/server:2022-latest
```

This deletes the database volume. Keep a backup first if you added data.
