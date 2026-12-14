-- 014_soft_deletes_and_audit_columns.sql
-- Adds soft-delete timestamps (Deleted_At), modification timestamps (Updated_At),
-- and optimistic concurrency tokens (Row_Version) to core mutable domain tables,
-- plus filtered nonclustered indexes for active-row queries.
-- Idempotent: every column and index checks system catalog metadata first.

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

-- dbo.Customer ------------------------------------------------------------
IF COL_LENGTH(N'dbo.Customer', N'Deleted_At') IS NULL
    ALTER TABLE dbo.Customer ADD Deleted_At datetime2(3) NULL;
GO
IF COL_LENGTH(N'dbo.Customer', N'Updated_At') IS NULL
    ALTER TABLE dbo.Customer ADD Updated_At datetime2(3) NULL;
GO
IF COL_LENGTH(N'dbo.Customer', N'Row_Version') IS NULL
    ALTER TABLE dbo.Customer ADD Row_Version rowversion NOT NULL;
GO

-- dbo.Content -------------------------------------------------------------
IF COL_LENGTH(N'dbo.Content', N'Deleted_At') IS NULL
    ALTER TABLE dbo.Content ADD Deleted_At datetime2(3) NULL;
GO
IF COL_LENGTH(N'dbo.Content', N'Updated_At') IS NULL
    ALTER TABLE dbo.Content ADD Updated_At datetime2(3) NULL;
GO
IF COL_LENGTH(N'dbo.Content', N'Row_Version') IS NULL
    ALTER TABLE dbo.Content ADD Row_Version rowversion NOT NULL;
GO

-- dbo.Comment -------------------------------------------------------------
IF COL_LENGTH(N'dbo.Comment', N'Deleted_At') IS NULL
    ALTER TABLE dbo.Comment ADD Deleted_At datetime2(3) NULL;
GO
IF COL_LENGTH(N'dbo.Comment', N'Updated_At') IS NULL
    ALTER TABLE dbo.Comment ADD Updated_At datetime2(3) NULL;
GO
IF COL_LENGTH(N'dbo.Comment', N'Row_Version') IS NULL
    ALTER TABLE dbo.Comment ADD Row_Version rowversion NOT NULL;
GO

-- dbo.Message -------------------------------------------------------------
IF COL_LENGTH(N'dbo.Message', N'Deleted_At') IS NULL
    ALTER TABLE dbo.Message ADD Deleted_At datetime2(3) NULL;
GO
IF COL_LENGTH(N'dbo.Message', N'Updated_At') IS NULL
    ALTER TABLE dbo.Message ADD Updated_At datetime2(3) NULL;
GO
IF COL_LENGTH(N'dbo.Message', N'Row_Version') IS NULL
    ALTER TABLE dbo.Message ADD Row_Version rowversion NOT NULL;
GO

-- Filtered active-row indexes ---------------------------------------------
IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.Customer')
      AND name = N'IX_Customer_Active_Username'
)
BEGIN
    CREATE NONCLUSTERED INDEX IX_Customer_Active_Username
        ON dbo.Customer (Username)
        INCLUDE (Account_Status, Private_Account)
        WHERE Deleted_At IS NULL;
END
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.Content')
      AND name = N'IX_Content_Active_Feed'
)
BEGIN
    CREATE NONCLUSTERED INDEX IX_Content_Active_Feed
        ON dbo.Content (User_ID, Creation_Date DESC, ID DESC)
        INCLUDE (Type, Like_Count, Comment_Count)
        WHERE Deleted_At IS NULL;
END
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.Comment')
      AND name = N'IX_Comment_Active_Content'
)
BEGIN
    CREATE NONCLUSTERED INDEX IX_Comment_Active_Content
        ON dbo.Comment (Content_ID, Comment_Date DESC)
        WHERE Deleted_At IS NULL;
END
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.Message')
      AND name = N'IX_Message_Active_Conversation'
)
BEGIN
    CREATE NONCLUSTERED INDEX IX_Message_Active_Conversation
        ON dbo.Message (Conversation_ID, Creation_Date DESC)
        WHERE Deleted_At IS NULL AND isDeleted = 0;
END
GO
