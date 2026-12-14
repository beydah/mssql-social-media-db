-- Smoke test for the SocialMediaDB schema.
-- Run after scripts/setup.ps1 or setup.sh. Raises an error (non-zero sqlcmd exit
-- code with -b) when any assertion fails.
-- The registration test runs inside a transaction and rolls back, so the demo
-- data stays at 560 customers.

SET NOCOUNT ON;
SET XACT_ABORT ON;

DECLARE @count int;

SELECT @count = COUNT(*)
FROM sys.tables
WHERE is_ms_shipped = 0
  AND name <> N'Schema_Migrations';

IF @count <> 35
    THROW 51000, 'Expected 35 domain tables.', 1;

SELECT @count = COUNT(*) FROM dbo.Customer;
IF @count <> 560
    THROW 51001, 'Expected 560 demo customers.', 1;

SELECT @count = COUNT(*) FROM dbo.Schema_Migrations;
IF @count < 14
    THROW 51002, 'Expected at least 14 recorded migrations (000-013).', 1;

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

IF EXISTS (
    SELECT 1
    FROM sys.key_constraints AS kc
    JOIN sys.index_columns AS ic
        ON ic.object_id = kc.parent_object_id
       AND ic.index_id = kc.unique_index_id
    JOIN sys.columns AS c
        ON c.object_id = ic.object_id
       AND c.column_id = ic.column_id
    WHERE kc.parent_object_id = OBJECT_ID(N'dbo.Location')
      AND kc.type = 'UQ'
      AND c.name IN (N'Country', N'Continent')
)
    THROW 51011, 'Legacy Location unique constraints still exist.', 1;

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
    FROM sys.columns AS c
    JOIN sys.types AS t ON t.user_type_id = c.user_type_id
    WHERE c.object_id = OBJECT_ID(N'dbo.AD')
      AND c.name = N'Clicks'
      AND t.name = N'int'
)
    THROW 51015, 'AD.Clicks must be int.', 1;

IF NOT EXISTS (
    SELECT 1
    FROM sys.check_constraints
    WHERE parent_object_id = OBJECT_ID(N'dbo.Algorithm')
      AND name = N'CK_Algorithm_Type'
      AND definition LIKE N'%Recommendation%'
)
    THROW 51016, 'CK_Algorithm_Type was not corrected.', 1;

-- Remove leftovers from an interrupted earlier run.
DECLARE @qa_ids TABLE (ID int PRIMARY KEY);
INSERT INTO @qa_ids (ID)
SELECT ID FROM dbo.Customer WHERE Username = N'qa_smoke';

DELETE FROM dbo.Analytics WHERE User_ID IN (SELECT ID FROM @qa_ids);
DELETE FROM dbo.Algorithm WHERE User_ID IN (SELECT ID FROM @qa_ids);
DELETE FROM dbo.Settings WHERE User_ID IN (SELECT ID FROM @qa_ids);
DELETE FROM dbo.User_Logs WHERE User_ID IN (SELECT ID FROM @qa_ids);
DELETE FROM dbo.Customer WHERE ID IN (SELECT ID FROM @qa_ids);

-- Registration smoke test. The procedure commits, so wrap the call in an outer
-- transaction and roll the whole thing back.
BEGIN TRANSACTION;

DECLARE @ok bit, @uid int;

EXEC dbo.Create_User
    @Procedure_Result = @ok OUTPUT,
    @Customer_Settings_Logs_Location_ID = 1,
    @Settings_Logs_Algorithm_Analytics_User_ID = @uid OUTPUT,
    @Customer_Username = 'qa_smoke',
    @Customer_Password = 'not-a-real-hash',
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

IF @ok <> 1
    THROW 51017, 'Create_User did not return success.', 1;
IF @uid IS NULL OR @uid = 0
    THROW 51018, 'Create_User did not return the new user id.', 1;
IF NOT EXISTS (
    SELECT 1 FROM dbo.User_Logs
    WHERE User_ID = @uid AND Login_Location_ID = 1 AND Operating_System = 'Windows'
)
    THROW 51019, 'Create_User did not write the audit log row.', 1;

ROLLBACK TRANSACTION;

-- Report_Type default test, also rolled back.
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
