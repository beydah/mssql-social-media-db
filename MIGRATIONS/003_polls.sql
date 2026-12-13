-- 003_polls.sql
-- Polls attached to a post, their options and one vote per user per option.
-- Idempotent: safe to run more than once.

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.Poll', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Poll
    (
        ID                 INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Poll PRIMARY KEY,
        Content_ID         INT               NULL,
        User_ID            INT               NOT NULL,
        Question           VARCHAR(300)      NOT NULL,
        Is_Multiple_Choice BIT               NOT NULL CONSTRAINT DF_Poll_Is_Multiple_Choice DEFAULT (0),
        Ends_At            SMALLDATETIME     NULL,
        Created_At         SMALLDATETIME     NOT NULL CONSTRAINT DF_Poll_Created_At DEFAULT (GETDATE()),
        CONSTRAINT FK_Poll_Content FOREIGN KEY (Content_ID) REFERENCES dbo.Content (ID),
        CONSTRAINT FK_Poll_Customer FOREIGN KEY (User_ID) REFERENCES dbo.Customer (ID),
        CONSTRAINT CK_Poll_Ends CHECK (Ends_At IS NULL OR Ends_At > Created_At)
    );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Poll') AND name = N'UX_Poll_Content')
    CREATE UNIQUE INDEX UX_Poll_Content ON dbo.Poll (Content_ID) WHERE Content_ID IS NOT NULL;
GO

IF OBJECT_ID(N'dbo.Poll_Option', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Poll_Option
    (
        ID           INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Poll_Option PRIMARY KEY,
        Poll_ID      INT               NOT NULL,
        Option_Text  VARCHAR(150)      NOT NULL,
        Display_Order TINYINT          NOT NULL CONSTRAINT DF_Poll_Option_Display_Order DEFAULT (0),
        Vote_Count   INT               NOT NULL CONSTRAINT DF_Poll_Option_Vote_Count DEFAULT (0),
        CONSTRAINT FK_Poll_Option_Poll FOREIGN KEY (Poll_ID) REFERENCES dbo.Poll (ID),
        CONSTRAINT UQ_Poll_Option_Text UNIQUE (Poll_ID, Option_Text)
    );
END
GO

IF OBJECT_ID(N'dbo.Poll_Vote', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Poll_Vote
    (
        ID         INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Poll_Vote PRIMARY KEY,
        Poll_ID    INT               NOT NULL,
        Option_ID  INT               NOT NULL,
        User_ID    INT               NOT NULL,
        Created_At SMALLDATETIME     NOT NULL CONSTRAINT DF_Poll_Vote_Created_At DEFAULT (GETDATE()),
        CONSTRAINT FK_Poll_Vote_Poll FOREIGN KEY (Poll_ID) REFERENCES dbo.Poll (ID),
        CONSTRAINT FK_Poll_Vote_Option FOREIGN KEY (Option_ID) REFERENCES dbo.Poll_Option (ID),
        CONSTRAINT FK_Poll_Vote_Customer FOREIGN KEY (User_ID) REFERENCES dbo.Customer (ID),
        CONSTRAINT UQ_Poll_Vote_Option_User UNIQUE (Option_ID, User_ID)
    );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Poll_Option') AND name = N'IX_Poll_Option_Poll_Order')
    CREATE INDEX IX_Poll_Option_Poll_Order ON dbo.Poll_Option (Poll_ID, Display_Order);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Poll_Vote') AND name = N'IX_Poll_Vote_Poll_User')
    CREATE INDEX IX_Poll_Vote_Poll_User ON dbo.Poll_Vote (Poll_ID, User_ID);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Poll') AND name = N'IX_Poll_User')
    CREATE INDEX IX_Poll_User ON dbo.Poll (User_ID, Created_At DESC);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Poll_Vote') AND name = N'IX_Poll_Vote_User')
    CREATE INDEX IX_Poll_Vote_User ON dbo.Poll_Vote (User_ID, Created_At DESC);
GO
