-- 00_create_database.sql
-- Creates the canonical development database with the collation used by the backups.
-- Safe to run more than once.

IF DB_ID(N'SocialMediaDB') IS NULL
BEGIN
    CREATE DATABASE [SocialMediaDB] COLLATE Turkish_CI_AS;
END
GO

ALTER DATABASE [SocialMediaDB] SET READ_COMMITTED_SNAPSHOT ON;
GO
