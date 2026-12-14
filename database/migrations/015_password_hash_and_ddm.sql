-- 015_password_hash_and_ddm.sql
-- Hardens credential and PII columns:
--   1. Renames Customer.Password to Password_Hash and widens it to varchar(255)
--      so modern Argon2id/scrypt/bcrypt hashes fit without truncation.
--   2. Updates dbo.Create_User to store @Customer_Password (varchar(255)) into
--      Customer.Password_Hash while keeping parameter compatibility.
--   3. Applies SQL Server Dynamic Data Masking (DDM) on Customer.Email,
--      Customer.Phone, and User_Logs.IP_Address so non-privileged readers
--      (such as smdb_reader) see masked PII by default.
-- Idempotent: every step verifies column name, width, and masking state.

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

IF COL_LENGTH(N'dbo.Customer', N'Password') IS NOT NULL
   AND COL_LENGTH(N'dbo.Customer', N'Password_Hash') IS NULL
BEGIN
    EXEC sp_rename N'dbo.Customer.Password', N'Password_Hash', N'COLUMN';
END
GO

IF EXISTS (
    SELECT 1
    FROM sys.columns AS c
    JOIN sys.types AS t ON t.user_type_id = c.user_type_id
    WHERE c.object_id = OBJECT_ID(N'dbo.Customer')
      AND c.name = N'Password_Hash'
      AND t.name = N'varchar'
      AND c.max_length < 255
)
BEGIN
    ALTER TABLE dbo.Customer ALTER COLUMN Password_Hash varchar(255) NOT NULL;
END
GO

-- Dynamic Data Masking on PII columns -------------------------------------
IF NOT EXISTS (
    SELECT 1 FROM sys.masked_columns
    WHERE object_id = OBJECT_ID(N'dbo.Customer')
      AND name = N'Email'
      AND is_masked = 1
)
BEGIN
    ALTER TABLE dbo.Customer
        ALTER COLUMN Email ADD MASKED WITH (FUNCTION = 'email()');
END
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.masked_columns
    WHERE object_id = OBJECT_ID(N'dbo.Customer')
      AND name = N'Phone'
      AND is_masked = 1
)
BEGIN
    ALTER TABLE dbo.Customer
        ALTER COLUMN Phone ADD MASKED WITH (FUNCTION = 'partial(3, "*****", 2)');
END
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.masked_columns
    WHERE object_id = OBJECT_ID(N'dbo.User_Logs')
      AND name = N'IP_Address'
      AND is_masked = 1
)
BEGIN
    ALTER TABLE dbo.User_Logs
        ALTER COLUMN IP_Address ADD MASKED WITH (FUNCTION = 'default()');
END
GO

CREATE OR ALTER PROCEDURE dbo.Create_User
    @Procedure_Result BIT OUTPUT,
    @Customer_Settings_Logs_Location_ID SMALLINT,
    @Settings_Logs_Algorithm_Analytics_User_ID INT OUTPUT,
    @Customer_Username VARCHAR(100),
    @Customer_Password VARCHAR(255),
    @Customer_Email VARCHAR(100),
    @Customer_Phone VARCHAR(20),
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
            (Username, Password_Hash, Email, Phone, Name, Surname, Birthday, Gender, Biography, Location_ID)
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
