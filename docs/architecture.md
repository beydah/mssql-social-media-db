# Architecture

The repository ships the **data layer** of a social networking product. It is a single
SQL Server database with a normalized core, feature tables added by forward migrations,
and a small amount of infrastructure for migrations and access control.

---

## Design at a glance

```mermaid
flowchart TB
  subgraph Identity["Identity and social graph"]
    C[Customer]
    S[Settings]
    F[Follow]
    R[Request]
    B[Blocking]
    L[Location]
    LG[Language]
    UL[User_Logs]
  end
  subgraph Content["Content and engagement"]
    CO[Content]
    CM[Comment]
    LK[Liked]
    H[Hashtag]
    N[Notification]
    BM[Bookmark]
    ST[Story]
    PL[Poll]
    MN[Mention]
    MD[Media]
  end
  subgraph Messaging["Messaging"]
    CV[Conversation]
    MS[Message]
  end
  subgraph Moderation["Moderation"]
    RP[Report]
    RT[Report_Type]
  end
  subgraph Ranking["Ranking and analytics"]
    AL[Algorithm]
    AN[Analytics]
    RC[Recommendation_Content]
    RU[Recommendation_User]
  end
  subgraph Ads["Advertising"]
    AD[AD]
  end

  C --> S
  C --> F
  C --> CO
  CO --> CM
  CO --> LK
  CO --> BM
  CO --> ST
  CO --> PL
  CO --> MN
  CO --> MD
  C --> CV
  CV --> MS
  CO --> RP
  C --> AL
  C --> AN
  AL --> RC
  AL --> RU
  L --> C
  LG --> S
```

The diagram is a map, not a complete FK graph. The full relationship list is in
[database-reference.md](database-reference.md) and [diagrams/erd.md](diagrams/erd.md).

---

## Layers

| Layer | Objects | Responsibility |
| :--- | :--- | :--- |
| Reference data | `Location`, `Language`, `Blocking_Reason`, `Hashtag_Category`, `Report_Type` | Stable lookups with natural or surrogate keys |
| Identity | `Customer`, `Settings`, `Cookies`, `User_Logs` | Accounts, preferences, sessions, audit |
| Social graph | `Follow`, `Request`, `Blocking` | Directed edges and privacy controls |
| Content | `Content`, `Comment`, `Liked`, `Hashtag`, `Notification`, feature tables | Posts, reactions, discovery |
| Messaging | `Conversation`, `Message` | One-to-one threads and messages |
| Moderation | `Report`, `Report_Type` | User reports and SLA metadata |
| Ranking | `Algorithm`, `Analytics`, `Recommendation_*` | Per-user ranking settings and daily aggregates |
| Advertising | `AD` | Campaigns, targeting and spend |
| Infrastructure | `Schema_Migrations`, `sysdiagrams` | Migration history and SSMS diagrams |

---

## Core relationships

- `Customer` is the center of the model. `Settings`, `Follow`, `Content`, `User_Logs`,
  `Algorithm` and `Analytics` all reference it.
- `Content` owns comments, likes, bookmarks, stories, polls, mentions and media. A
  `Content` row has a type (`txt`, `img`, `vid`, `voc`) and a URL for media payloads.
- `Conversation` connects two customers; `Message` rows belong to a conversation and a
  sender.
- `Report` can point at a user, content, comment, message or hashtag through nullable
  foreign keys. `Report_Type` supplies the reason and deadline.
- `AD` targets languages and locations; card data was removed in favor of
  `Payment_Token`.

All foreign keys use `NO ACTION`. There are no cascading deletes, so the application
must delete in dependency order or clean up child rows explicitly.

---

## Key design decisions

| Decision | Why | Trade-off |
| :--- | :--- | :--- |
| Single `SocialMediaDB` database | Matches the original product and keeps the starter kit simple | Reporting and analytics share the OLTP workload until split out |
| `int` surrogate primary keys | Compact indexes and simple ORM mapping | Exposes sequential IDs; use a separate public identifier if that matters |
| `NO ACTION` foreign keys | Predictable deletes and no hidden cascades | Application must own delete order |
| Denormalized counters | Fast reads for follower, like and vote counts | Application must maintain them consistently |
| Forward-only migrations with checksums | Reproducible upgrades and drift detection | An applied migration cannot be edited; ship a new one |
| Feature migrations separate from the base schema | The base schema stays identical to the backup; features are additive and reviewable | New installs apply 14 files instead of one |
| `Payment_Token` instead of card columns | Keeps the database out of PCI scope | The payment provider must own the card UI and vault |
| Database roles instead of `sa` for applications | Least privilege | Requires a login and role assignment per application |

Architecture decisions are recorded in [adr/](adr/README.md).

---

## Data flow

1. **Registration.** The application hashes the password, calls `dbo.Create_User`, and
   receives the new customer ID. The procedure writes `Customer`, `Settings`, `User_Logs`,
   `Algorithm` and `Analytics` in one transaction.
2. **Publishing.** The application uploads media to object storage, inserts `Content`, and
   optionally inserts `Media` and `Media_Variant` rows for renditions.
3. **Engagement.** Likes, comments, bookmarks, story views, poll votes and mentions are
   separate rows. Counters are updated by the application in the same transaction.
4. **Feed reads.** The home feed joins `Content`, `Follow` and `Blocking`. Indexes from
   migration `006` cover the FK columns and the hot sort paths.
5. **Moderation.** A report inserts `Report` with a `Report_Type`; the deadline comes from
   the type's `Deadline_Duration` default.
6. **Operations.** `scripts/setup` builds or upgrades the database; `scripts/verify` runs
   the smoke test; backups are taken with `BACKUP DATABASE` (see
   [operations.md](operations.md)).

---

## What is intentionally not here

- No API, authentication service, background workers or push notifications.
- No triggers, views or scheduled jobs.
- No soft-delete, rowversion or generic audit columns beyond `User_Logs`.
- No partitioning, replication or high-availability setup.

Those belong to the application and platform layers. The schema is the stable contract
they build on.
