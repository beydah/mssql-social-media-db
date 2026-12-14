-- 04_seed_reference.sql
-- Minimal reference rows so the schema is usable out of the box.
-- Without Language ID 1, dbo.Create_User fails on the Settings foreign key;
-- Location ID 1 is required when the procedure is called with a location.
-- Idempotent: existing rows are kept.

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO
SET NOCOUNT ON;
GO

SET IDENTITY_INSERT dbo.Language ON;
IF NOT EXISTS (SELECT 1 FROM dbo.Language WHERE ID = 1)
    INSERT dbo.Language (ID, Name, Direction, Population, Creation_Date)
    VALUES (1, 'English', 0, 1450000000, GETDATE());
IF NOT EXISTS (SELECT 1 FROM dbo.Language WHERE ID = 2)
    INSERT dbo.Language (ID, Name, Direction, Population, Creation_Date)
    VALUES (2, 'Turkish', 0, 90000000, GETDATE());
SET IDENTITY_INSERT dbo.Language OFF;
GO

SET IDENTITY_INSERT dbo.Location ON;
IF NOT EXISTS (SELECT 1 FROM dbo.Location WHERE ID = 1)
    INSERT dbo.Location (ID, Continent, Country, City, GMT_Difference)
    VALUES (1, 'Europe', 'Turkey', 'Istanbul', 3);
SET IDENTITY_INSERT dbo.Location OFF;
GO

SET IDENTITY_INSERT dbo.Hashtag_Category ON;
IF NOT EXISTS (SELECT 1 FROM dbo.Hashtag_Category WHERE ID = 1)
    INSERT dbo.Hashtag_Category (ID, Name, Popularity_Score, isLimited, Limit_Age)
    VALUES (1, 'General', 0, 0, NULL);
SET IDENTITY_INSERT dbo.Hashtag_Category OFF;
GO

SET IDENTITY_INSERT dbo.Report_Type ON;
IF NOT EXISTS (SELECT 1 FROM dbo.Report_Type WHERE ID = 1)
    INSERT dbo.Report_Type (ID, Category_Name, Name, Importance_Score, Deadline_Duration)
    VALUES (1, 'General', 'Spam', 50, '04:00:00');
SET IDENTITY_INSERT dbo.Report_Type OFF;
GO

SET IDENTITY_INSERT dbo.Blocking_Reason ON;
IF NOT EXISTS (SELECT 1 FROM dbo.Blocking_Reason WHERE ID = 1)
    INSERT dbo.Blocking_Reason (ID, Category, Name, Description, Usage_Frequency)
    VALUES (1, 'General', 'Spam', 'Unwanted or repetitive messages', 1);
SET IDENTITY_INSERT dbo.Blocking_Reason OFF;
GO
