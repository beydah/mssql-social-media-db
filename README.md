<p align="center">
  <img src="./docs/assets/banner.svg" alt="mssql-social-media-db" width="100%" />
</p>

# Social Media Database (SQL Server)

[![License](https://img.shields.io/badge/License-MIT-green?style=flat-square)](LICENSE)
[![Database](https://img.shields.io/badge/Database-SQL%20Server%202022-red?style=flat-square)](https://www.microsoft.com/en-us/sql-server)
[![Status](https://img.shields.io/badge/Status-Active-blue?style=flat-square)](https://github.com/beydah/mssql-social-media-db)

A complete SQL Server data layer for a social networking product: a 25-table base
schema, 560 demo customers, ten feature migrations, a checksum-based migration ledger,
Docker setup, Mermaid ERDs and documentation generated from the live database.

This is a **starter kit for the data layer**, not a full application. It gives you a
realistic schema to build on, a reproducible local database and the migration tooling to
change it safely.

---

## Quick Start (Docker)

**Prerequisites:** Docker Desktop with Docker Compose v2 and at least 2 GB of free memory.

```powershell
git clone https://github.com/beydah/mssql-social-media-db.git
cd mssql-social-media-db
./scripts/setup.ps1        # Windows PowerShell
```

```bash
# macOS / Linux
./scripts/setup.sh
```

The setup script:

1. Creates `.env` with a generated SA password when the file is missing.
2. Starts SQL Server 2022 and waits for the healthcheck.
3. Loads the base schema, 560 demo customers and reference rows.
4. Applies every migration in order and records its SHA-256 checksum.
5. Creates the `smdb_reader`, `smdb_writer` and `smdb_executor` roles.
6. Runs `database/tests/smoke_test.sql`.

Re-running is safe. The base schema is skipped when `dbo.Customer` exists, and a
migration that changed after it was applied stops the run instead of silently drifting.

| Setting | Value |
| :--- | :--- |
| Server | `localhost,1433` (change with `MSSQL_PORT` in `.env`) |
| Database | `SocialMediaDB` |
| User | `sa` |
| Password | `MSSQL_SA_PASSWORD` in `.env` |

Verify the installation at any time:

```powershell
./scripts/verify.ps1
```

```bash
./scripts/verify.sh
```

Manual setup, backup restore and troubleshooting: [docs/installation.md](docs/installation.md).
Connection strings, ORM examples and common queries: [docs/usage.md](docs/usage.md).

---

## What Is Inside

| Item | Details |
| :--- | :--- |
| Base schema | 25 application tables, 248 columns, 54 foreign keys, 13 unique constraints |
| After migrations | 35 application tables, 313 columns, 74 foreign keys |
| Demo data | 560 customers plus minimal reference rows |
| Migrations | `000` ledger + `001`-`013`, forward-only and idempotent |
| Stored procedures | `dbo.Create_User` (the original backups also contain 7 SSMS diagram helpers, not installed by the SQL source) |
| Security | `smdb_reader`, `smdb_writer` and `smdb_executor` database roles |
| Tests | Transactional smoke test covering the schema, seed and repairs |
| Docs | Architecture, installation, usage, features, operations, migrations, ADRs, ERD and a generated database reference |

### Repository layout

```text
database/
  schema/               create, tables, programmable objects
  seed/                 demo customers and reference rows
  migrations/           000 ledger + 001-013 forward migrations
  security/             database roles and grants
  tests/                smoke test run by verify scripts
  backups/              original .bak files (BasicMedia is incomplete)
docs/
  architecture.md       design, layers and data flow
  installation.md       Docker, backup restore and manual setup
  usage.md              connection strings, ORMs and queries
  features.md           feature map, schema size and limitations
  operations.md         backup, reset, troubleshooting and runbooks
  migrations.md         migration policy and authoring guide
  database-reference.md generated table/column/relationship reference
  adr/                  architecture decision records
  diagrams/             full and overview Mermaid ERDs plus original PDFs
scripts/
  setup.ps1 / .sh       build or update the database
  verify.ps1 / .sh      run the smoke test and print a summary
  generate_docs.py      regenerate the database reference and ERDs
  check_docs.py         check relative links in Markdown docs
docker-compose.yml      SQL Server 2022 service with healthcheck
.env.example            connection settings template
```

---

## Database at a Glance

The schema is centered on `dbo.Customer` and `dbo.Content`:

- **Identity and social graph:** `Customer`, `Settings`, `Follow`, `Request`, `Blocking`, `Location`, `Language`, `Cookies`, `User_Logs`
- **Content and engagement:** `Content`, `Comment`, `Liked`, `Hashtag`, `Hashtag_Category`, `Notification`, `Bookmark`, `Story`, `Poll`, `Mention`, `Media`
- **Messaging:** `Conversation`, `Message`
- **Moderation:** `Report`, `Report_Type`
- **Recommendations and analytics:** `Algorithm`, `Analytics`, `Recommendation_Content`, `Recommendation_User`
- **Advertising:** `AD`

Open the [full ERD](docs/diagrams/erd.md) or the [overview](docs/diagrams/erd-overview.md).
The complete column reference is in [docs/database-reference.md](docs/database-reference.md).

---

## Migrations

| Migration | Adds or fixes |
| :--- | :--- |
| `000_migration_ledger.sql` | `dbo.Schema_Migrations` history table |
| `001_bookmarks.sql` | Saved posts and collections |
| `002_stories.sql` | 24-hour stories and seen state |
| `003_polls.sql` | Polls, options and votes |
| `004_mentions.sql` | `@mentions` in posts, comments and messages |
| `005_media_variants.sql` | Media assets and renditions |
| `006_indexes.sql` | Indexes for every FK plus feed, messaging and moderation paths |
| `007_fix_create_user.sql` | Repairs the registration procedure |
| `008_fix_report_type_default.sql` | Replaces the invalid `96:00:00` time default |
| `009_rename_identifiers.sql` | Fixes four column typos and the algorithm type value |
| `010_phone_as_text.sql` | `Customer.Phone` becomes `varchar(20)` with a format check |
| `011_location_natural_key.sql` | Replaces over-strict location keys with natural keys |
| `012_payment_token.sql` | Removes card columns and adds `AD.Payment_Token` |
| `013_widen_narrow_columns.sql` | Widens counters and `Notification.ID` to `int` |

The runner records each applied file with a SHA-256 checksum and refuses to re-apply a
file whose contents changed. Add a new migration instead of editing an old one. See
[docs/migrations.md](docs/migrations.md) and
[database/migrations/README.md](database/migrations/README.md).

---

## Backups

| Backup | Size | Status |
| :--- | ---: | :--- |
| `database/backups/basic-media.bak` | 3.1 MB | **Cannot be restored.** The media set declares two families but only one file is published; SQL Server raises error 3132. Use the SQL sources instead. |
| `database/backups/advanced-media.bak` | 6.4 MB | Restores. Source of the extracted schema and `Create_User`. |
| `database/backups/edu-media.bak` | 7.1 MB | Restores. Source of the 560 demo customers. |

The SQL scripts are the recommended path: they are readable, diffable and do not depend
on backup media. See [database/README.md](database/README.md).

---

## Connect and Use

```text
Server=localhost,1433;Database=SocialMediaDB;User Id=sa;Password=<from .env>;TrustServerCertificate=True;Encrypt=True
```

```bash
# Prisma: introspect the existing schema
npx prisma db pull

# EF Core: scaffold a DbContext
dotnet ef dbcontext scaffold "Server=localhost,1433;Database=SocialMediaDB;User Id=sa;Password=<from .env>;TrustServerCertificate=True;" Microsoft.EntityFrameworkCore.SqlServer -o Models
```

Do not ship `sa`. Create an application login and add it to the roles in
`database/security/roles.sql`:

```sql
CREATE LOGIN social_app WITH PASSWORD = '<strong-password>';
USE SocialMediaDB;
CREATE USER social_app FOR LOGIN social_app;
ALTER ROLE smdb_reader ADD MEMBER social_app;
ALTER ROLE smdb_writer ADD MEMBER social_app;
ALTER ROLE smdb_executor ADD MEMBER social_app;
```

More examples, including Node.js, Python and common feed/moderation queries, are in
[docs/usage.md](docs/usage.md).

---

## Documentation

| Page | What it covers |
| :--- | :--- |
| [docs/architecture.md](docs/architecture.md) | Layers, entity groups, data flow and design decisions |
| [docs/installation.md](docs/installation.md) | Docker, `.bak` restore and manual SQL setup |
| [docs/usage.md](docs/usage.md) | Connection strings, ORMs, queries, backup and reset |
| [docs/features.md](docs/features.md) | Feature map, schema size, integrity rules and limitations |
| [docs/operations.md](docs/operations.md) | Health checks, backups, resets and troubleshooting |
| [docs/migrations.md](docs/migrations.md) | Migration policy, checksums and authoring steps |
| [docs/database-reference.md](docs/database-reference.md) | Every table, column and relationship |
| [docs/adr/](docs/adr/README.md) | Architecture decision records |

---

## Known Limitations

1. **Plaintext password column.** `Customer.Password` is `varchar(100)`. Hash passwords in
   the application with Argon2id or bcrypt before calling `dbo.Create_User`.
2. **Denormalized counters.** `Follower_Count`, `Like_Count` and similar columns are not
   maintained by triggers; the application owns them.
3. **All foreign keys are `NO ACTION`.** Delete order is the application's responsibility.
4. **No soft delete, rowversion or audit columns** beyond `User_Logs`.
5. **`basic-media.bak` is incomplete** and cannot be restored (error 3132). Use the SQL
   sources.
6. **Collation is `Turkish_CI_AS`.** String comparisons follow Turkish casing rules.
7. **The repository ships no API, authentication or scheduled jobs.** It is a data layer.

The card data, phone type, location keys, identifier typos and narrow integer columns
from the original backup are fixed by migrations `009`-`013`.

---

## Roadmap

- [x] Docker Compose setup with healthcheck
- [x] SQL source extracted from the backups
- [x] Mermaid ERD and database reference
- [x] Forward migrations with a checksum ledger
- [x] Index pass covering every foreign key
- [x] Schema repairs and security roles
- [x] Smoke test and CI workflow
- [ ] Reference API (NestJS or .NET)
- [ ] Integration test suite for posts, comments, likes, bookmarks and polls
- [ ] Counter-maintenance jobs or triggers

---

## Contributing

Read [CONTRIBUTING.md](CONTRIBUTING.md) and [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md).
Schema changes need a new numbered migration and a passing `./scripts/verify.ps1` (or
`verify.sh`).

## License

Distributed under the MIT License. See [LICENSE](LICENSE).

---

<div align="center">
  <p>Maintained by <a href="https://github.com/beydah">Beydah Saglam</a></p>
  <p>
    <a href="mailto:info.beydahsaglam@gmail.com">Contact</a> ·
    <a href="https://github.com/beydah/mssql-social-media-db/issues">Report Issue</a>
  </p>
</div>
