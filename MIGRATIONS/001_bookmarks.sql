-- 001_bookmarks.sql
-- Saved posts and user-curated bookmark collections.
-- Idempotent: safe to run more than once.

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.Bookmark_Collection', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Bookmark_Collection
    (
        ID         INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Bookmark_Collection PRIMARY KEY,
        User_ID    INT               NOT NULL,
        Name       VARCHAR(100)      NOT NULL,
        Created_At SMALLDATETIME     NOT NULL CONSTRAINT DF_Bookmark_Collection_Created_At DEFAULT (GETDATE()),
        CONSTRAINT FK_Bookmark_Collection_Customer FOREIGN KEY (User_ID) REFERENCES dbo.Customer (ID),
        CONSTRAINT UQ_Bookmark_Collection_User_Name UNIQUE (User_ID, Name)
    );
END
GO

IF OBJECT_ID(N'dbo.Bookmark', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Bookmark
    (
        ID            INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Bookmark PRIMARY KEY,
        User_ID       INT               NOT NULL,
        Content_ID    INT               NOT NULL,
        Collection_ID INT               NULL,
        Note          VARCHAR(500)      NULL,
        Created_At    SMALLDATETIME     NOT NULL CONSTRAINT DF_Bookmark_Created_At DEFAULT (GETDATE()),
        CONSTRAINT FK_Bookmark_Customer FOREIGN KEY (User_ID) REFERENCES dbo.Customer (ID),
        CONSTRAINT FK_Bookmark_Content FOREIGN KEY (Content_ID) REFERENCES dbo.Content (ID),
        CONSTRAINT FK_Bookmark_Collection FOREIGN KEY (Collection_ID) REFERENCES dbo.Bookmark_Collection (ID),
        CONSTRAINT UQ_Bookmark_User_Content UNIQUE (User_ID, Content_ID)
    );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Bookmark') AND name = N'IX_Bookmark_User_Created')
    CREATE INDEX IX_Bookmark_User_Created ON dbo.Bookmark (User_ID, Created_At DESC);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Bookmark') AND name = N'IX_Bookmark_Collection')
    CREATE INDEX IX_Bookmark_Collection ON dbo.Bookmark (Collection_ID);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Bookmark') AND name = N'IX_Bookmark_Content')
    CREATE INDEX IX_Bookmark_Content ON dbo.Bookmark (Content_ID);
GO
