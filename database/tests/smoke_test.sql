-- Smoke test for the SocialMediaDB schema (migrations 000-017).
-- Run after scripts/setup.ps1 or setup.sh. Raises an error (non-zero sqlcmd exit
-- code with -b) when any assertion fails.
-- Behavioral tests run inside transactions and roll back, so demo data stays at 560 rows.

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @count int;

-- 1. Core counts ----------------------------------------------------------
SELECT @count = COUNT(*)
FROM sys.tables
WHERE is_ms_shipped = 0
  AND name <> N'Schema_Migrations';

IF @count <> 36
    THROW 51000, 'Expected 36 domain tables (25 base + 11 added by migrations).', 1;

SELECT @count = COUNT(*) FROM dbo.Customer;
IF @count <> 560
    THROW 51001, 'Expected 560 demo customers.', 1;

SELECT @count = COUNT(*) FROM dbo.Schema_Migrations;
IF @count < 18
    THROW 51002, 'Expected at least 18 recorded migrations (000-017).', 1;

-- 2. Migrations 009-013 repairs -------------------------------------------
IF COL_LENGTH(N'dbo.AD', N'Clicks') IS NULL
    THROW 51003, 'AD.Clicks is missing.', 1;
IF COL_LENGTH(N'dbo.AD', N'Clikcs') IS NOT NULL
    THROW 51004, 'Legacy AD.Clikcs still exists.', 1;
IF COL_LENGTH(N'dbo.Analytics', N'Daily_Content_Num') IS NULL
    THROW 51005, 'Analytics.Daily_Content_Num is missing.', 1;
IF COL_LENGTH(N'dbo.User_Logs', N'Operating_System') IS NULL
    THROW 51006, 'User_Logs.Operating_System is missing.', 1;
IF COL_LENGTH(N'dbo.Request', N'Receiver_User_ID') IS NULL
    THROW 51007, 'Request.Receiver_User_ID is missing.', 1;

IF NOT EXISTS (
    SELECT 1
    FROM sys.columns AS c
    JOIN sys.types AS t ON t.user_type_id = c.user_type_id
    WHERE c.object_id = OBJECT_ID(N'dbo.Customer')
      AND c.name = N'Phone'
      AND t.name = N'varchar'
      AND c.max_length = 20
)
    THROW 51008, 'Customer.Phone must be varchar(20).', 1;

IF EXISTS (
    SELECT 1
    FROM sys.columns
    WHERE object_id = OBJECT_ID(N'dbo.AD')
      AND name IN (N'Card_Number', N'Card_Expiration_Date', N'Card_Fullname', N'Card_CVC')
)
    THROW 51009, 'Card columns still exist on AD.', 1;
IF COL_LENGTH(N'dbo.AD', N'Payment_Token') IS NULL
    THROW 51010, 'AD.Payment_Token is missing.', 1;

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Location') AND name = N'UQ_Location_Place')
    THROW 51012, 'UQ_Location_Place is missing.', 1;
IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Location') AND name = N'UQ_Location_Country_Level')
    THROW 51013, 'UQ_Location_Country_Level is missing.', 1;

IF NOT EXISTS (
    SELECT 1
    FROM sys.columns AS c
    JOIN sys.types AS t ON t.user_type_id = c.user_type_id
    WHERE c.object_id = OBJECT_ID(N'dbo.Notification')
      AND c.name = N'ID'
      AND t.name = N'int'
)
    THROW 51014, 'Notification.ID must be int.', 1;

IF NOT EXISTS (
    SELECT 1
    FROM sys.check_constraints
    WHERE parent_object_id = OBJECT_ID(N'dbo.Algorithm')
      AND name = N'CK_Algorithm_Type'
      AND definition LIKE N'%Recommendation%'
)
    THROW 51016, 'CK_Algorithm_Type was not corrected.', 1;

-- 3. Migrations 014-017 structural checks ---------------------------------
IF COL_LENGTH(N'dbo.Customer', N'Deleted_At') IS NULL
   OR COL_LENGTH(N'dbo.Customer', N'Row_Version') IS NULL
   OR COL_LENGTH(N'dbo.Content', N'Deleted_At') IS NULL
   OR COL_LENGTH(N'dbo.Comment', N'Row_Version') IS NULL
   OR COL_LENGTH(N'dbo.Message', N'Deleted_At') IS NULL
    THROW 51021, 'Migration 014 soft-delete/rowversion columns are missing.', 1;

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Content') AND name = N'IX_Content_Active_Feed')
    THROW 51022, 'IX_Content_Active_Feed filtered index is missing.', 1;

IF COL_LENGTH(N'dbo.Customer', N'Password') IS NOT NULL
   OR COL_LENGTH(N'dbo.Customer', N'Password_Hash') IS NULL
    THROW 51023, 'Customer.Password must be renamed to Password_Hash.', 1;

IF NOT EXISTS (
    SELECT 1
    FROM sys.columns AS c
    JOIN sys.types AS t ON t.user_type_id = c.user_type_id
    WHERE c.object_id = OBJECT_ID(N'dbo.Customer')
      AND c.name = N'Password_Hash'
      AND t.name = N'varchar'
      AND c.max_length = 255
)
    THROW 51024, 'Customer.Password_Hash must be varchar(255).', 1;

SELECT @count = COUNT(*)
FROM sys.masked_columns
WHERE is_masked = 1
  AND (
      (object_id = OBJECT_ID(N'dbo.Customer') AND name IN (N'Email', N'Phone'))
      OR (object_id = OBJECT_ID(N'dbo.User_Logs') AND name = N'IP_Address')
  );
IF @count <> 3
    THROW 51025, 'Expected Dynamic Data Masking on Customer.Email, Customer.Phone, and User_Logs.IP_Address.', 1;

SELECT @count = COUNT(*) FROM sys.views WHERE is_ms_shipped = 0;
IF @count < 5
    THROW 51026, 'Expected at least 5 application views from migration 016.', 1;

SELECT @count = COUNT(*) FROM sys.procedures WHERE is_ms_shipped = 0;
IF @count < 6
    THROW 51027, 'Expected at least 6 stored procedures (Create_User + 5 atomic SPs).', 1;

IF OBJECT_ID(N'dbo.User_Timeline', N'U') IS NULL
   OR COL_LENGTH(N'dbo.Content', N'Metadata_JSON') IS NULL
   OR COL_LENGTH(N'dbo.Notification', N'Payload_JSON') IS NULL
    THROW 51028, 'Migration 017 User_Timeline or JSON metadata columns are missing.', 1;

-- 4. Clean up any leftover qa_smoke user ----------------------------------
DECLARE @qa_ids TABLE (ID int PRIMARY KEY);
INSERT INTO @qa_ids (ID)
SELECT ID FROM dbo.Customer WHERE Username = N'qa_smoke';

DELETE FROM dbo.Analytics WHERE User_ID IN (SELECT ID FROM @qa_ids);
DELETE FROM dbo.Algorithm WHERE User_ID IN (SELECT ID FROM @qa_ids);
DELETE FROM dbo.Settings WHERE User_ID IN (SELECT ID FROM @qa_ids);
DELETE FROM dbo.User_Logs WHERE User_ID IN (SELECT ID FROM @qa_ids);
DELETE FROM dbo.Customer WHERE ID IN (SELECT ID FROM @qa_ids);

-- 5. Registration + atomic procedures behavioral test (rolled back) -------
BEGIN TRANSACTION;

DECLARE @ok bit, @uid int;
DECLARE @hash varchar(255) = '$argon2id$v=19$m=65536,t=3,p=4$c29tZXNhbHQ$RdescudvJCsgt3ub+b+dWRWJTmaaJObG';

EXEC dbo.Create_User
    @Procedure_Result = @ok OUTPUT,
    @Customer_Settings_Logs_Location_ID = 1,
    @Settings_Logs_Algorithm_Analytics_User_ID = @uid OUTPUT,
    @Customer_Username = 'qa_smoke',
    @Customer_Password = @hash,
    @Customer_Email = 'qa_smoke@example.com',
    @Customer_Phone = '+905551112233',
    @Customer_Name = 'QA',
    @Customer_Surname = 'Smoke',
    @Customer_Birthday = '1990-01-01',
    @Customer_Gender = 0,
    @Customer_Biography = 'smoke test',
    @Settings_Language_ID = 1,
    @Logs_Event_Type = 'Registration',
    @Logs_IP_Address = '127.0.0.1',
    @Logs_Operating_System = 'Windows',
    @Logs_Login_Method = 'Email Password',
    @Algorithm_Type = 'Sorting',
    @Algorithm_Name = 'Default',
    @Algorithm_Description = 'Default sorting';

IF @ok <> 1 OR @uid IS NULL OR @uid = 0
    THROW 51017, 'Create_User failed.', 1;

IF NOT EXISTS (
    SELECT 1 FROM dbo.User_Logs
    WHERE User_ID = @uid AND Login_Location_ID = 1 AND Operating_System = 'Windows'
)
    THROW 51019, 'Create_User did not write the audit log row.', 1;

-- Pick an existing peer user to test Follow, Feed, Like, DM, Timeline, Soft Delete
DECLARE @peer_id int;
SELECT TOP (1) @peer_id = ID FROM dbo.Customer WHERE ID <> @uid ORDER BY ID ASC;

DECLARE @is_following bit;
EXEC dbo.sp_Toggle_Follow @Follower_User_ID = @uid, @Following_User_ID = @peer_id, @Is_Following = @is_following OUTPUT;
IF @is_following <> 1
    THROW 51029, 'sp_Toggle_Follow did not activate follow.', 1;

INSERT INTO dbo.Content (User_ID, Title, Description, Type, Content_URL, Metadata_JSON)
VALUES (@peer_id, 'QA Post', 'Smoke test post', 'txt', 'https://cdn.example.com/posts/qa-1', '{"lang":"en","tags":["sql"]}');
DECLARE @content_id int = SCOPE_IDENTITY();

INSERT INTO dbo.User_Timeline (User_ID, Content_ID, Author_User_ID, Source, Rank_Score)
VALUES (@uid, @content_id, @peer_id, 'follow', 0.9500);

DECLARE @is_liked bit;
EXEC dbo.sp_Toggle_Like @User_ID = @uid, @Content_ID = @content_id, @Is_Liked = @is_liked OUTPUT;
IF @is_liked <> 1 OR (SELECT Like_Count FROM dbo.Content WHERE ID = @content_id) <> 1
    THROW 51030, 'sp_Toggle_Like failed to increment Like_Count.', 1;

EXEC dbo.sp_Toggle_Like @User_ID = @uid, @Content_ID = @content_id, @Is_Liked = @is_liked OUTPUT;
IF @is_liked <> 0 OR (SELECT Like_Count FROM dbo.Content WHERE ID = @content_id) <> 0
    THROW 51031, 'sp_Toggle_Like failed to decrement Like_Count.', 1;

-- Verify views & feed SP compile and execute cleanly
IF NOT EXISTS (SELECT 1 FROM dbo.vw_Active_Feed WHERE Content_ID = @content_id)
    THROW 51032, 'vw_Active_Feed did not return active post.', 1;
IF NOT EXISTS (SELECT 1 FROM dbo.vw_User_Profile_Summary WHERE User_ID = @uid)
    THROW 51033, 'vw_User_Profile_Summary did not return new user.', 1;
EXEC dbo.sp_Get_Home_Feed @Viewer_User_ID = @uid, @Page_Size = 10;

-- Verify DM circular FK handling (create conversation, then reuse it)
DECLARE @conv1 int, @msg1 int, @conv2 int, @msg2 int;
EXEC dbo.sp_Send_Direct_Message @Sender_User_ID = @uid, @Recipient_User_ID = @peer_id, @Type = 'txt', @Content_URL = 'https://cdn.example.com/dm/1', @Conversation_ID = @conv1 OUTPUT, @Message_ID = @msg1 OUTPUT;
EXEC dbo.sp_Send_Direct_Message @Sender_User_ID = @peer_id, @Recipient_User_ID = @uid, @Type = 'txt', @Content_URL = 'https://cdn.example.com/dm/2', @Conversation_ID = @conv2 OUTPUT, @Message_ID = @msg2 OUTPUT;
IF @conv1 IS NULL OR @conv1 <> @conv2 OR @msg1 = @msg2
    THROW 51034, 'sp_Send_Direct_Message did not reuse conversation cleanly.', 1;

-- Verify soft delete removes post from vw_Active_Feed
DECLARE @deleted bit;
EXEC dbo.sp_Soft_Delete_Content @User_ID = @peer_id, @Content_ID = @content_id, @Affected = @deleted OUTPUT;
IF @deleted <> 1 OR EXISTS (SELECT 1 FROM dbo.vw_Active_Feed WHERE Content_ID = @content_id)
    THROW 51035, 'sp_Soft_Delete_Content failed to hide deleted post from vw_Active_Feed.', 1;

-- Verify remaining views query cleanly
DECLARE @v_cnt int;
SELECT @v_cnt = COUNT(*) FROM dbo.vw_Trending_Hashtags;
SELECT @v_cnt = COUNT(*) FROM dbo.vw_Moderation_Queue;
SELECT @v_cnt = COUNT(*) FROM dbo.vw_Unread_Notifications;

ROLLBACK TRANSACTION;

-- 6. Report_Type default test, also rolled back ---------------------------
BEGIN TRANSACTION;

INSERT dbo.Report_Type (Category_Name, Name, Importance_Score)
VALUES ('QA', 'QA default', 50);

IF NOT EXISTS (
    SELECT 1 FROM dbo.Report_Type
    WHERE Name = 'QA default' AND CAST(Deadline_Duration AS varchar(8)) = '04:00:00'
)
    THROW 51020, 'Report_Type.Deadline_Duration default is not 04:00:00.', 1;

ROLLBACK TRANSACTION;

PRINT 'SMOKE TEST PASSED';
