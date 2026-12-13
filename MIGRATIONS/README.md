# Migrations

Forward-only schema changes that are applied **after** the base database has been
created from `DATABASES/sql/`.

| File | Adds | Purpose |
| :--- | :--- | :--- |
| `001_bookmarks.sql` | `Bookmark_Collection`, `Bookmark` | Saved posts and collections |
| `002_stories.sql` | `Story`, `Story_View` | 24-hour stories and seen state |
| `003_polls.sql` | `Poll`, `Poll_Option`, `Poll_Vote` | Polls attached to posts |
| `004_mentions.sql` | `Mention` | `@mentions` in posts, comments and messages |
| `005_media_variants.sql` | `Media`, `Media_Variant` | Media assets and renditions |
| `006_indexes.sql` | Nonclustered indexes | Feed, messaging, moderation and FK lookups |
| `007_fix_create_user.sql` | `dbo.Create_User` | Writes `Login_Location_ID`, adds a transaction and real error reporting |
| `008_fix_report_type_default.sql` | `DF_Report_Type_Deadline_Duration` | Replaces the invalid `96:00:00` default with a valid four-hour SLA |

After migrations 001-006 the database has **35 application tables** instead of 25.
Migrations 007 and 008 repair two defects in the original schema without adding tables.

## Apply

The restore scripts apply every file in name order:

```powershell
./scripts/restore.ps1
```

```bash
./scripts/restore.sh
```

Manually with sqlcmd:

```bash
for f in MIGRATIONS/*.sql; do
  docker exec -i social-media-db /opt/mssql-tools18/bin/sqlcmd \
    -S localhost -U sa -P "$MSSQL_SA_PASSWORD" -C -b -x -d SocialMediaDB -i "/var/opt/mssql/restore/migrations/MIGRATIONS/$(basename "$f")"
done
```

## Rules

- Every migration is idempotent: `IF OBJECT_ID(...) IS NULL` or `IF NOT EXISTS` guards.
- Never edit a migration that has already been applied; add a new numbered file.
- Migrations are forward-only. To roll one back, drop its objects in reverse order
  after exporting any data you need.
- Test on a copy of the database first. `003_polls.sql` creates a filtered unique
  index (one poll per post); `006_indexes.sql` can take a while on large tables.
- The base schema is not modified in place; columns such as `Customer.Phone` keep
  their original types. See `DOCUMENTS/DATABASE.md` for known issues and suggested
  follow-up migrations.
