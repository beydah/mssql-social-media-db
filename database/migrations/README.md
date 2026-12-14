# Migrations

Forward-only schema changes applied **after** the base database has been created from
`database/schema/` and `database/seed/`.

| File | Adds or fixes | Purpose |
| :--- | :--- | :--- |
| `000_migration_ledger.sql` | `dbo.Schema_Migrations` | Migration history with SHA-256 checksums |
| `001_bookmarks.sql` | `Bookmark_Collection`, `Bookmark` | Saved posts and collections |
| `002_stories.sql` | `Story`, `Story_View` | 24-hour stories and seen state |
| `003_polls.sql` | `Poll`, `Poll_Option`, `Poll_Vote` | Polls attached to posts |
| `004_mentions.sql` | `Mention` | `@mentions` in posts, comments and messages |
| `005_media_variants.sql` | `Media`, `Media_Variant` | Media assets and renditions |
| `006_indexes.sql` | Nonclustered indexes | Feed, messaging, moderation and FK lookups |
| `007_fix_create_user.sql` | `dbo.Create_User` | Writes `Login_Location_ID`, adds a transaction and real error reporting |
| `008_fix_report_type_default.sql` | `DF_Report_Type_Deadline_Duration` | Replaces the invalid `96:00:00` default with a valid four-hour SLA |
| `009_rename_identifiers.sql` | Four column renames and the algorithm check value | Removes typos without breaking dependants |
| `010_phone_as_text.sql` | `Customer.Phone varchar(20)` | International numbers and a format check |
| `011_location_natural_key.sql` | Two filtered unique indexes | Allows many countries per continent and cities per country |
| `012_payment_token.sql` | `AD.Payment_Token` | Removes `Card_*` columns and keeps card data out of the database |
| `013_widen_narrow_columns.sql` | `int` columns | Widens notification IDs, ad counters and analytics counters |

After migrations `001`-`006` the database has **35 application tables** instead of 25.
`007`-`013` repair defects and widen columns without adding domain tables.

## Apply

The setup scripts apply every file in name order and record checksums:

```powershell
./scripts/setup.ps1
./scripts/verify.ps1
```

```bash
./scripts/setup.sh
./scripts/verify.sh
```

Manually with sqlcmd:

```bash
for f in database/migrations/*.sql; do
  docker exec -i social-media-db /opt/mssql-tools18/bin/sqlcmd \
    -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -b -x -d SocialMediaDB \
    -i "/var/opt/mssql/restore/migrations/$(basename "$f")"
done
```

Manual execution does not write checksums. The next setup run will apply the files again
(they are idempotent) and record them.

## Rules

- Every migration is idempotent: `IF OBJECT_ID(...) IS NULL`, `IF NOT EXISTS` or type
  guards.
- Never edit a migration that has already been applied; add a new numbered file. The
  runner stops on a checksum mismatch.
- Migrations are forward-only. To undo one, write a new migration that reverses it.
- Test on a copy of the database first. `003_polls.sql` creates a filtered unique index
  (one poll per post); `006_indexes.sql` can take a while on large tables.
- Destructive changes need a data check and `THROW`, as in `012_payment_token.sql`.

## Debug

```sql
SELECT Migration, Checksum, Applied_At, Applied_By
FROM dbo.Schema_Migrations
ORDER BY Migration;
```

Full policy and authoring guide: [../../docs/migrations.md](../../docs/migrations.md).
