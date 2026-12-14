# Architecture, Decisions & Operations

`SocialMediaDB` models a full-featured social platform on **Microsoft SQL Server 2022** as a versioned, testable data layer with strict 5-file symmetry across `docs/`, `scripts/`, and `tests/`.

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
├── scripts/             # 5 scripts: setup.ps1, setup.sh, verify.sh, generate_docs.py, check_docs.py
├── tests/               # 5 zero-Docker static pytest verification suites
└── docs/                # 5 uppercase guides (README, ARCHITECTURE, REFERENCE, SECURITY, CONTRIBUTING) + assets/
```

## Domain Groups (36 Tables)

1. **Users & Social Graph (10):** `Customer`, `Settings`, `Follow`, `Request`, `Blocking`, `Blocking_Reason`, `Location`, `Language`, `Cookies`, `User_Logs`.
2. **Content, Engagement & Feed (17):** `Content`, `Comment`, `Liked`, `Hashtag`, `Hashtag_Category`, `Notification`, `Bookmark`, `Bookmark_Collection`, `Story`, `Story_View`, `Poll`, `Poll_Option`, `Poll_Vote`, `Mention`, `Media`, `Media_Variant`, `User_Timeline`.
3. **Messaging (2):** `Conversation`, `Message`.
4. **Moderation (2):** `Report`, `Report_Type`.
5. **Recommendations & Analytics (4):** `Algorithm`, `Analytics`, `Recommendation_Content`, `Recommendation_User`.
6. **Advertising (1):** `AD`.

## Migration Sequence (`000`–`017`)

Every migration is forward-only, idempotent, and recorded in `dbo.Schema_Migrations` with its SHA-256 checksum. Editing an already-applied migration fails the runner intentionally.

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

## Key Architecture Decisions (ADRs)

| # | Decision | Rationale |
| :-: | :--- | :--- |
| **01** | **Checksum-Verified Migration Ledger** | `dbo.Schema_Migrations` stores each file's SHA-256 hash so modified history stops execution instead of causing silent drift. |
| **02** | **Separate Forward Feature Migrations** | Base extracted schema (`database/schema/`) stays faithful to provenance backups while `001`–`017` evolve the model cleanly. |
| **03** | **Payment Tokens Instead of Card Columns** | Dropped `AD.Card_*` in `012` in favor of opaque `AD.Payment_Token` to keep PCI cardholder data out of the database. |
| **04** | **Soft Deletes, DDM, Atomic SPs & Hybrid Timeline** | `014`–`017` add `Deleted_At` + `Row_Version` + filtered indexes, mask PII for `smdb_reader`, enforce transactional counter/FK updates in SPs, and add `User_Timeline` for fan-out feeds. |

## Stored Procedure Cookbook

```sql
-- Active home feed with keyset pagination
EXEC dbo.sp_Get_Home_Feed @Viewer_User_ID = 1, @Page_Size = 20, @Before_Content_ID = NULL;

-- Atomic like toggle (updates dbo.Liked + dbo.Content.Like_Count)
DECLARE @liked bit;
EXEC dbo.sp_Toggle_Like @User_ID = 1, @Content_ID = 42, @Is_Liked = @liked OUTPUT;

-- Atomic follow toggle (updates dbo.Follow + Follower_Count / Following_Count)
DECLARE @following bit;
EXEC dbo.sp_Toggle_Follow @Follower_User_ID = 1, @Following_User_ID = 2, @Is_Following = @following OUTPUT;

-- Atomic direct message (handles circular Conversation <-> Message FK)
DECLARE @conv_id int, @msg_id int;
EXEC dbo.sp_Send_Direct_Message
    @Sender_User_ID = 1,
    @Recipient_User_ID = 2,
    @Type = 'txt',
    @Content_URL = 'https://cdn.example.com/dm/hello',
    @Conversation_ID = @conv_id OUTPUT,
    @Message_ID = @msg_id OUTPUT;

-- Active moderation queue ordered by priority
SELECT TOP (25) * FROM dbo.vw_Moderation_Queue ORDER BY Importance_Score DESC, Creation_Date ASC;
```

## Operations Runbook

- **Connection string:** `Server=localhost,1433;Database=SocialMediaDB;User Id=social_app;Password=<strong-password>;TrustServerCertificate=True;Encrypt=True`
- **Reset local database from scratch:** `docker compose down -v` then `./scripts/setup.ps1` (Windows) or `./scripts/setup.sh` (macOS/Linux).
- **Verify running container:** `./scripts/setup.ps1 -VerifyOnly` (Windows) or `./scripts/verify.sh` (macOS/Linux).
- **Regenerate `docs/REFERENCE.md` after schema changes:** `python scripts/generate_docs.py` followed by `python scripts/check_docs.py` and `python -m pytest -v`.
- **Inspect migration ledger:** `SELECT Migration, Checksum, Applied_At, Applied_By FROM dbo.Schema_Migrations ORDER BY Migration;`
- **Backups:** Restorable `database/backups/advanced-media.bak` and `edu-media.bak` reproduce the 25-table base; run `000`–`017` afterward to reach v2.0.0.
