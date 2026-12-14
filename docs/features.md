# Database Features and Architecture

This page describes what the schema **actually contains** after migrations `000`-`013`.
Items marked with a warning should move to the application layer or another service in a
modern architecture; items marked as defects are unsafe defaults to fix before production.

---

## Feature Map

### Users and profiles

| Table | Purpose | Notes |
| :--- | :--- | :--- |
| `Customer` | Accounts, profiles, counters | Unique username, email and phone; phone stored as `varchar(20)` |
| `Settings` | One row per user | Language, location, notification channels |
| `Location` | Continent / country / city lookup | Natural keys from migration 011 |
| `Language` | Language lookup | Used by `Settings` and `AD` targeting |
| `User_Logs` | Login and security audit | Event type, IP, device, login method |
| `Cookies` | Cookie/session metadata | Legacy; use Redis for sessions |

### Social graph

| Table | Purpose | Notes |
| :--- | :--- | :--- |
| `Follow` | Directed follow edges | `Follower_User_ID` to `Following_User_ID` |
| `Request` | Follow requests | For private accounts |
| `Blocking` | User-to-user blocks | With a reason lookup |

### Content and engagement

| Table | Purpose | Notes |
| :--- | :--- | :--- |
| `Content` | Posts and media metadata | Types: `txt`, `img`, `vid`, `voc` |
| `Comment` | Comments and replies | `Reply_Comment_ID` gives arbitrary depth |
| `Liked` | Likes on content, comments or users | One row per reaction |
| `Hashtag` | Hashtags and popularity | Category and usage counters |
| `Hashtag_Category` | Hashtag categories | Optional age limit |
| `Notification` | In-app notifications | Related content, user or message |
| `Bookmark` + `Bookmark_Collection` | Saved posts | Added by migration 001 |
| `Story` + `Story_View` | 24-hour stories and seen state | Added by migration 002 |
| `Poll`, `Poll_Option`, `Poll_Vote` | Polls attached to posts | Added by migration 003 |
| `Mention` | `@mentions` in posts, comments or messages | Added by migration 004 |
| `Media` + `Media_Variant` | Media assets and renditions | Added by migration 005 |

### Messaging

| Table | Purpose | Notes |
| :--- | :--- | :--- |
| `Conversation` | One-to-one thread, last message cache | North/south user IDs, read flags |
| `Message` | Message body and state | Text, image, video or voice |
| `Mention` | Mentions inside messages | Added by migration 004 |

### Moderation

| Table | Purpose | Notes |
| :--- | :--- | :--- |
| `Report` | Reports on users, content, comments, messages or hashtags | Resolution flags |
| `Report_Type` | Reason lookup with importance and SLA | Default fixed by migration 008 |

### Recommendations, analytics and advertising

| Table | Purpose | Notes |
| :--- | :--- | :--- |
| `Algorithm` | Per-user ranking settings | Type, sensitivity, satisfaction |
| `Analytics` | Daily per-user activity summary | Move to a warehouse at scale |
| `Recommendation_Content` | Recommended posts per user | Connects users, content and algorithms |
| `Recommendation_User` | Recommended users per user | Connects users and algorithms |
| `AD` | Ad campaigns, targeting, spend | Card data removed by migration 012 |

---

## Schema Size

| Metric | Base schema | After migrations |
| :--- | ---: | ---: |
| Application tables | 25 | 35 |
| Columns | 248 | 313 |
| Foreign keys | 54 | 74 |
| Unique indexes | 13 | 20 |
| Check constraints | 7 | 14 |
| Nonclustered indexes (excluding key constraints) | 0 | 76 |

`sysdiagrams` is an SSMS helper table and `Schema_Migrations` is infrastructure; neither
is counted. Run `./scripts/verify.ps1` or `.sh` for the live numbers.

---

## Programmable Objects

The SQL source installs **one** procedure:

| Object | Type | Purpose |
| :--- | :--- | :--- |
| `dbo.Create_User` | Procedure | Registers a customer, settings, first log, algorithm and analytics row |

The original backups also contain the seven SSMS diagram-helper procedures and
`fn_diagramobjects`. They are tooling, not application schema, and are not part of the
SQL source. There are **no views and no triggers**. Counters such as `Follower_Count` and
`Like_Count` must be maintained by the application.

### `Create_User`

The original procedure inserted the customer, settings, algorithm and analytics rows,
then failed on `User_Logs` because `Login_Location_ID` is `NOT NULL` and was never
written. It still returned `@Procedure_Result = 1`. Migrations `007`, `009` and `010`
replace it with a transactional version that writes the location, uses the renamed
columns, accepts an international phone number and rethrows errors.

Call it from the application after hashing the password:

```sql
DECLARE @ok BIT, @uid INT;

EXEC dbo.Create_User
  @Procedure_Result = @ok OUTPUT,
  @Customer_Settings_Logs_Location_ID = 1,
  @Settings_Logs_Algorithm_Analytics_User_ID = @uid OUTPUT,
  @Customer_Username = 'ada',
  @Customer_Password = '<argon2id-hash>',
  @Customer_Email = 'ada@example.com',
  @Customer_Phone = '+905551112233',
  @Customer_Name = 'Ada',
  @Customer_Surname = 'Lovelace',
  @Customer_Birthday = '1990-01-01',
  @Customer_Gender = 0,
  @Customer_Biography = 'Analytical engines',
  @Settings_Language_ID = 1,
  @Logs_Event_Type = 'Registration',
  @Logs_IP_Address = '127.0.0.1',
  @Logs_Operating_System = 'Windows',
  @Logs_Login_Method = 'Email Password',
  @Algorithm_Type = 'Sorting',
  @Algorithm_Name = 'Default',
  @Algorithm_Description = 'Default ranking';
```

The procedure checks username, email and phone for duplicates, inserts all five rows in
one transaction and returns `@Procedure_Result = 1` only after the commit. Passwords are
never hashed by the database; hash them before the call.

---

## Migrations

| Migration | What it adds or fixes |
| :--- | :--- |
| `000_migration_ledger.sql` | `Schema_Migrations` history table with checksums |
| `001_bookmarks.sql` | Collections and saved posts, one bookmark per user/post |
| `002_stories.sql` | Stories with expiry check, per-viewer seen state |
| `003_polls.sql` | One poll per post, ordered options, one vote per option/user |
| `004_mentions.sql` | Exactly one source per mention, indexed by mentioned user |
| `005_media_variants.sql` | Media assets linked to posts or messages, renditions per format |
| `006_indexes.sql` | Every FK indexed, plus feed, messaging and moderation composites |
| `007_fix_create_user.sql` | Repairs the registration procedure |
| `008_fix_report_type_default.sql` | Replaces the invalid `96:00:00` time default |
| `009_rename_identifiers.sql` | Fixes `Clikcs`, `Dailty_Content_Num`, `Operaeting_System`, `Recevier_User_ID` and the `Rec...nnebdation` check value |
| `010_phone_as_text.sql` | Widens `Customer.Phone`, adds a format check, updates `Create_User` |
| `011_location_natural_key.sql` | Replaces single-column country/continent keys with filtered natural keys |
| `012_payment_token.sql` | Drops the four `AD.Card_*` columns, adds `AD.Payment_Token` |
| `013_widen_narrow_columns.sql` | Widens `Notification.ID`, ad clicks/conversions and analytics counters to `int` |

All migrations are idempotent and forward-only. They are **not** included in the `.bak`
files; run them after restoring a backup. See [migrations.md](migrations.md).

---

## Integrity Rules

- **74 foreign keys** after migrations. All use `NO ACTION`; the application controls
  delete order.
- **20 unique indexes**: username, email and phone; hashtag and category names; language
  name; report type; one settings row per user; blocking reason fields; poll vote and
  bookmark uniqueness; three filtered unique indexes (two on `Location`, one on `Poll`).
- **14 check constraints** restrict content/message types, cookie types, login methods,
  algorithm types, phone format and poll/story state.
- Defaults cover counters, timestamps, status flags and notification channels.
- The Docker database is created with `Turkish_CI_AS` to match the backups.
- Read Committed Snapshot Isolation is enabled for the development database.

---

## Modernization Notes

| Area | Current implementation | Recommended approach |
| :--- | :--- | :--- |
| Sessions | `Cookies` table | Redis / Memcached |
| Feed | `Content` + `Follow` queries | Fan-out on write, cache or a feed store |
| Media | URLs in `Content` | Object storage (S3, Azure Blob, MinIO) |
| Analytics | `Analytics` table | Warehouse (ClickHouse, Snowflake) |
| Chat | `Message` table | Dedicated store for very high volume |
| Ranking | `Algorithm` table | Application/ML service |
| Notifications | `Notification` table | Queue + push service (FCM/APNs) |
| Payments | `AD.Payment_Token` | Keep the token only; the provider holds card data |

---

## Known Limitations

1. **`basic-media.bak` is incomplete** and cannot be restored (error 3132). Use the SQL
   sources.
2. **Plaintext password column.** `Customer.Password` is `varchar(100)`. Hash in the
   application with Argon2id or bcrypt.
3. **Denormalized counters.** `Customer.Follower_Count`, `Content.Like_Count` and similar
   columns are not maintained by triggers; the application owns them.
4. **All foreign keys are `NO ACTION`.** Deletes must respect dependency order or use
   explicit cleanup routines.
5. **No soft delete, rowversion or audit columns** beyond `User_Logs`.
6. **No API, authentication, integration tests or scheduled jobs** ship with the
   repository; it is a data layer only.
7. **Collation is `Turkish_CI_AS`.** String comparisons follow Turkish casing rules.

The card data, phone type, location keys, identifier typos and narrow integer columns
from the original backup are fixed by migrations `009`-`013`.

---

## Suggested Next Steps

- [ ] Add integration tests that create a user, post, comment, like, bookmark and poll.
- [ ] Add counter-maintenance jobs or triggers.
- [ ] Build the reference API.
- [ ] Add row-level audit columns and soft delete where the product needs them.
- [ ] Add a data-retention policy for `User_Logs`, `Analytics` and `Notification`.
