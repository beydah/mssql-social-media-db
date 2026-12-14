<div align="center">

<img src="./assets/banner.svg" alt="mssql-social-media-db — Production SQL Server 2022 Social Media Schema" width="100%" />

<br />

[![SQL CI](https://img.shields.io/github/actions/workflow/status/beydah/mssql-social-media-db/sql-ci.yml?branch=main&style=flat-square&label=SQL%20CI)](https://github.com/beydah/mssql-social-media-db/actions/workflows/sql-ci.yml)
[![SQL Server 2022](https://img.shields.io/badge/SQL%20Server-2022-ef4444?style=flat-square)](https://www.microsoft.com/en-us/sql-server)
[![Tables: 36](https://img.shields.io/badge/tables-36%20domain-27272a?style=flat-square)](./database-reference.md)
[![Migrations: 000-017](https://img.shields.io/badge/migrations-18%20verified-22c55e?style=flat-square)](../database/migrations/README.md)
[![License: MIT](https://img.shields.io/badge/license-MIT-eab308?style=flat-square)](../LICENSE)
[![Release](https://img.shields.io/github/v/release/beydah/mssql-social-media-db?style=flat-square)](https://github.com/beydah/mssql-social-media-db/releases)

<p>
  <strong>Production-grade SQL Server 2022 social platform data layer.</strong><br />
  <strong>36 domain tables</strong>, <strong>334 columns</strong>, <strong>77 foreign keys</strong>, <strong>83 indexes</strong>, <strong>18 checksum-verified migrations</strong>, <strong>5 views</strong>, <strong>6 transactional stored procedures</strong>, Dynamic Data Masking, soft deletes with <code>Row_Version</code>, and a hybrid <code>User_Timeline</code> feed — up in one Docker command.
</p>

<p>
  <a href="#set-up-with-an-ai-agent">AI Agent Prompt</a> &nbsp;·&nbsp;
  <a href="#core-entity-diagram">Core ERD</a> &nbsp;·&nbsp;
  <a href="#quickstart-60-seconds">Quickstart</a> &nbsp;·&nbsp;
  <a href="#programmable-layer">Views &amp; SPs</a> &nbsp;·&nbsp;
  <a href="#documentation">Docs</a>
</p>

</div>

---

## Set up with an AI Agent

Paste this prompt into **Claude Code**, **Codex**, **Cursor**, **Antigravity**, or **OpenBot** to stand up, verify, and scaffold an ORM against `SocialMediaDB`:

```text
Inspect https://github.com/beydah/mssql-social-media-db:
1. Run `python -m pytest -v` and `python scripts/check_docs.py` to verify migrations (000-017), security roles, and schema contracts without touching Docker yet.
2. When I confirm Docker Desktop is running, execute `./scripts/setup.ps1` (Windows) or `./scripts/setup.sh` (macOS/Linux) to boot SQL Server 2022, apply all 18 SHA-256 migrations, seed 560 users, and run `database/tests/smoke_test.sql`.
3. Create a least-privilege application login (using `smdb_reader`, `smdb_writer`, `smdb_executor` from `database/security/roles.sql`) and show me the Prisma or EF Core scaffold command for my backend stack.
```

---

## Core Entity Diagram

Simplified map of the primary social graph, content, hybrid timeline, messaging, and moderation entities. Open the full auto-generated Mermaid ERDs: [erd.md](./diagrams/erd.md) (all 36 tables & 334 columns) or [erd-overview.md](./diagrams/erd-overview.md) (relationships only).

```mermaid
erDiagram
    Customer ||--o{ Content : authors
    Customer ||--o{ Comment : writes
    Customer ||--o{ Follow : follows
    Customer ||--o{ Liked : likes
    Customer ||--o{ Bookmark : saves
    Customer ||--o{ Story : publishes
    Customer ||--o{ User_Timeline : receives
    Customer ||--o{ Notification : notified
    Customer ||--o{ Conversation : participates
    Customer ||--o{ Report : submits

    Content ||--o{ Comment : has
    Content ||--o{ Liked : receives
    Content ||--o{ Media : attaches
    Content ||--o| Poll : embeds
    Content ||--o{ User_Timeline : fanned_out

    Conversation ||--|{ Message : contains
    Report_Type ||--o{ Report : classifies
```

---

## Quickstart (60 Seconds)

### Option A — Live SQL Server 2022 via Docker (Recommended)
Requires Docker Desktop (Compose v2, >= 2 GB RAM):

```powershell
git clone https://github.com/beydah/mssql-social-media-db.git
cd mssql-social-media-db
./scripts/setup.ps1          # Windows PowerShell (or ./scripts/setup.sh on macOS/Linux)
./scripts/verify.ps1         # Re-run full transactional smoke test + schema summary
```

The bootstrap script generates `.env` with a strong SA password if missing, starts `mcr.microsoft.com/mssql/server:2022-latest`, loads the 25-table base schema and 560 demo customers, applies migrations `000`–`017` with SHA-256 drift detection, provisions least-privilege database roles, and executes `database/tests/smoke_test.sql`. Re-running is a safe idempotent no-op.

### Option B — Zero-Docker Static Verification
```bash
python -m pytest -v          # 5 static test suites (migrations, schema contracts, security, links, layout)
python scripts/check_docs.py # Verify zero broken relative links
```

---

## Schema & Modernization Highlights

| Dimension | Verified Live State (`000`–`017`) |
| :--- | :--- |
| **Domain Tables** | **36** application tables (`25` base + `11` feature tables) + `dbo.Schema_Migrations` ledger |
| **Columns & Integrity** | **334** columns · **77** foreign keys (`NO ACTION`) · **83** indexes (including 4 filtered active-row indexes) |
| **Soft Deletes & Concurrency** | `Deleted_At datetime2(3)`, `Updated_At datetime2(3)`, `Row_Version rowversion` on `Customer`, `Content`, `Comment`, `Message` |
| **Security & PII Hardening** | `Customer.Password_Hash varchar(255)`, **Dynamic Data Masking** on `Email`, `Phone`, `IP_Address`, `DENY UNMASK TO smdb_reader`, `AD.Payment_Token` (zero card columns) |
| **Hybrid Feed & JSON** | `dbo.User_Timeline` pre-computed feed table + `ISJSON()`-checked `Content.Metadata_JSON` & `Notification.Payload_JSON` |
| **Demo Data & Backups** | **560** seeded customers + restorable `advanced-media.bak` & `edu-media.bak` in `database/backups/` |

---

## Programmable Layer

### 5 Read-Optimized Views (`016`)
| View | Purpose |
| :--- | :--- |
| `dbo.vw_Active_Feed` | Non-deleted posts joined with active authors and engagement counters |
| `dbo.vw_User_Profile_Summary` | Active user profiles with location, preferred language, and follower counts |
| `dbo.vw_Trending_Hashtags` | Hashtags joined with category age limits, usage count, and popularity score |
| `dbo.vw_Moderation_Queue` | Open reports (`Status = 0`) joined with SLA deadlines and importance scores |
| `dbo.vw_Unread_Notifications` | Unread notifications joined with triggering actor usernames |

### 6 Transactional Stored Procedures (`007`, `015`, `016`)
| Procedure | Behavior |
| :--- | :--- |
| `dbo.Create_User` | Atomic user registration across `Customer`, `Settings`, `User_Logs`, `Algorithm`, `Analytics` (accepts 255-char password hashes) |
| `dbo.sp_Get_Home_Feed` | Keyset-paginated (`@Before_Content_ID`) active home feed excluding blocked users and soft-deleted rows |
| `dbo.sp_Toggle_Like` | Atomic like/unlike toggle maintaining `Content.Like_Count` with `UPDLOCK, HOLDLOCK` |
| `dbo.sp_Toggle_Follow` | Self-follow guard + atomic `Follower_Count` / `Following_Count` counter maintenance |
| `dbo.sp_Send_Direct_Message` | Safely resolves circular `Conversation` ↔ `Message` FKs, creates or reuses thread, updates read flags |
| `dbo.sp_Soft_Delete_Content` | Ownership-checked soft delete (`Deleted_At`) and atomic `Customer.Content_Count` decrement |

---

## ORM & Application Connection

```bash
# Prisma introspection
npx prisma db pull

# EF Core DbContext scaffold
dotnet ef dbcontext scaffold "Server=localhost,1433;Database=SocialMediaDB;User Id=sa;Password=<from .env>;TrustServerCertificate=True;" Microsoft.EntityFrameworkCore.SqlServer -o Models
```

Never connect production apps as `sa`. Provision a scoped login using [`database/security/roles.sql`](../database/security/roles.sql):

```sql
CREATE LOGIN social_app WITH PASSWORD = '<strong-password>';
USE SocialMediaDB;
CREATE USER social_app FOR LOGIN social_app;
ALTER ROLE smdb_writer ADD MEMBER social_app;
ALTER ROLE smdb_executor ADD MEMBER social_app;
```

---

## Documentation

| Document | Purpose |
| :--- | :--- |
| [docs/README.md](./README.md) | Overview, AI Agent setup prompt, Core ERD, quickstart, and programmable layer |
| [docs/database-reference.md](./database-reference.md) | Auto-generated reference of all 36 tables, 334 columns, 77 FKs, and 83 indexes |
| [docs/architecture.md](./architecture.md) | Domain layers, migrations (`000`–`017`), soft-delete/DDM/timeline design, and [ADRs](./adr/README.md) |
| [docs/operations.md](./operations.md) | Docker/SSMS setup, ORM integration, query cookbook, backup/restore, and runbooks |
| [docs/security.md](./security.md) | Password hashing, Dynamic Data Masking, RBAC roles, and vulnerability reporting |
| [docs/contributing.md](./contributing.md) | Migration policy, CI verification (`SQL CI` + `pytest`), and release changelog |

---

<div align="center">
  <sub>MIT License · SQL Server 2022 · 36 Tables · 18 Verified Migrations · Zero Hardcoded Secrets.<br />If this schema saved you days of data modeling, a ⭐ star helps other engineers discover it.</sub>
</div>
