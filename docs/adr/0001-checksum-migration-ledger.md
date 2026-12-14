# 0001 - Checksum-based migration ledger

- **Status:** Accepted
- **Date:** 2026-12-14

## Context

The repository ships SQL files that are applied by a shell or PowerShell script. Without
a history table, a second run cannot tell which files already ran, and an edited file can
silently leave two environments in different states. A full migration framework
(EF Core, Flyway, Liquibase) would add a runtime dependency to a data-layer starter kit.

## Decision

Create `dbo.Schema_Migrations` in `000_migration_ledger.sql` and let the setup scripts:

- Apply files in name order.
- Record the file name and a SHA-256 checksum after a successful run.
- Skip a file when the name is recorded and the checksum matches.
- Stop with an error when the name is recorded and the checksum differs.

## Consequences

- The ledger is portable: it needs only SQL Server and the setup scripts.
- An applied migration cannot be edited. Corrections require a new file, which keeps
  production history honest.
- The scripts must compute SHA-256. PowerShell uses `Get-FileHash`, Bash uses
  `sha256sum` or `shasum`.
- The ledger is infrastructure, not a domain table. Applications may read it and must not
  write it; `smdb_writer` is denied writes.
- Adopting a full framework later means importing the ledger rows or baselining the
  schema. The file names and order map directly to a framework's version table.
