-- 012_payment_token.sql
-- Card data does not belong in this schema. The four Card_* columns would put
-- the database in PCI scope, Card_CVC is a tinyint (it cannot even hold a real
-- CVC) and Card_Number is an int (it truncates a PAN).
-- Add a provider token instead and remove the card columns.
-- Safety: if any card column still contains data, stop and ask for a migration
-- to the payment provider rather than destroying it.
-- Idempotent: columns are added and dropped only when present.

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

IF COL_LENGTH(N'dbo.AD', N'Card_Number') IS NOT NULL
BEGIN
    DECLARE @has_card_data bit = 0;

    EXEC sp_executesql
        N'SELECT @has = CASE WHEN EXISTS (
              SELECT 1 FROM dbo.AD
              WHERE Card_Number IS NOT NULL
                 OR Card_Expiration_Date IS NOT NULL
                 OR Card_Fullname IS NOT NULL
                 OR Card_CVC IS NOT NULL
          ) THEN 1 ELSE 0 END',
        N'@has bit OUTPUT',
        @has = @has_card_data OUTPUT;

    IF @has_card_data = 1
        THROW 50001, 'AD still contains card data. Move it to a payment provider token before applying 012_payment_token.sql.', 1;
END
GO

IF COL_LENGTH(N'dbo.AD', N'Payment_Token') IS NULL
BEGIN
    ALTER TABLE dbo.AD ADD Payment_Token varchar(100) NULL;
END
GO

DECLARE @drop_defaults nvarchar(max) = N'';

SELECT @drop_defaults = @drop_defaults
    + N'ALTER TABLE dbo.AD DROP CONSTRAINT ' + QUOTENAME(dc.name) + N';'
FROM sys.default_constraints AS dc
JOIN sys.columns AS c
    ON c.object_id = dc.parent_object_id
   AND c.column_id = dc.parent_column_id
WHERE dc.parent_object_id = OBJECT_ID(N'dbo.AD')
  AND c.name IN (N'Card_Number', N'Card_Expiration_Date', N'Card_Fullname', N'Card_CVC');

IF @drop_defaults <> N''
    EXEC sp_executesql @drop_defaults;
GO

IF COL_LENGTH(N'dbo.AD', N'Card_Number') IS NOT NULL
    ALTER TABLE dbo.AD DROP COLUMN Card_Number;
GO

IF COL_LENGTH(N'dbo.AD', N'Card_Expiration_Date') IS NOT NULL
    ALTER TABLE dbo.AD DROP COLUMN Card_Expiration_Date;
GO

IF COL_LENGTH(N'dbo.AD', N'Card_Fullname') IS NOT NULL
    ALTER TABLE dbo.AD DROP COLUMN Card_Fullname;
GO

IF COL_LENGTH(N'dbo.AD', N'Card_CVC') IS NOT NULL
    ALTER TABLE dbo.AD DROP COLUMN Card_CVC;
GO
