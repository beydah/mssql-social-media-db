# 📊 Database Features & Architecture

This page describes what the schema **actually contains**, including the migrations.
Items marked ⚠️ should move to the application layer or another service in a modern
architecture; items marked ❌ are defects or unsafe defaults to fix before production.

---

## 🏗️ Feature Map

### Users and profiles

| Table | Purpose | Notes |
| :--- | :--- | :--- |
| `Customer` | Accounts, profiles, counters | Unique username, email and phone |
| `Settings` | One row per user | Language, location, notification channels |
| `Location` | Continent / country / city lookup | ⚠️ Over-strict unique constraints, see below |
| `Language` | Language lookup | Used by `Settings` and `AD` targeting |
| `User_Logs` | Login and security audit | Event type, IP, device, login method |
| `Cookies` | Cookie/session metadata | ⚠️ Legacy; use Redis for sessions |

### Social graph

| Table | Purpose | Notes |
| :--- | :--- | :--- |
| `Follow` | Directed follow edges | `Follower_User_ID` → `Following_User_ID` |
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
| `Analytics` | Daily per-user activity summary | ⚠️ Move to a warehouse at scale |
| `Recommendation_Content` | Recommended posts per user | Connects users, content and algorithms |
| `Recommendation_User` | Recommended users per user | Connects users and algorithms |
| `AD` | Ad campaigns, targeting, spend | ❌ Contains card fields, remove them |

---

## 🧮 Schema Size

| Metric | Base schema | After migrations |
| :--- | ---: | ---: |
| Application tables | 25 | 35 |
| Columns | 248 | 316 |
| Foreign keys | 54 | 74 |
| Unique constraints | 13 | 19 |
| Check constraints | 7 | 13 |
| Nonclustered indexes (excluding key constraints) | 0 | 74 |

`sysdiagrams` is an SSMS helper table and is not counted.

---

## ⚙️ Programmable Objects

The repository previously claimed “25+ stored procedures”. The backups contain **eight**:

| Object | Type | Purpose |
| :--- | :--- | :--- |
| `dbo.Create_User` | Procedure | Registers a customer, settings, first log, algorithm and analytics row |
| `sp_alterdiagram`, `sp_creatediagram`, `sp_dropdiagram`, `sp_renamediagram`, `sp_upgraddiagrams` | Procedures | SSMS database-diagram support |
| `sp_helpdiagramdefinition`, `sp_helpdiagrams` | Procedures | SSMS database-diagram support |
| `fn_diagramobjects` | Scalar function | SSMS database-diagram support |

There are **no views and no triggers**. Counters such as `Follower_Count` and
`Like_Count` must be maintained by the application.

### `Create_User`

The original procedure inserted the customer, settings, algorithm and analytics rows,
then failed on `User_Logs` because `Login_Location_ID` is `NOT NULL` and was never
written. It still returned `@Procedure_Result = 1`. Migration
`007_fix_create_user.sql` replaces it with a transactional version that writes the
location and rethrows errors.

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
  @Customer_Phone = 1234567890,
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

The parameter name `@Logs_Operating_System` hides the original `Operaeting_System`
column typo; the column name is unchanged.

---

## 🧩 Migrations

| Migration | What it adds or fixes |
| :--- | :--- |
| `001_bookmarks.sql` | Collections and saved posts, one bookmark per user/post |
| `002_stories.sql` | Stories with expiry check, per-viewer seen state |
| `003_polls.sql` | One poll per post, ordered options, one vote per option/user |
| `004_mentions.sql` | Exactly one source per mention, indexed by mentioned user |
| `005_media_variants.sql` | Media assets linked to posts or messages, renditions per format |
| `006_indexes.sql` | Every FK indexed, plus feed, messaging and moderation composites |
| `007_fix_create_user.sql` | Repairs the registration procedure |
| `008_fix_report_type_default.sql` | Replaces the invalid `96:00:00` time default |

All migrations are idempotent. They are **not** included in the `.bak` files; run them
after restoring a backup.

---

## 🛡️ Integrity Rules

- **54 foreign keys** in the base schema, **74** after migrations. All use `NO ACTION`;
  the application controls delete order.
- **13 unique constraints** in the base schema: username, email and phone; hashtag and
  category names; language name; country and continent; report type; one settings row
  per user; blocking-reason fields.
- **7 check constraints** restrict content/message types, cookie types, login methods and
  algorithm types.
- Defaults cover counters, timestamps, status flags and notification channels.
- The Docker database is created with `Turkish_CI_AS` to match the backups.

---

## ⚠️ Modernization Notes

| Area | Current implementation | Recommended approach |
| :--- | :--- | :--- |
| Sessions | `Cookies` table | Redis / Memcached |
| Feed | `Content` + `Follow` queries | Fan-out on write, cache or a feed store |
| Media | URLs in `Content` | Object storage (S3, Azure Blob, MinIO) |
| Analytics | `Analytics` table | Warehouse (ClickHouse, Snowflake) |
| Chat | `Message` table | Dedicated store for very high volume |
| Ranking | `Algorithm` table | Application/ML service |
| Notifications | `Notification` table | Queue + push service (FCM/APNs) |
| Payments | Card fields in `AD` | ❌ Tokenize with a payment provider |

---

## ❌ Known Limitations

1. **`BasicMedia_DB.bak` is incomplete** and cannot be restored (error 3132). Use the
   SQL scripts.
2. **Card data in `AD`**: `Card_Number`, `Card_CVC`, `Card_Fullname` and
   `Card_Expiration_Date` should not be stored. `Card_CVC` is a `tinyint`, so it cannot
   hold a real CVC anyway.
3. **Plaintext password column**: `Customer.Password` is `varchar(100)`. Hash in the
   application with Argon2id or bcrypt.
4. **`Customer.Phone` is `int`** and overflows numbers above 2,147,483,647 (common for
   10-digit mobile numbers). Widen it before production.
5. **`Location` uniqueness is too strict**: unique `Continent` allows one country per
   continent; unique `Country` allows one city per country.
6. **`Notification.ID` is `smallint`** (32,767 rows maximum).
7. **Counters are denormalized** and there are no triggers to maintain them.
8. **Typos in identifiers** (`Clikcs`, `Dailty_Content_Num`, `Operaeting_System`,
   `Recevier_User_ID`, `Recınnebdation`) remain for backward compatibility.
9. **No soft delete, rowversion or audit columns** beyond `User_Logs`.
10. **No API, authentication, tests or scheduled jobs** ship with the repository; it is
    a data layer only.

---

## 🗺️ Suggested Next Steps

- [ ] Add integration tests that create a user, post, comment, like, bookmark and poll.
- [ ] Widen `Customer.Phone` and fix the `Location` keys with a dedicated migration.
- [ ] Tokenize or drop the card columns in `AD`.
- [ ] Add counter-maintenance triggers or application jobs.
- [ ] Build the reference API.
