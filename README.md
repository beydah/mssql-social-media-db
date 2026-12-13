<p align="center">
  <img src="./docs/assets/banner.svg" alt="mssql-social-media-db" width="100%" />
</p>

# 📱 Social Media Database Template

[![License](https://img.shields.io/badge/License-MIT-green?style=flat-square)](LICENSE)
[![Database](https://img.shields.io/badge/Database-SQL%20Server-red?style=flat-square)](https://www.microsoft.com/en-us/sql-server)
[![Status](https://img.shields.io/badge/Status-Active-blue?style=flat-square)](https://github.com/beydah/Social-Media-Database)

> A complete SQL Server schema for a social networking product, with a one-command Docker setup, version-controlled SQL sources, Mermaid ERDs and forward migrations.

This repository is a **data-layer starter kit** for apps similar to Instagram, X or LinkedIn. It contains the original 25-table schema, a demo data set, the extracted SQL source, eight migrations that expand and repair the schema, and documentation generated from the live database.

---

## 🚀 Quick Start (Docker)

**Prerequisites:** Docker Desktop with Docker Compose v2 and at least 2 GB of free memory.

```powershell
git clone https://github.com/beydah/Social-Media-Database.git
cd Social-Media-Database
./scripts/restore.ps1        # Windows PowerShell
```

```bash
# macOS / Linux
./scripts/restore.sh
```

The script creates `.env` with a generated SA password, starts SQL Server 2022, creates `SocialMediaDB`, loads the schema and demo data, applies all migrations, and verifies the result.

| Setting | Value |
| :--- | :--- |
| Server | `localhost,1433` (change with `MSSQL_PORT` in `.env`) |
| Database | `SocialMediaDB` |
| User | `sa` |
| Password | `MSSQL_SA_PASSWORD` in `.env` |

Then connect with SSMS, Azure Data Studio, DBeaver or your application. See [INSTALLATION.md](DOCUMENTS/INSTALLATION.md) for manual setup and troubleshooting.

---

## 📦 What Is Inside

| Item | Details |
| :--- | :--- |
| Base schema | 25 application tables, 248 columns, 54 foreign keys, 13 unique constraints |
| After migrations | 35 application tables, 316 columns, 74 foreign keys, 74 additional nonclustered indexes |
| Demo data | 560 customers from `EduMedia_DB` plus minimal reference rows |
| Stored procedures | `dbo.Create_User` (repaired by migration 007) and 7 SSMS diagram helpers |
| SQL source | `DATABASES/sql/` — create, schema, programmable objects, seed |
| Migrations | `MIGRATIONS/` — bookmarks, stories, polls, mentions, media variants, indexes, two repairs |
| Diagrams | Full Mermaid ERD and relationship-only overview in `DIAGRAMS/` |
| Documentation | Installation, features, usage and a generated database reference |

### Repository layout

```text
DATABASES/
  *.bak                  original backups (see the warning below)
  sql/                   version-controlled schema and seed scripts
DOCUMENTS/
  DATABASE.md            generated table/column/relationship reference
  FEATURES.md            feature map, limitations, modernization notes
  INSTALLATION.md        Docker, SSMS and manual setup
  USAGE.md               connection strings, ORMs and common queries
DIAGRAMS/
  ERD.md                 full Mermaid ERD
  ERD-overview.md        relationship-only map
  *.pdf                  original SSMS / Excel diagrams
MIGRATIONS/              eight forward, idempotent migrations
scripts/                 restore.ps1 and restore.sh
docker-compose.yml       SQL Server 2022 service + healthcheck
.env.example             connection settings template
```

---

## 🏗️ Database at a Glance

The schema is centered on `dbo.Customer` and `dbo.Content`:

- **Identity & social graph:** `Customer`, `Settings`, `Follow`, `Request`, `Blocking`, `Location`, `Language`
- **Content & engagement:** `Content`, `Comment`, `Liked`, `Hashtag`, `Hashtag_Category`, `Notification`
- **Messaging:** `Conversation`, `Message`
- **Moderation:** `Report`, `Report_Type`
- **Recommendations:** `Algorithm`, `Analytics`, `Recommendation_Content`, `Recommendation_User`
- **Advertising & audit:** `AD`, `Cookies`, `User_Logs`

Open the [full ERD](DIAGRAMS/ERD.md) or the [overview](DIAGRAMS/ERD-overview.md). A complete column reference lives in [DATABASE.md](DOCUMENTS/DATABASE.md).

### Added by migrations

| Migration | Adds |
| :--- | :--- |
| `001_bookmarks.sql` | Saved posts and collections |
| `002_stories.sql` | 24-hour stories and seen state |
| `003_polls.sql` | Polls, options and votes |
| `004_mentions.sql` | `@mentions` in posts, comments and messages |
| `005_media_variants.sql` | Media assets and renditions (thumbnail, small, medium, large) |
| `006_indexes.sql` | Indexes for feeds, messaging, moderation and every FK |
| `007_fix_create_user.sql` | Fixes the broken registration procedure |
| `008_fix_report_type_default.sql` | Replaces an invalid `time` default |

Migrations are idempotent, forward-only and safe to re-run. See [MIGRATIONS/README.md](MIGRATIONS/README.md).

---

## 🗄️ About the `.bak` Files

| Backup | Size | Status |
| :--- | ---: | :--- |
| `BasicMedia_DB.bak` | 3.1 MB | ❌ **Cannot be restored.** The media set declares two families but only one file is published; SQL Server raises error 3132. Use `DATABASES/sql/` instead. |
| `AdvancedMedia_DB.bak` | 6.4 MB | ✅ Restores. Source of the extracted schema and `Create_User`. |
| `EduMedia_DB.bak` | 7.1 MB | ✅ Restores. Source of the 560 demo customers. |

The SQL scripts are the recommended path: they are readable, diffable and do not depend on backup media. See [DATABASES/sql/README.md](DATABASES/sql/README.md).

---

## 💻 Connect and Use

```text
Server=localhost,1433;Database=SocialMediaDB;User Id=sa;Password=<from .env>;TrustServerCertificate=True;Encrypt=True
```

```bash
# Prisma: introspect the existing schema
npx prisma db pull

# EF Core: scaffold a DbContext
dotnet ef dbcontext scaffold "Server=localhost,1433;Database=SocialMediaDB;User Id=sa;Password=<from .env>;TrustServerCertificate=True;" Microsoft.EntityFrameworkCore.SqlServer -o Models
```

More examples, including Node.js and common feed/moderation queries, are in [USAGE.md](DOCUMENTS/USAGE.md).

---

## 💡 Modernization Notes

The schema is intentionally monolithic and complete. For high-scale systems, split these responsibilities:

| Area | Current implementation | Modern alternative |
| :--- | :--- | :--- |
| Sessions | `Cookies` table | Redis or another in-memory store |
| Feed | SQL queries over `Content` / `Follow` | Fan-out on write + cache / NoSQL feed |
| Media | URLs in `Content` | S3, Azure Blob or MinIO; keep metadata in SQL |
| Analytics | `Analytics` table | ClickHouse, Snowflake or a warehouse |
| Chat | `Message` table | Dedicated messaging store for very high volume |
| Payments | Card fields in `AD` | ❌ Remove them; use a payment provider token |

`DOCUMENTS/DATABASE.md` lists the concrete schema issues to fix before production, including plaintext password storage, the `int` phone column, strict `Location` constraints and missing counter maintenance.

---

## 🗺️ Roadmap

- [x] Docker Compose setup with healthcheck
- [x] SQL source extracted from the backups
- [x] Mermaid ERD and database reference
- [x] Forward migrations for bookmarks, stories, polls, mentions and media
- [x] Index pass covering every foreign key
- [ ] Reference API (NestJS / .NET)
- [ ] Integration tests for `Create_User` and the migrations
- [ ] Social graph export to Neo4j

---

## 🤝 Contributing

1. Fork the project.
2. Create a feature branch (`git checkout -b feature/AmazingFeature`).
3. Commit your changes.
4. Push the branch and open a pull request.

Please read [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md) first.

---

## 📄 License

Distributed under the MIT License. See [LICENSE](LICENSE).

---

<div align="center">
  <p>Maintained by <a href="https://github.com/beydah">Beydah Sağlam</a></p>
  <p>
    <a href="mailto:info.beydahsaglam@gmail.com">Contact</a> •
    <a href="https://github.com/beydah/Social-Media-Database/issues">Report Issue</a>
  </p>
</div>
