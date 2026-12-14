# Documentation

Start here, then follow the path that matches what you need.

| If you want to... | Read |
| :--- | :--- |
| Get the database running in five minutes | [installation.md](installation.md) |
| Understand the design and entity groups | [architecture.md](architecture.md) |
| Connect an app, ORM or query | [usage.md](usage.md) |
| See what the schema supports | [features.md](features.md) |
| Look up a table, column or FK | [database-reference.md](database-reference.md) |
| Run, back up or troubleshoot the stack | [operations.md](operations.md) |
| Add or repair a schema change | [migrations.md](migrations.md) |
| Understand why a decision was made | [adr/](adr/README.md) |
| View the ERD | [diagrams/erd.md](diagrams/erd.md) |

## Reading paths

**New to the repository**

1. [../README.md](../README.md) - what it is and how to start it
2. [architecture.md](architecture.md) - the shape of the data layer
3. [database-reference.md](database-reference.md) - the tables you will query

**Building an application**

1. [usage.md](usage.md) - connections, roles, ORMs and queries
2. [features.md](features.md) - what exists and what is intentionally missing
3. [diagrams/erd.md](diagrams/erd.md) - relationships at a glance

**Changing the schema**

1. [migrations.md](migrations.md) - rules and authoring steps
2. [database/migrations/README.md](../database/migrations/README.md) - runner details
3. [operations.md](operations.md) - backup and verification

## Generated and handwritten docs

| Document | Source |
| :--- | :--- |
| `database-reference.md` | Generated from SQL Server metadata after migrations `000`-`013` |
| `diagrams/erd.md`, `diagrams/erd-overview.md` | Generated from the same metadata |
| `architecture.md`, `installation.md`, `usage.md`, `features.md`, `operations.md`, `migrations.md` | Handwritten |
| `adr/*.md` | Handwritten decision records |

When a migration changes columns or relationships, regenerate the reference and ERD from
the live database:

```bash
python scripts/generate_docs.py
python scripts/check_docs.py
```

Then run `./scripts/verify.ps1` (or `.sh`). The smoke test fails if the schema and the
expected state drift apart.

## Conventions

- Commands are shown for PowerShell and Bash when they differ.
- `SocialMediaDB` is the canonical database name.
- `./scripts/...` means the repository root.
- Table and column names appear in `code` style exactly as SQL Server stores them.
