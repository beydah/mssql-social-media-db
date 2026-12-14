-- 013_widen_narrow_columns.sql
-- Small integer types cap counters and identifiers much earlier than this
-- schema needs:
--   Notification.ID                     smallint -> int  (32,767 rows)
--   AD.Clicks / AD.Conversions          smallint -> int
--   Analytics.Daily_New_Follower_Num    smallint -> int
--   Analytics.Daily_Content_Num         tinyint  -> int
--   Analytics.Daily_Comment_Num         smallint -> int
-- Default constraints depend on these columns and block ALTER COLUMN, so each
-- block drops the default first and recreates it with a readable name.
-- Idempotent: each ALTER runs only while the column still has a narrow type.

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

IF EXISTS (
    SELECT 1
    FROM sys.columns AS c
    JOIN sys.types AS t ON t.user_type_id = c.user_type_id
    WHERE c.object_id = OBJECT_ID(N'dbo.Notification')
      AND c.name = N'ID'
      AND t.name = N'smallint'
)
BEGIN
    IF EXISTS (
        SELECT 1
        FROM sys.foreign_keys
        WHERE referenced_object_id = OBJECT_ID(N'dbo.Notification')
    )
        THROW 50002, 'A foreign key references Notification.ID. Drop and recreate it before widening the column.', 1;

    DECLARE @notification_pk sysname;

    SELECT @notification_pk = name
    FROM sys.key_constraints
    WHERE parent_object_id = OBJECT_ID(N'dbo.Notification')
      AND type = 'PK';

    IF @notification_pk IS NOT NULL
    BEGIN
        DECLARE @drop_notification_pk nvarchar(max) =
            N'ALTER TABLE dbo.Notification DROP CONSTRAINT ' + QUOTENAME(@notification_pk);
        EXEC sp_executesql @drop_notification_pk;
    END

    ALTER TABLE dbo.Notification ALTER COLUMN ID int NOT NULL;

    ALTER TABLE dbo.Notification
        ADD CONSTRAINT PK_Notification PRIMARY KEY CLUSTERED (ID);
END
GO

-- AD.Clicks ---------------------------------------------------------------
DECLARE @df sysname;

SELECT @df = dc.name
FROM sys.default_constraints AS dc
JOIN sys.columns AS c
    ON c.object_id = dc.parent_object_id
   AND c.column_id = dc.parent_column_id
WHERE dc.parent_object_id = OBJECT_ID(N'dbo.AD')
  AND c.name = N'Clicks';

IF @df IS NOT NULL
BEGIN
    DECLARE @drop_df nvarchar(max) =
        N'ALTER TABLE dbo.AD DROP CONSTRAINT ' + QUOTENAME(@df);
    EXEC sp_executesql @drop_df;
END
GO

IF EXISTS (
    SELECT 1
    FROM sys.columns AS c
    JOIN sys.types AS t ON t.user_type_id = c.user_type_id
    WHERE c.object_id = OBJECT_ID(N'dbo.AD')
      AND c.name = N'Clicks'
      AND t.name = N'smallint'
)
BEGIN
    ALTER TABLE dbo.AD ALTER COLUMN Clicks int NOT NULL;
END
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.default_constraints AS dc
    JOIN sys.columns AS c
        ON c.object_id = dc.parent_object_id
       AND c.column_id = dc.parent_column_id
    WHERE dc.parent_object_id = OBJECT_ID(N'dbo.AD')
      AND c.name = N'Clicks'
)
BEGIN
    ALTER TABLE dbo.AD
        ADD CONSTRAINT DF_AD_Clicks DEFAULT (0) FOR Clicks;
END
GO

-- AD.Conversions ----------------------------------------------------------
DECLARE @df sysname;

SELECT @df = dc.name
FROM sys.default_constraints AS dc
JOIN sys.columns AS c
    ON c.object_id = dc.parent_object_id
   AND c.column_id = dc.parent_column_id
WHERE dc.parent_object_id = OBJECT_ID(N'dbo.AD')
  AND c.name = N'Conversions';

IF @df IS NOT NULL
BEGIN
    DECLARE @drop_df_conversions nvarchar(max) =
        N'ALTER TABLE dbo.AD DROP CONSTRAINT ' + QUOTENAME(@df);
    EXEC sp_executesql @drop_df_conversions;
END
GO

IF EXISTS (
    SELECT 1
    FROM sys.columns AS c
    JOIN sys.types AS t ON t.user_type_id = c.user_type_id
    WHERE c.object_id = OBJECT_ID(N'dbo.AD')
      AND c.name = N'Conversions'
      AND t.name = N'smallint'
)
BEGIN
    ALTER TABLE dbo.AD ALTER COLUMN Conversions int NOT NULL;
END
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.default_constraints AS dc
    JOIN sys.columns AS c
        ON c.object_id = dc.parent_object_id
       AND c.column_id = dc.parent_column_id
    WHERE dc.parent_object_id = OBJECT_ID(N'dbo.AD')
      AND c.name = N'Conversions'
)
BEGIN
    ALTER TABLE dbo.AD
        ADD CONSTRAINT DF_AD_Conversions DEFAULT (0) FOR Conversions;
END
GO

-- Analytics.Daily_New_Follower_Num ----------------------------------------
DECLARE @df sysname;

SELECT @df = dc.name
FROM sys.default_constraints AS dc
JOIN sys.columns AS c
    ON c.object_id = dc.parent_object_id
   AND c.column_id = dc.parent_column_id
WHERE dc.parent_object_id = OBJECT_ID(N'dbo.Analytics')
  AND c.name = N'Daily_New_Follower_Num';

IF @df IS NOT NULL
BEGIN
    DECLARE @drop_df_new_followers nvarchar(max) =
        N'ALTER TABLE dbo.Analytics DROP CONSTRAINT ' + QUOTENAME(@df);
    EXEC sp_executesql @drop_df_new_followers;
END
GO

IF EXISTS (
    SELECT 1
    FROM sys.columns AS c
    JOIN sys.types AS t ON t.user_type_id = c.user_type_id
    WHERE c.object_id = OBJECT_ID(N'dbo.Analytics')
      AND c.name = N'Daily_New_Follower_Num'
      AND t.name = N'smallint'
)
BEGIN
    ALTER TABLE dbo.Analytics ALTER COLUMN Daily_New_Follower_Num int NOT NULL;
END
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.default_constraints AS dc
    JOIN sys.columns AS c
        ON c.object_id = dc.parent_object_id
       AND c.column_id = dc.parent_column_id
    WHERE dc.parent_object_id = OBJECT_ID(N'dbo.Analytics')
      AND c.name = N'Daily_New_Follower_Num'
)
BEGIN
    ALTER TABLE dbo.Analytics
        ADD CONSTRAINT DF_Analytics_Daily_New_Follower_Num DEFAULT (0) FOR Daily_New_Follower_Num;
END
GO

-- Analytics.Daily_Content_Num ---------------------------------------------
DECLARE @df sysname;

SELECT @df = dc.name
FROM sys.default_constraints AS dc
JOIN sys.columns AS c
    ON c.object_id = dc.parent_object_id
   AND c.column_id = dc.parent_column_id
WHERE dc.parent_object_id = OBJECT_ID(N'dbo.Analytics')
  AND c.name = N'Daily_Content_Num';

IF @df IS NOT NULL
BEGIN
    DECLARE @drop_df_content nvarchar(max) =
        N'ALTER TABLE dbo.Analytics DROP CONSTRAINT ' + QUOTENAME(@df);
    EXEC sp_executesql @drop_df_content;
END
GO

IF EXISTS (
    SELECT 1
    FROM sys.columns AS c
    JOIN sys.types AS t ON t.user_type_id = c.user_type_id
    WHERE c.object_id = OBJECT_ID(N'dbo.Analytics')
      AND c.name = N'Daily_Content_Num'
      AND t.name = N'tinyint'
)
BEGIN
    ALTER TABLE dbo.Analytics ALTER COLUMN Daily_Content_Num int NOT NULL;
END
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.default_constraints AS dc
    JOIN sys.columns AS c
        ON c.object_id = dc.parent_object_id
       AND c.column_id = dc.parent_column_id
    WHERE dc.parent_object_id = OBJECT_ID(N'dbo.Analytics')
      AND c.name = N'Daily_Content_Num'
)
BEGIN
    ALTER TABLE dbo.Analytics
        ADD CONSTRAINT DF_Analytics_Daily_Content_Num DEFAULT (0) FOR Daily_Content_Num;
END
GO

-- Analytics.Daily_Comment_Num ---------------------------------------------
DECLARE @df sysname;

SELECT @df = dc.name
FROM sys.default_constraints AS dc
JOIN sys.columns AS c
    ON c.object_id = dc.parent_object_id
   AND c.column_id = dc.parent_column_id
WHERE dc.parent_object_id = OBJECT_ID(N'dbo.Analytics')
  AND c.name = N'Daily_Comment_Num';

IF @df IS NOT NULL
BEGIN
    DECLARE @drop_df_comments nvarchar(max) =
        N'ALTER TABLE dbo.Analytics DROP CONSTRAINT ' + QUOTENAME(@df);
    EXEC sp_executesql @drop_df_comments;
END
GO

IF EXISTS (
    SELECT 1
    FROM sys.columns AS c
    JOIN sys.types AS t ON t.user_type_id = c.user_type_id
    WHERE c.object_id = OBJECT_ID(N'dbo.Analytics')
      AND c.name = N'Daily_Comment_Num'
      AND t.name = N'smallint'
)
BEGIN
    ALTER TABLE dbo.Analytics ALTER COLUMN Daily_Comment_Num int NOT NULL;
END
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.default_constraints AS dc
    JOIN sys.columns AS c
        ON c.object_id = dc.parent_object_id
       AND c.column_id = dc.parent_column_id
    WHERE dc.parent_object_id = OBJECT_ID(N'dbo.Analytics')
      AND c.name = N'Daily_Comment_Num'
)
BEGIN
    ALTER TABLE dbo.Analytics
        ADD CONSTRAINT DF_Analytics_Daily_Comment_Num DEFAULT (0) FOR Daily_Comment_Num;
END
GO
