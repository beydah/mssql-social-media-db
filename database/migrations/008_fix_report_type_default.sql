-- 008_fix_report_type_default.sql
-- Report_Type.Deadline_Duration is a time column, but its original default was
-- '96:00:00'. time cannot represent more than 23:59:59, so every insert that
-- omitted the column failed with a conversion error. Replace the default with a
-- valid four-hour moderation SLA.
-- Idempotent: drops only the existing default and re-adds a named one.

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

DECLARE @defaultName sysname;

SELECT @defaultName = dc.name
FROM sys.default_constraints AS dc
JOIN sys.columns AS c
    ON c.object_id = dc.parent_object_id
   AND c.column_id = dc.parent_column_id
WHERE dc.parent_object_id = OBJECT_ID(N'dbo.Report_Type')
  AND c.name = N'Deadline_Duration';

IF @defaultName IS NOT NULL
BEGIN
    DECLARE @sql nvarchar(max) = N'ALTER TABLE dbo.Report_Type DROP CONSTRAINT ' + QUOTENAME(@defaultName);
    EXEC sp_executesql @sql;
END
GO

IF NOT EXISTS (
    SELECT 1
    FROM sys.default_constraints AS dc
    JOIN sys.columns AS c
        ON c.object_id = dc.parent_object_id
       AND c.column_id = dc.parent_column_id
    WHERE dc.parent_object_id = OBJECT_ID(N'dbo.Report_Type')
      AND c.name = N'Deadline_Duration'
)
BEGIN
    ALTER TABLE dbo.Report_Type
        ADD CONSTRAINT DF_Report_Type_Deadline_Duration DEFAULT ('04:00:00') FOR Deadline_Duration;
END
GO
