-- 002_stories.sql
-- Ephemeral stories plus per-viewer seen state.
-- Idempotent: safe to run more than once.

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.Story', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Story
    (
        ID               INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Story PRIMARY KEY,
        User_ID          INT               NOT NULL,
        Media_URL        VARCHAR(500)      NOT NULL,
        Thumbnail_URL    VARCHAR(500)      NULL,
        Caption          VARCHAR(500)      NULL,
        Duration_Seconds TINYINT           NULL,
        Expires_At       SMALLDATETIME     NOT NULL,
        Is_Archived      BIT               NOT NULL CONSTRAINT DF_Story_Is_Archived DEFAULT (0),
        Created_At       SMALLDATETIME     NOT NULL CONSTRAINT DF_Story_Created_At DEFAULT (GETDATE()),
        CONSTRAINT FK_Story_Customer FOREIGN KEY (User_ID) REFERENCES dbo.Customer (ID),
        CONSTRAINT CK_Story_Expiry CHECK (Expires_At > Created_At),
        CONSTRAINT CK_Story_Duration CHECK (Duration_Seconds IS NULL OR Duration_Seconds BETWEEN 1 AND 60)
    );
END
GO

IF OBJECT_ID(N'dbo.Story_View', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Story_View
    (
        ID        INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Story_View PRIMARY KEY,
        Story_ID  INT               NOT NULL,
        Viewer_ID INT               NOT NULL,
        Viewed_At SMALLDATETIME     NOT NULL CONSTRAINT DF_Story_View_Viewed_At DEFAULT (GETDATE()),
        CONSTRAINT FK_Story_View_Story FOREIGN KEY (Story_ID) REFERENCES dbo.Story (ID),
        CONSTRAINT FK_Story_View_Customer FOREIGN KEY (Viewer_ID) REFERENCES dbo.Customer (ID),
        CONSTRAINT UQ_Story_View_Story_Viewer UNIQUE (Story_ID, Viewer_ID)
    );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Story') AND name = N'IX_Story_User_Expiry')
    CREATE INDEX IX_Story_User_Expiry ON dbo.Story (User_ID, Expires_At DESC) INCLUDE (Is_Archived);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Story_View') AND name = N'IX_Story_View_Viewer')
    CREATE INDEX IX_Story_View_Viewer ON dbo.Story_View (Viewer_ID, Viewed_At DESC);
GO
