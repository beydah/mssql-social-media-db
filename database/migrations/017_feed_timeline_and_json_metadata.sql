-- 017_feed_timeline_and_json_metadata.sql
-- Adds the hybrid fan-out home feed table (dbo.User_Timeline) plus native
-- SQL Server ISJSON-validated metadata columns on Content and Notification.
-- Idempotent: checks OBJECT_ID, COL_LENGTH, and catalog constraints first.

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.User_Timeline', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.User_Timeline (
        ID             bigint        IDENTITY(1,1) NOT NULL,
        User_ID        int           NOT NULL,
        Content_ID     int           NOT NULL,
        Author_User_ID int           NOT NULL,
        Source         varchar(20)   NOT NULL CONSTRAINT DF_User_Timeline_Source DEFAULT ('follow'),
        Rank_Score     decimal(9,4)  NOT NULL CONSTRAINT DF_User_Timeline_Rank DEFAULT (1.0000),
        Created_At     datetime2(3)  NOT NULL CONSTRAINT DF_User_Timeline_Created_At DEFAULT (SYSUTCDATETIME()),
        CONSTRAINT PK_User_Timeline PRIMARY KEY CLUSTERED (ID),
        CONSTRAINT UQ_User_Timeline_User_Content UNIQUE (User_ID, Content_ID),
        CONSTRAINT CK_User_Timeline_Source CHECK (Source IN ('follow', 'recommended', 'promoted', 'self')),
        CONSTRAINT FK_User_Timeline_User FOREIGN KEY (User_ID) REFERENCES dbo.Customer (ID),
        CONSTRAINT FK_User_Timeline_Content FOREIGN KEY (Content_ID) REFERENCES dbo.Content (ID),
        CONSTRAINT FK_User_Timeline_Author FOREIGN KEY (Author_User_ID) REFERENCES dbo.Customer (ID)
    );
END
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.User_Timeline')
      AND name = N'IX_User_Timeline_Feed'
)
BEGIN
    CREATE NONCLUSTERED INDEX IX_User_Timeline_Feed
        ON dbo.User_Timeline (User_ID, Created_At DESC, ID DESC)
        INCLUDE (Content_ID, Author_User_ID, Rank_Score, Source);
END
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.User_Timeline')
      AND name = N'IX_User_Timeline_Content'
)
BEGIN
    CREATE NONCLUSTERED INDEX IX_User_Timeline_Content
        ON dbo.User_Timeline (Content_ID);
END
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.User_Timeline')
      AND name = N'IX_User_Timeline_Author'
)
BEGIN
    CREATE NONCLUSTERED INDEX IX_User_Timeline_Author
        ON dbo.User_Timeline (Author_User_ID);
END
GO

-- Native JSON metadata columns with ISJSON() check constraints ------------
IF COL_LENGTH(N'dbo.Content', N'Metadata_JSON') IS NULL
    ALTER TABLE dbo.Content ADD Metadata_JSON nvarchar(max) NULL;
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.check_constraints
    WHERE parent_object_id = OBJECT_ID(N'dbo.Content')
      AND name = N'CK_Content_Metadata_IsJson'
)
BEGIN
    ALTER TABLE dbo.Content WITH CHECK
        ADD CONSTRAINT CK_Content_Metadata_IsJson
        CHECK (Metadata_JSON IS NULL OR ISJSON(Metadata_JSON) = 1);
END
GO

IF COL_LENGTH(N'dbo.Notification', N'Payload_JSON') IS NULL
    ALTER TABLE dbo.Notification ADD Payload_JSON nvarchar(max) NULL;
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.check_constraints
    WHERE parent_object_id = OBJECT_ID(N'dbo.Notification')
      AND name = N'CK_Notification_Payload_IsJson'
)
BEGIN
    ALTER TABLE dbo.Notification WITH CHECK
        ADD CONSTRAINT CK_Notification_Payload_IsJson
        CHECK (Payload_JSON IS NULL OR ISJSON(Payload_JSON) = 1);
END
GO
