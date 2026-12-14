-- 010_phone_as_text.sql
-- Customer.Phone was int, which overflows common 10-digit mobile numbers and
-- cannot store E.164 values such as +905551112233. Store it as varchar(20),
-- keep the unique constraint and add a format check.
-- dbo.Create_User is recreated with a varchar phone parameter.
-- Idempotent: every step checks the current type or constraint state.

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

-- Drop the unique constraint on Phone before changing its type.
DECLARE @phone_unique sysname;
SELECT @phone_unique = kc.name
FROM sys.key_constraints AS kc
JOIN sys.index_columns AS ic
    ON ic.object_id = kc.parent_object_id
   AND ic.index_id = kc.unique_index_id
JOIN sys.columns AS c
    ON c.object_id = ic.object_id
   AND c.column_id = ic.column_id
WHERE kc.parent_object_id = OBJECT_ID(N'dbo.Customer')
  AND kc.type = 'UQ'
  AND c.name = N'Phone';

IF @phone_unique IS NOT NULL
BEGIN
    DECLARE @drop_phone_unique nvarchar(max) =
        N'ALTER TABLE dbo.Customer DROP CONSTRAINT ' + QUOTENAME(@phone_unique);
    EXEC sp_executesql @drop_phone_unique;
END
GO

IF EXISTS (
    SELECT 1
    FROM sys.columns AS c
    JOIN sys.types AS t ON t.user_type_id = c.user_type_id
    WHERE c.object_id = OBJECT_ID(N'dbo.Customer')
      AND c.name = N'Phone'
      AND t.name IN (N'int', N'bigint', N'smallint', N'tinyint')
)
BEGIN
    ALTER TABLE dbo.Customer ALTER COLUMN Phone varchar(20) NOT NULL;
END
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.indexes AS i
    JOIN sys.index_columns AS ic
        ON ic.object_id = i.object_id
       AND ic.index_id = i.index_id
    JOIN sys.columns AS c
        ON c.object_id = ic.object_id
       AND c.column_id = ic.column_id
    WHERE i.object_id = OBJECT_ID(N'dbo.Customer')
      AND i.is_unique = 1
      AND c.name = N'Phone'
)
BEGIN
    ALTER TABLE dbo.Customer
        ADD CONSTRAINT UQ_Customer_Phone UNIQUE (Phone);
END
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.check_constraints
    WHERE parent_object_id = OBJECT_ID(N'dbo.Customer')
      AND name = N'CK_Customer_Phone_Format'
)
BEGIN
    ALTER TABLE dbo.Customer WITH CHECK
        ADD CONSTRAINT CK_Customer_Phone_Format
        CHECK (Phone NOT LIKE '%[^0-9+]%' AND LEN(Phone) BETWEEN 7 AND 20);
END
GO

ALTER TABLE dbo.Customer CHECK CONSTRAINT CK_Customer_Phone_Format;
GO

CREATE OR ALTER PROCEDURE dbo.Create_User
    @Procedure_Result BIT OUTPUT,
    @Customer_Settings_Logs_Location_ID SMALLINT,
    @Settings_Logs_Algorithm_Analytics_User_ID INT OUTPUT,
    @Customer_Username VARCHAR(100),
    @Customer_Password VARCHAR(100),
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
