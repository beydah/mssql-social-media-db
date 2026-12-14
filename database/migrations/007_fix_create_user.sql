-- 007_fix_create_user.sql
-- The original dbo.Create_User never wrote User_Logs.Login_Location_ID, which is
-- NOT NULL, so every registration inserted the customer and then failed the log
-- insert while still returning "success". This version writes the location, wraps
-- the work in a transaction and reports failures instead of swallowing them.
-- Idempotent: CREATE OR ALTER replaces the previous definition.

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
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
    SET @Procedure_Result = 0;

    IF EXISTS (SELECT 1 FROM dbo.Customer WHERE Username = @Customer_Username OR Email = @Customer_Email OR Phone = @Customer_Phone)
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
            (Event_Type, User_ID, IP_Address, Operaeting_System, Login_Method, Login_Location_ID)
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
