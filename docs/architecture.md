# Architecture & Data Model

`SocialMediaDB` models a full-featured social platform on **Microsoft SQL Server 2022** as a versioned, testable data layer.

## Repository Layout

```text
mssql-social-media-db/
├── database/
│   ├── schema/          # 25-table base DDL + initial Create_User procedure
│   ├── seed/            # 560 demo customers + lookup reference rows
│   ├── migrations/      # 000 ledger + 001-017 idempotent forward migrations
│   ├── security/        # smdb_reader (DENY UNMASK), smdb_writer, smdb_executor
│   ├── tests/           # Live transactional SQL Server smoke_test.sql
│   └── backups/         # Restorable advanced-media.bak and edu-media.bak
├── scripts/             # Docker setup/verify (.ps1/.sh), live ERD/doc generator, link checker
├── tests/               # 5 zero-Docker static pytest verification suites
└── docs/                # Core guides, generated database-reference.md, Mermaid ERDs, ADRs, assets
```

## Domain Groups (36 Tables)

1. **Users & Social Graph (10):** `Customer`, `Settings`, `Follow`, `Request`, `Blocking`, `Blocking_Reason`, `Location`, `Language`, `Cookies`, `User_Logs`.
2. **Content, Engagement & Feed (17):** `Content`, `Comment`, `Liked`, `Hashtag`, `Hashtag_Category`, `Notification`, `Bookmark`, `Bookmark_Collection`, `Story`, `Story_View`, `Poll`, `Poll_Option`, `Poll_Vote`, `Mention`, `Media`, `Media_Variant`, `User_Timeline`.
3. **Messaging (2):** `Conversation`, `Message`.
4. **Moderation (2):** `Report`, `Report_Type`.
5. **Recommendations & Analytics (4):** `Algorithm`, `Analytics`, `Recommendation_Content`, `Recommendation_User`.
6. **Advertising (1):** `AD`.

## Migration Sequence (`000`–`017`)

Every migration is forward-only, idempotent, and recorded in `dbo.Schema_Migrations` with its SHA-256 hash. Editing an already-applied migration fails the runner intentionally.

| Migration | Scope |
| :--- | :--- |
| `000_migration_ledger.sql` | `dbo.Schema_Migrations` checksum ledger |
| `001`–`005` | Feature tables: Bookmarks, 24h Stories, Polls, `@Mentions`, Media Variants |
| `006_indexes.sql` | Nonclustered covering and FK indexes across feed, messaging, and moderation paths |
| `007`–`013` | Structural repairs: `Create_User` tx fix, `Report_Type` SLA default, typo renames, `Phone varchar(20)`, natural `Location` keys, `AD.Payment_Token` (PCI cleanup), widened `int` counters |
| `014_soft_deletes_and_audit_columns.sql` | `Deleted_At`, `Updated_At`, `Row_Version` + 4 filtered `WHERE Deleted_At IS NULL` indexes |
| `015_password_hash_and_ddm.sql` | `Customer.Password_Hash varchar(255)` + Dynamic Data Masking (`Email`, `Phone`, `IP_Address`) |
| `016_views_and_atomic_procedures.sql` | 5 read views + 5 transactional stored procedures (`sp_Get_Home_Feed`, `sp_Toggle_Like`, `sp_Toggle_Follow`, `sp_Send_Direct_Message`, `sp_Soft_Delete_Content`) |
| `017_feed_timeline_and_json_metadata.sql` | `dbo.User_Timeline` hybrid fan-out table + `ISJSON()`-checked `Metadata_JSON` & `Payload_JSON` |

## Architecture Decision Records

See [docs/adr/README.md](./adr/README.md) for formal ADRs covering the checksum migration ledger, feature migration isolation, payment tokenization, and soft-delete / DDM / hybrid timeline design.
