# Database Sources

Everything SQL Server needs to build `SocialMediaDB`, in the order the setup scripts
apply it.

```text
database/
  schema/
    00_create_database.sql      creates SocialMediaDB (Turkish_CI_AS, RCSI)
    01_schema.sql               25 base tables, keys, checks, defaults
    02_programmability.sql      Create_User and the SSMS diagram helpers
    README.md                   details and manual order
  seed/
    01_customers.sql            560 demo customers
    02_reference.sql            languages, locations and reference rows
  migrations/
    000_migration_ledger.sql    dbo.Schema_Migrations
    001-013_*.sql               feature tables, indexes and repairs
    README.md                   runner and authoring notes
  security/
    roles.sql                   smdb_reader, smdb_writer, smdb_executor
  tests/
    smoke_test.sql              schema, seed and repair assertions
  backups/
    advanced-media.bak          restorable, source of the extracted schema
    edu-media.bak               restorable, source of the demo customers
    basic-media.bak             incomplete, cannot be restored (error 3132)
```

## Build order

1. `schema/00_create_database.sql` against `master`.
2. `schema/01_schema.sql` against `SocialMediaDB`.
3. `schema/02_programmability.sql` against `SocialMediaDB`.
4. `seed/01_customers.sql` when `dbo.Customer` is empty.
5. `seed/02_reference.sql` (guarded and repeatable).
6. `migrations/000` through `migrations/013` in name order.
7. `security/roles.sql`.
8. `tests/smoke_test.sql` to verify.

The scripts do this automatically:

```powershell
./scripts/setup.ps1
./scripts/verify.ps1
```

```bash
./scripts/setup.sh
./scripts/verify.sh
```

## Backups

The `.bak` files are the original product backups. They are kept for provenance; the SQL
files are the maintained source.

| File | Restore | Use |
| :--- | :--- | :--- |
| `advanced-media.bak` | Yes | Exact original schema and `Create_User` |
| `edu-media.bak` | Yes | Original schema plus 560 customers |
| `basic-media.bak` | No | Incomplete media set; error 3132 on restore |

Restoring a backup gives you the base schema, not the feature migrations. Run
`database/migrations/*.sql` after the restore to reach the current state.

## Rules

- Never edit `database/backups/`; keep the originals byte-for-byte.
- Never edit an applied migration; add the next number.
- Keep every migration idempotent and forward-only.
- Run `scripts/verify` after any change.
- Do not commit `.env` or generated backups.
