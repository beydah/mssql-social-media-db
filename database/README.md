# Database Sources

Everything SQL Server needs to build `SocialMediaDB`, in the order the setup scripts apply it.

```text
database/
  schema/
    00_create_database.sql      creates SocialMediaDB (Turkish_CI_AS, RCSI)
    01_schema.sql               25 base tables, keys, checks, defaults
    02_programmability.sql      initial Create_User procedure
    README.md                   details and manual order
  seed/
    01_customers.sql            560 demo customers
    02_reference.sql            languages, locations and reference rows
  migrations/
    000_migration_ledger.sql    dbo.Schema_Migrations
    001-017_*.sql               feature tables, indexes, DDM, views, SPs, hybrid timeline
    README.md                   runner and authoring notes
  security/
    roles.sql                   smdb_reader (DENY UNMASK), smdb_writer, smdb_executor
  tests/
    smoke_test.sql              live transactional schema, seed, DDM and SP assertions
  backups/
    advanced-media.bak          restorable, source of the extracted schema
    edu-media.bak               restorable, source of the 560 demo customers
```

## Build Order

1. `schema/00_create_database.sql` against `master`.
2. `schema/01_schema.sql` against `SocialMediaDB`.
3. `schema/02_programmability.sql` against `SocialMediaDB`.
4. `seed/01_customers.sql` when `dbo.Customer` is empty.
5. `seed/02_reference.sql` (guarded and repeatable).
6. `migrations/000` through `migrations/017` in name order.
7. `security/roles.sql`.
8. `tests/smoke_test.sql` to verify.

Run automatically via `./scripts/setup.ps1` (Windows) or `./scripts/setup.sh` (macOS/Linux). Verify anytime via `./scripts/setup.ps1 -VerifyOnly` or `./scripts/verify.sh`.

## Backups

| File | Restore | Use |
| :--- | :--- | :--- |
| `advanced-media.bak` | Yes | Original base schema and `Create_User` |
| `edu-media.bak` | Yes | Original base schema plus 560 demo customers |

Restoring a backup yields the 25-table base schema; apply `database/migrations/000`–`017` to reach the full 36-table v2.0.0 schema.

## Rules

- Never edit `database/backups/`; keep provenance backups byte-for-byte.
- Never edit an applied migration; add the next numbered file (`018_*.sql`).
- Keep every migration idempotent and forward-only.
- Run `./scripts/setup.ps1 -VerifyOnly` (or `./scripts/verify.sh`) and `python -m pytest -v` after changes.
