-- 009_rename_identifiers.sql
-- Repairs identifier typos without breaking dependants:
--   AD.Clikcs                  -> AD.Clicks
--   Analytics.Dailty_Content_Num -> Analytics.Daily_Content_Num
--   User_Logs.Operaeting_System -> User_Logs.Operating_System
--   Request.Recevier_User_ID   -> Request.Receiver_User_ID
--   Algorithm.Type value 'Rec<dotless i>nnebdation' -> 'Recommendation'
-- dbo.Create_User is recreated against the renamed column and now runs inside a
-- transaction with XACT_ABORT, matching 007_fix_create_user.sql.
-- Idempotent: every rename is guarded by COL_LENGTH checks.

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

IF COL_LENGTH(N'dbo.AD', N'Clikcs') IS NOT NULL
   AND COL_LENGTH(N'dbo.AD', N'Clicks') IS NULL
    EXEC sp_rename N'dbo.AD.Clikcs', N'Clicks', N'COLUMN';
GO

IF COL_LENGTH(N'dbo.Analytics', N'Dailty_Content_Num') IS NOT NULL
   AND COL_LENGTH(N'dbo.Analytics', N'Daily_Content_Num') IS NULL
    EXEC sp_rename N'dbo.Analytics.Dailty_Content_Num', N'Daily_Content_Num', N'COLUMN';
GO

IF COL_LENGTH(N'dbo.User_Logs', N'Operaeting_System') IS NOT NULL
   AND COL_LENGTH(N'dbo.User_Logs', N'Operating_System') IS NULL
    EXEC sp_rename N'dbo.User_Logs.Operaeting_System', N'Operating_System', N'COLUMN';
GO

IF COL_LENGTH(N'dbo.Request', N'Recevier_User_ID') IS NOT NULL
   AND COL_LENGTH(N'dbo.Request', N'Receiver_User_ID') IS NULL
    EXEC sp_rename N'dbo.Request.Recevier_User_ID', N'Receiver_User_ID', N'COLUMN';
GO

-- Drop the old check so the misspelled value can be updated.
DECLARE @algorithm_check sysname;
SELECT @algorithm_check = name
FROM sys.check_constraints
WHERE parent_object_id = OBJECT_ID(N'dbo.Algorithm')
  AND definition LIKE N'%Advertisement%';

IF @algorithm_check IS NOT NULL
BEGIN
    DECLARE @drop_check nvarchar(max) =
        N'ALTER TABLE dbo.Algorithm DROP CONSTRAINT ' + QUOTENAME(@algorithm_check);
    EXEC sp_executesql @drop_check;
END
GO

-- NCHAR(305) is the dotless i used by the original constraint.
UPDATE dbo.Algorithm
SET [Type] = N'Recommendation'
WHERE [Type] = N'Rec' + NCHAR(305) + N'nnebdation';
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.check_constraints
    WHERE parent_object_id = OBJECT_ID(N'dbo.Algorithm')
      AND name = N'CK_Algorithm_Type'
)
BEGIN
    ALTER TABLE dbo.Algorithm WITH CHECK
        ADD CONSTRAINT CK_Algorithm_Type
        CHECK ([Type] IN (N'Sorting', N'Filtering', N'Recommendation', N'Advertisement'));
END
GO

ALTER TABLE dbo.Algorithm CHECK CONSTRAINT CK_Algorithm_Type;
GO

CREATE OR ALTER PROCEDURE dbo.Create_User
    @Procedure_Result BIT OUTPUT,
    @Customer_Settings_Logs_Location_ID SMALLINT,
    @Settings_Logs_Algorithm_Analytics_User_ID INT OUTPUT,
    @Customer_Username VARCHAR(100),
    @Customer_Password VARCHAR(100),
    @Customer_Email VARCHAR(100),
    @Customer_Phone INT,
    @Customer_Name VARCHAR(100),
    @Customer_Surname VARCHAR(100),
    @Customer_Birthday SMALLDATETIME,
    @Customer_Gender BIT,
    @Customer_Biography VARCHAR(500),
    @Settings_Language_ID TINYINT,
    @Logs_Event_Type VARCHAR(100),
    @Logs_IP_Address VARCHAR(100),
    @Logs_Operating_System VARCHAR(100),
    @Logs_Login_Method VARCHAR(100),
    @Algorithm_Type VARCHAR(100),
    @Algorithm_Name VARCHAR(100),
    @Algorithm_Description VARCHAR(500)
AS
BEGIN
    SET NOCOUNT ON;
    SET XACT_ABORT ON;
    SET @Procedure_Result = 0;

    IF EXISTS (
        SELECT 1
        FROM dbo.Customer
        WHERE Username = @Customer_Username
           OR Email = @Customer_Email
           OR Phone = @Customer_Phone
    )
    BEGIN
        PRINT 'REGISTRATION FAILED';
        RETURN;
    END

    BEGIN TRY
        BEGIN TRANSACTION;

        INSERT INTO dbo.Customer
            (Username, Password, Email, Phone, Name, Surname, Birthday, Gender, Biography, Location_ID)
        VALUES
            (@Customer_Username, @Customer_Password, @Customer_Email, @Customer_Phone,
             @Customer_Name, @Customer_Surname, @Customer_Birthday, @Customer_Gender,
             @Customer_Biography, @Customer_Settings_Logs_Location_ID);

        SET @Settings_Logs_Algorithm_Analytics_User_ID = SCOPE_IDENTITY();

        INSERT INTO dbo.Settings
            (User_ID, Selected_Language_ID, Selected_Location_ID)
        VALUES
            (@Settings_Logs_Algorithm_Analytics_User_ID, @Settings_Language_ID,
             @Customer_Settings_Logs_Location_ID);

        INSERT INTO dbo.User_Logs
            (Event_Type, User_ID, IP_Address, Operating_System, Login_Method, Login_Location_ID)
        VALUES
            (@Logs_Event_Type, @Settings_Logs_Algorithm_Analytics_User_ID, @Logs_IP_Address,
             @Logs_Operating_System, @Logs_Login_Method, @Customer_Settings_Logs_Location_ID);

        INSERT INTO dbo.Algorithm
            (Type, Name, Description, User_ID)
        VALUES
            (@Algorithm_Type, @Algorithm_Name, @Algorithm_Description,
             @Settings_Logs_Algorithm_Analytics_User_ID);

        INSERT INTO dbo.Analytics (User_ID)
        VALUES (@Settings_Logs_Algorithm_Analytics_User_ID);

        COMMIT TRANSACTION;
        SET @Procedure_Result = 1;
        PRINT 'REGISTRATION SUCCESSFUL';
    END TRY
    BEGIN CATCH
        IF @@TRANCOUNT > 0
            ROLLBACK TRANSACTION;
        SET @Procedure_Result = 0;
        THROW;
    END CATCH
END
GO
