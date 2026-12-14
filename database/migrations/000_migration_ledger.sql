-- 000_migration_ledger.sql
-- Creates the migration history table used by scripts/setup.ps1 and setup.sh.
-- The runner records every applied file with a SHA-256 checksum and refuses to
-- re-apply a file whose contents changed after it was recorded.
-- Idempotent: the table is created only when it does not exist.

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

IF OBJECT_ID(N'dbo.Schema_Migrations', N'U') IS NULL
BEGIN
    CREATE TABLE dbo.Schema_Migrations
    (
        Migration  varchar(200) NOT NULL
            CONSTRAINT PK_Schema_Migrations PRIMARY KEY,
        Checksum   char(64)     NOT NULL,
        Applied_At datetime2(0) NOT NULL
            CONSTRAINT DF_Schema_Migrations_Applied_At DEFAULT SYSUTCDATETIME(),
        Applied_By sysname      NOT NULL
            CONSTRAINT DF_Schema_Migrations_Applied_By DEFAULT SUSER_SNAME()
    );
END
GO
