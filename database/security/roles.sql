-- Database roles for application access.
-- Roles are database principals; create a login and a user first, then add the
-- user to one of these roles. Example (run as a sysadmin, replace the password):
--
--   CREATE LOGIN social_app WITH PASSWORD = '<strong-password>';
--   USE SocialMediaDB;
--   CREATE USER social_app FOR LOGIN social_app;
--   ALTER ROLE smdb_writer ADD MEMBER social_app;
--   ALTER ROLE smdb_executor ADD MEMBER social_app;
--
-- Idempotent: roles are created only when missing and grants are repeatable.

SET ANSI_NULLS ON;
GO
SET QUOTED_IDENTIFIER ON;
GO

IF DATABASE_PRINCIPAL_ID(N'smdb_reader') IS NULL
    CREATE ROLE smdb_reader;
GO

IF DATABASE_PRINCIPAL_ID(N'smdb_writer') IS NULL
    CREATE ROLE smdb_writer;
GO

IF DATABASE_PRINCIPAL_ID(N'smdb_executor') IS NULL
    CREATE ROLE smdb_executor;
GO

GRANT SELECT ON SCHEMA::dbo TO smdb_reader;
GO

-- Enforce Dynamic Data Masking (Email, Phone, IP_Address) for read-only analysts.
DENY UNMASK TO smdb_reader;
GO

GRANT SELECT, INSERT, UPDATE, DELETE ON SCHEMA::dbo TO smdb_writer;
GO

GRANT EXECUTE ON SCHEMA::dbo TO smdb_executor;
GO

-- Migration history is infrastructure: applications may read it, never write it.
DENY INSERT, UPDATE, DELETE ON dbo.Schema_Migrations TO smdb_writer;
GO
