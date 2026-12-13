-- 004_mentions.sql
-- @mentions inside posts, comments or messages (exactly one source per row).
-- Idempotent: safe to run more than once.

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.Mention', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Mention
    (
        ID                INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Mention PRIMARY KEY,
        Mentioned_User_ID INT               NOT NULL,
        Content_ID        INT               NULL,
        Comment_ID        INT               NULL,
        Message_ID        INT               NULL,
        Created_At        SMALLDATETIME     NOT NULL CONSTRAINT DF_Mention_Created_At DEFAULT (GETDATE()),
        CONSTRAINT FK_Mention_Customer FOREIGN KEY (Mentioned_User_ID) REFERENCES dbo.Customer (ID),
        CONSTRAINT FK_Mention_Content FOREIGN KEY (Content_ID) REFERENCES dbo.Content (ID),
        CONSTRAINT FK_Mention_Comment FOREIGN KEY (Comment_ID) REFERENCES dbo.Comment (ID),
        CONSTRAINT FK_Mention_Message FOREIGN KEY (Message_ID) REFERENCES dbo.Message (ID),
        CONSTRAINT CK_Mention_One_Source CHECK
        (
            (CASE WHEN Content_ID IS NULL THEN 0 ELSE 1 END) +
            (CASE WHEN Comment_ID IS NULL THEN 0 ELSE 1 END) +
            (CASE WHEN Message_ID IS NULL THEN 0 ELSE 1 END) = 1
        )
    );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Mention') AND name = N'IX_Mention_User_Created')
    CREATE INDEX IX_Mention_User_Created ON dbo.Mention (Mentioned_User_ID, Created_At DESC);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Mention') AND name = N'IX_Mention_Content')
    CREATE INDEX IX_Mention_Content ON dbo.Mention (Content_ID);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Mention') AND name = N'IX_Mention_Comment')
    CREATE INDEX IX_Mention_Comment ON dbo.Mention (Comment_ID);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Mention') AND name = N'IX_Mention_Message')
    CREATE INDEX IX_Mention_Message ON dbo.Mention (Message_ID);
GO
