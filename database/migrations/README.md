# Migrations

Forward-only, idempotent schema changes applied **after** the base database is created from `database/schema/` and `database/seed/`.

| File | Adds or Fixes | Purpose |
| :--- | :--- | :--- |
| `000_migration_ledger.sql` | `dbo.Schema_Migrations` | Migration history with SHA-256 checksums |
| `001_bookmarks.sql` | `Bookmark_Collection`, `Bookmark` | Saved posts and collections |
| `002_stories.sql` | `Story`, `Story_View` | 24-hour stories and seen state |
| `003_polls.sql` | `Poll`, `Poll_Option`, `Poll_Vote` | Polls attached to posts |
| `004_mentions.sql` | `Mention` | `@mentions` in posts, comments and messages |
| `005_media_variants.sql` | `Media`, `Media_Variant` | Media assets and renditions |
| `006_indexes.sql` | Nonclustered indexes | Feed, messaging, moderation and FK lookups |
| `007_fix_create_user.sql` | `dbo.Create_User` | Writes `Login_Location_ID`, adds transaction and real error reporting |
| `008_fix_report_type_default.sql` | `DF_Report_Type_Deadline_Duration` | Replaces invalid `96:00:00` default with `04:00:00` |
| `009_rename_identifiers.sql` | Column & check fixes | Fixes `Clikcs`, `Dailty_Content_Num`, `Operaeting_System`, `Recevier_User_ID`, `Recommendation` |
| `010_phone_as_text.sql` | `Customer.Phone varchar(20)` | International E.164 phone numbers and format check |
| `011_location_natural_key.sql` | Filtered unique indexes | Replaces over-strict country/continent keys |
| `012_payment_token.sql` | `AD.Payment_Token` | Removes `AD.Card_*` columns to keep card data out of the DB |
| `013_widen_narrow_columns.sql` | `int` columns | Widens notification IDs, ad counters and analytics counters |
| `014_soft_deletes_and_audit_columns.sql` | `Deleted_At`, `Updated_At`, `Row_Version` | Soft deletes, optimistic concurrency, and 4 filtered active-row indexes |
| `015_password_hash_and_ddm.sql` | `Password_Hash` + DDM | Widens password hash (`varchar(255)`) and masks `Email`, `Phone`, `IP_Address` |
| `016_views_and_atomic_procedures.sql` | 5 views + 5 stored procedures | Keyset home feed, atomic like/follow counters, DM thread creation, soft delete |
| `017_feed_timeline_and_json_metadata.sql` | `dbo.User_Timeline` + JSON | Hybrid fan-out timeline table (36th table) and `ISJSON()` metadata columns |

After `000`–`017`, `SocialMediaDB` contains **36 domain tables**, **334 columns**, **77 foreign keys**, **83 indexes**, **5 views**, and **6 stored procedures**.

## Apply & Verify

```powershell
./scripts/setup.ps1
./scripts/setup.ps1 -VerifyOnly
```

```bash
./scripts/setup.sh
./scripts/verify.sh
```

See [docs/ARCHITECTURE.md](../../docs/ARCHITECTURE.md) and [docs/CONTRIBUTING.md](../../docs/CONTRIBUTING.md) for policy and authoring rules.
