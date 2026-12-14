-- 011_location_natural_key.sql
-- The base schema put single-column unique constraints on Location.Country and
-- Location.Continent. That allows one country per continent and one city per
-- country, which is unusable for real geography.
-- Replace them with a natural key:
--   * one row per city:      (Continent, Country, City) where City is not null
--   * one country-level row: (Continent, Country) where City is null
-- Idempotent: old constraints are dropped only when present and the filtered
-- indexes are created only when missing.

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

DECLARE @drop_sql nvarchar(max) = N'';

SELECT @drop_sql = @drop_sql
    + N'ALTER TABLE dbo.Location DROP CONSTRAINT ' + QUOTENAME(kc.name) + N';'
FROM sys.key_constraints AS kc
JOIN sys.index_columns AS ic
    ON ic.object_id = kc.parent_object_id
   AND ic.index_id = kc.unique_index_id
JOIN sys.columns AS c
    ON c.object_id = ic.object_id
   AND c.column_id = ic.column_id
WHERE kc.parent_object_id = OBJECT_ID(N'dbo.Location')
  AND kc.type = 'UQ'
  AND c.name IN (N'Country', N'Continent');

IF @drop_sql <> N''
    EXEC sp_executesql @drop_sql;
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.Location')
      AND name = N'UQ_Location_Place'
)
BEGIN
    CREATE UNIQUE INDEX UQ_Location_Place
        ON dbo.Location (Continent, Country, City)
        WHERE City IS NOT NULL;
END
GO

IF NOT EXISTS (
    SELECT 1 FROM sys.indexes
    WHERE object_id = OBJECT_ID(N'dbo.Location')
      AND name = N'UQ_Location_Country_Level'
)
BEGIN
    CREATE UNIQUE INDEX UQ_Location_Country_Level
        ON dbo.Location (Continent, Country)
        WHERE City IS NULL;
END
GO
