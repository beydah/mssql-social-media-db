# 📥 Installation & Setup

Three ways to get the database running. Docker is the fastest and the only one that
also applies the migrations automatically.

## Requirements

- **Docker Desktop** with Docker Compose v2 (recommended), at least 2 GB of free memory.
- Or **SQL Server 2019+** with **SSMS** / Azure Data Studio.
- The SQL Server container image is `linux/amd64`. On Apple Silicon enable Rosetta
  virtualization in Docker Desktop, or use `mcr.microsoft.com/azure-sql-edge`
  (some 2022 features are missing).

---

## Option A — Docker (recommended)

### 1. Clone the repository

```bash
git clone https://github.com/beydah/Social-Media-Database.git
cd Social-Media-Database
```

### 2. Run the restore script

Windows PowerShell:

```powershell
./scripts/restore.ps1
```

If the execution policy blocks the script:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\restore.ps1
```

macOS / Linux:

```bash
chmod +x scripts/restore.sh
./scripts/restore.sh
```

### 3. What happens

1. `.env` is created from `.env.example` with a generated, strong SA password.
2. `docker compose up -d --wait` starts SQL Server 2022 and waits for its healthcheck.
3. `DATABASES/sql/` and `MIGRATIONS/` are copied into the container.
4. `00_create_database.sql` creates `SocialMediaDB` with `Turkish_CI_AS` and enables
   read-committed snapshot isolation.
5. `01_schema.sql`, `02_programmability.sql`, `03_seed_customers.sql` and
   `04_seed_reference.sql` load the base schema, 560 demo customers and the reference
   rows required by `Create_User`.
6. All eight migrations are applied in name order.
7. A verification query reports the table and customer counts.

Re-running is safe. The base bootstrap is skipped when `dbo.Customer` already exists,
and migrations only create what is missing. If you change the password in `.env` after
the volume was initialized, the SA password inside SQL Server does **not** change; reset
the volume (step 6) or run `ALTER LOGIN sa WITH PASSWORD = ...` inside the container.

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
./scripts/restore.ps1 -Port 1434
```

SQL Server requires at least 8 characters with three of: uppercase, lowercase, digits,
symbols. The generated password satisfies this.

### 6. Reset or stop

```bash
docker compose down          # stop, keep the database volume
docker compose down -v       # stop and delete all data
docker compose logs -f sqlserver
```

After `down -v`, run the restore script again for a clean database.

---

## Option B — Restore a `.bak` in SSMS

Use this when you want the exact backup contents instead of the SQL scripts.

1. Open SSMS and connect to your instance.
2. Right-click **Databases** → **Restore Database…**
3. Choose **Device** → **…** → **Add** and select a backup from `DATABASES/`.
4. On the **Files** page, move the `.mdf` / `.ldf` files to a folder your SQL Server
   service can write to.
5. Click **OK**.

| Backup | Restore as | Notes |
| :--- | :--- | :--- |
| `AdvancedMedia_DB.bak` | `SocialMediaDB_Advanced` | 26 tables including `sysdiagrams`, 8 procedures |
| `EduMedia_DB.bak` | `SocialMediaDB_Edu` | Same schema plus 560 customers |
| `BasicMedia_DB.bak` | — | ❌ **Fails with error 3132**: the media set has two families but only one 3.1 MB file is published. Use the SQL scripts. |

Backups do **not** contain the migrations. If you restore `AdvancedMedia_DB.bak` and
want the new tables, indexes and the repaired procedure, run every file in `MIGRATIONS/`
in name order against the restored database.

---

## Option C — Run the SQL scripts manually

Use SSMS or `sqlcmd` against an existing SQL Server instance.

1. Create a database named `SocialMediaDB` (or any name) with collation
   `Turkish_CI_AS`.
2. Run, in order, selecting the target database where noted:

   | Script | Database |
   | :--- | :--- |
   | `DATABASES/sql/00_create_database.sql` | `master` |
   | `DATABASES/sql/01_schema.sql` | `SocialMediaDB` |
   | `DATABASES/sql/02_programmability.sql` | `SocialMediaDB` |
   | `DATABASES/sql/03_seed_customers.sql` | `SocialMediaDB` |
   | `DATABASES/sql/04_seed_reference.sql` | `SocialMediaDB` |
   | `MIGRATIONS/001…008` | `SocialMediaDB` |

3. When using `sqlcmd`, add `-x`. The demo passwords contain `$(...)` sequences that
   `sqlcmd` would otherwise interpret as scripting variables:

   ```bash
   sqlcmd -S localhost -U sa -P "<password>" -C -b -x -d SocialMediaDB \
     -i "DATABASES/sql/01_schema.sql"
   ```

`02_programmability.sql` also installs the SSMS diagram helper procedures. Skip it if
you do not use database diagrams; `007_fix_create_user.sql` still installs the fixed
application procedure.

---

## Verify the installation

```sql
SELECT COUNT(*) AS application_tables
FROM sys.tables
WHERE is_ms_shipped = 0;              -- 35 after all migrations

SELECT COUNT(*) AS customers FROM dbo.Customer;   -- 560

SELECT COUNT(*) AS migrations_objects
FROM sys.tables
WHERE name IN ('Bookmark', 'Story', 'Poll', 'Mention', 'Media');  -- 5
```

With only the base scripts (no migrations) the first query returns 25.

---

## Troubleshooting

| Symptom | Cause | Fix |
| :--- | :--- | :--- |
| Port already allocated | Another SQL Server or container uses 1433 | Set `MSSQL_PORT` in `.env` or pass `-Port` |
| `Login failed for user 'sa'` | `.env` password changed after the volume was created | `docker compose down -v`, then restore again, or run `ALTER LOGIN` |
| Container exits during startup | Password fails complexity, or less than 2 GB RAM | Check `docker compose logs sqlserver`, use a stronger password |
| Healthcheck timeout | First startup is still initializing, or the host is slow | `docker compose logs -f sqlserver`, wait, then retry |
| Restore error 3132 for Basic | Incomplete media set | Use `DATABASES/sql/`; the backup cannot be repaired |
| `Sqlcmd: Error: Syntax error near ')'` in the seed | `$(...)` inside demo passwords was treated as a variable | Add `-x` to sqlcmd |
| `permission denied` running `restore.sh` | Script is not executable | `chmod +x scripts/restore.sh` |
| Container name already in use | An old `social-media-db` container exists | `docker rm -f social-media-db` |

---

## Clean uninstall

```bash
docker compose down -v
docker image rm mcr.microsoft.com/mssql/server:2022-latest
```

This deletes the database volume. Keep a backup first if you added data.
