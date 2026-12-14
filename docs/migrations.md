# Migration Guide

The schema evolves through small, ordered, forward-only SQL files. The setup scripts
apply them in name order and record each one in `dbo.Schema_Migrations` with a SHA-256
checksum.

---

## Rules

1. **Never edit an applied migration.** The runner stops when the checksum changes. Put
   the correction in a new numbered file.
2. **One concern per file.** A table, an index pass or a single repair, not a mix of
   unrelated changes.
3. **Idempotent by design.** Every statement must be safe to run again after a partial
   failure: guard `CREATE` with `IF OBJECT_ID(...) IS NULL`, guard `ALTER` with type or
   constraint checks, and use `CREATE OR ALTER` for procedures.
4. **Forward-only.** There are no down migrations. To undo a change, write a new migration
   that reverses it.
5. **Data safety first.** Before dropping or narrowing a column, check for data and stop
   with `THROW` when the change would destroy it. Migration `012_payment_token.sql` is the
   reference example.
6. **No manual ledger edits.** The runner owns `dbo.Schema_Migrations`.

---

## Naming

```text
NNN_short_description.sql
```

- `NNN` is a zero-padded sequence: `001`, `002`, ... `014`.
- Use lowercase words separated by underscores.
- Start with a verb when the intent is a repair: `009_rename_identifiers.sql`,
  `012_payment_token.sql`.
- `000_migration_ledger.sql` is infrastructure and runs before the numbered migrations.

---

## How the runner works

```mermaid
flowchart TD
  A[Read .env and start SQL Server] --> B{Schema exists?}
  B -- no --> C[Create database, schema, seed]
  B -- yes --> D[Skip base schema]
  C --> E[Create ledger if missing]
  D --> E
  E --> F[Read applied names and checksums]
  F --> G{Next migration file}
  G --> H{Name applied?}
  H -- yes --> I{Checksum matches?}
  I -- yes --> G
  I -- no --> X[Stop: file changed]
  H -- no --> J[Run migration]
  J --> K[Record name and SHA-256]
  K --> G
  G -- done --> L[Apply roles]
  L --> M[Run smoke test]
```

The PowerShell and Bash runners implement the same algorithm:

- `scripts/setup.ps1` / `scripts/setup.sh` build and upgrade.
- `scripts/verify.ps1` / `scripts/verify.sh` run the smoke test and print a summary.

---

## Adding a migration

1. Create `database/migrations/014_your_change.sql`.
2. Start with a comment block: what changes, why, and any safety check.
3. Write idempotent SQL. Use `GO` between batches that need separate compilation.
4. Update `database/tests/smoke_test.sql` if the change has a state that must be asserted.
5. Run a clean build:

   ```bash
   docker compose down -v
   ./scripts/setup.sh
   ```

6. Run an upgrade build (the second run must skip the base and replay nothing):

   ```bash
   ./scripts/setup.sh
   ```

7. Update the docs that describe the schema:
   - `docs/database-reference.md`
   - `docs/diagrams/erd.md` and `erd-overview.md`
   - `docs/features.md` if the feature map or size changes
   - `README.md` migration table
8. Add a `CHANGELOG.md` entry.

---

## Idempotency patterns

**Table**

```sql
IF OBJECT_ID(N'dbo.Example', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Example (...);
END
GO
```

**Column**

```sql
IF COL_LENGTH(N'dbo.Example', N'New_Column') IS NULL
    ALTER TABLE dbo.Example ADD New_Column int NULL;
GO
```

**Procedure**

```sql
CREATE OR ALTER PROCEDURE dbo.Example
AS
BEGIN
    SET NOCOUNT ON;
END
GO
```

**Index**

```sql
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.Example')
      AND name = N'IX_Example_User_ID'
)
    CREATE INDEX IX_Example_User_ID ON dbo.Example (User_ID);
GO
```

**Destructive change with a guard**

```sql
IF COL_LENGTH(N'dbo.Example', N'Legacy') IS NOT NULL
BEGIN
    IF EXISTS (SELECT 1 FROM dbo.Example WHERE Legacy IS NOT NULL)
        THROW 50010, 'Legacy contains data. Migrate it before dropping the column.', 1;

    ALTER TABLE dbo.Example DROP COLUMN Legacy;
END
GO
```

---

## Current sequence

| File | Purpose |
| :--- | :--- |
| `000_migration_ledger.sql` | Creates `dbo.Schema_Migrations` |
| `001_bookmarks.sql` | Bookmark collections and saved posts |
| `002_stories.sql` | Stories and per-viewer seen state |
| `003_polls.sql` | Polls, options and votes |
| `004_mentions.sql` | Mentions in posts, comments and messages |
| `005_media_variants.sql` | Media assets and renditions |
| `006_indexes.sql` | FK and hot-path indexes |
| `007_fix_create_user.sql` | Registration procedure repair |
| `008_fix_report_type_default.sql` | Report deadline default repair |
| `009_rename_identifiers.sql` | Identifier typo repairs |
| `010_phone_as_text.sql` | Phone type and format check |
| `011_location_natural_key.sql` | Location natural keys |
| `012_payment_token.sql` | Card columns out, payment token in |
| `013_widen_narrow_columns.sql` | Counter and notification ID widths |

---

## Rollback policy

There is no automatic rollback. If a migration causes a problem:

1. Stop the application writes.
2. Take a backup.
3. Write a new forward migration that restores the previous behavior or data shape.
4. Test it on a copy of the database.
5. Apply it with the setup script and run the smoke test.

Restoring a pre-migration backup is the last resort, not the default. It loses any data
written after the backup.

---

## Checksum troubleshooting

```sql
SELECT Migration, Checksum, Applied_At, Applied_By
FROM dbo.Schema_Migrations
ORDER BY Migration;
```

If the runner reports a checksum mismatch:

- Restore the applied file exactly as it was (from Git history), or
- accept the new file as a **new** migration with the next number and revert the edit.

Do not update the checksum row by hand. That hides the drift the ledger exists to catch.
