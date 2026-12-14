# ADR 0004: Soft Deletes, Dynamic Data Masking, Atomic Procedures, and Hybrid Feed Timeline

- **Status:** Accepted
- **Date:** 2026-12-14

## Context

Migrations `000`–`013` brought the extracted 25-table database to 35 clean domain tables, but four production data-layer gaps remained:

1. No soft-delete or optimistic concurrency columns (`Deleted_At`, `Row_Version`) on high-churn tables (`Customer`, `Content`, `Comment`, `Message`).
2. `Customer.Password` (`varchar(100)`) was too narrow for modern Argon2id hashes and PII columns (`Email`, `Phone`, `IP_Address`) were exposed unmasked to read-only roles.
3. Denormalized counters (`Like_Count`, `Follower_Count`, `Following_Count`, `Content_Count`) and circular `Conversation` ↔ `Message` FKs had no transactional stored-procedure helpers.
4. Home feed scaling relied solely on fan-out-on-read joins with no extensible JSON payload columns.

## Decision

Add four forward-only, idempotent migrations (`014`–`017`):

- **`014_soft_deletes_and_audit_columns.sql`**: Add `Deleted_At datetime2(3)`, `Updated_At datetime2(3)`, `Row_Version rowversion`, and four filtered nonclustered indexes (`WHERE Deleted_At IS NULL`).
- **`015_password_hash_and_ddm.sql`**: Rename and widen `Customer.Password_Hash varchar(255)`, update `dbo.Create_User`, and add Dynamic Data Masking on `Customer.Email`, `Customer.Phone`, and `User_Logs.IP_Address` paired with `DENY UNMASK TO smdb_reader`.
- **`016_views_and_atomic_procedures.sql`**: Add 5 read views (`vw_Active_Feed`, `vw_User_Profile_Summary`, `vw_Trending_Hashtags`, `vw_Moderation_Queue`, `vw_Unread_Notifications`) and 5 transactional stored procedures (`sp_Get_Home_Feed`, `sp_Toggle_Like`, `sp_Toggle_Follow`, `sp_Send_Direct_Message`, `sp_Soft_Delete_Content`).
- **`017_feed_timeline_and_json_metadata.sql`**: Add `dbo.User_Timeline` (36th domain table) for hybrid fan-out-on-write feeds plus `ISJSON()`-constrained `Content.Metadata_JSON` and `Notification.Payload_JSON`.

## Consequences

- Read-only analytical users in `smdb_reader` see masked PII automatically.
- Application teams can call tested transactional SPs instead of duplicating counter/FK logic.
- All behavioral flows are verified in `database/tests/smoke_test.sql` inside rolled-back transactions and statically audited by `tests/`.
