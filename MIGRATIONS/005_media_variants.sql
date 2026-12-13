-- 005_media_variants.sql
-- Media assets and their generated variants (thumbnail, small, medium, large, original).
-- Content rows keep a single Content_URL for backward compatibility; new uploads should
-- write one Media row and one Media_Variant row per rendition.
-- Idempotent: safe to run more than once.

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.Media', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Media
    (
        ID               INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Media PRIMARY KEY,
        Content_ID       INT               NULL,
        Message_ID       INT               NULL,
        Media_Type       VARCHAR(20)       NOT NULL,
        Storage_Key      VARCHAR(500)      NOT NULL,
        Original_URL     VARCHAR(500)      NULL,
        Mime_Type        VARCHAR(100)      NULL,
        Width            SMALLINT          NULL,
        Height           SMALLINT          NULL,
        Duration_Seconds INT               NULL,
        File_Size_KB     BIGINT            NULL,
        Checksum         CHAR(64)           NULL,
        Created_At       SMALLDATETIME     NOT NULL CONSTRAINT DF_Media_Created_At DEFAULT (GETDATE()),
        CONSTRAINT FK_Media_Content FOREIGN KEY (Content_ID) REFERENCES dbo.Content (ID),
        CONSTRAINT FK_Media_Message FOREIGN KEY (Message_ID) REFERENCES dbo.Message (ID),
        CONSTRAINT CK_Media_Type CHECK (Media_Type IN ('image', 'video', 'audio', 'document')),
        CONSTRAINT CK_Media_Owner CHECK (Content_ID IS NOT NULL OR Message_ID IS NOT NULL)
    );
END
GO

IF OBJECT_ID(N'dbo.Media_Variant', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Media_Variant
    (
        ID           INT IDENTITY(1,1) NOT NULL CONSTRAINT PK_Media_Variant PRIMARY KEY,
        Media_ID     INT               NOT NULL,
        Variant      VARCHAR(30)       NOT NULL,
        Format       VARCHAR(10)       NOT NULL,
        URL          VARCHAR(500)      NOT NULL,
        Width        SMALLINT          NULL,
        Height       SMALLINT          NULL,
        Bitrate_KBPS INT               NULL,
        File_Size_KB BIGINT            NULL,
        CONSTRAINT FK_Media_Variant_Media FOREIGN KEY (Media_ID) REFERENCES dbo.Media (ID),
        CONSTRAINT UQ_Media_Variant UNIQUE (Media_ID, Variant, Format)
    );
END
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Media') AND name = N'IX_Media_Content')
    CREATE INDEX IX_Media_Content ON dbo.Media (Content_ID);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Media') AND name = N'IX_Media_Message')
    CREATE INDEX IX_Media_Message ON dbo.Media (Message_ID);
GO

IF NOT EXISTS (SELECT 1 FROM sys.indexes WHERE object_id = OBJECT_ID(N'dbo.Media') AND name = N'IX_Media_Checksum')
    CREATE INDEX IX_Media_Checksum ON dbo.Media (Checksum);
GO
