# Changelog

All notable changes to this repository. The format follows
[Keep a Changelog](https://keepachangelog.com/en/1.1.0/) and the project uses
[semantic versioning](https://semver.org/).

## [Unreleased]

## [2.0.0] - 2026-12-14

### Added

- `database/` layout: `schema/`, `seed/`, `migrations/`, `security/`, `tests/` and
  `backups/`, replacing the mixed `DATABASES/`, `MIGRATIONS/` and `DOCUMENTS/` folders.
- Migration ledger (`dbo.Schema_Migrations`) with SHA-256 checksums and drift detection.
- `scripts/setup.ps1` and `scripts/setup.sh` build and upgrade the database.
- `scripts/verify.ps1` and `scripts/verify.sh` run the smoke test and print a summary.
- `database/tests/smoke_test.sql` covers schema size, seed data, the ledger and every
  repair from migrations `007`-`013`.
- `database/security/roles.sql` adds `smdb_reader`, `smdb_writer` and `smdb_executor`.
- Migrations `009`-`013`:
  - rename four misspelled columns and the algorithm type value
  - store `Customer.Phone` as `varchar(20)` with a format check
  - replace over-strict location keys with natural keys
  - remove card data and add `AD.Payment_Token`
  - widen `Notification.ID`, ad counters and analytics counters to `int`
- `docs/architecture.md`, `docs/operations.md`, `docs/migrations.md`, `docs/README.md`
  and three ADRs.
- `CONTRIBUTING.md`, `CHANGELOG.md`, `.editorconfig` and a GitHub Actions SQL CI
  workflow.
- `.github/PULL_REQUEST_TEMPLATE.md`.

### Changed

- `README.md` rewritten for the new layout, migration sequence and security roles.
- Installation, usage and feature docs updated for the new paths and the repaired schema.
- Backup files renamed to lowercase, descriptive names under `database/backups/`.
- The schema reference and ERD regenerated after migrations `000`-`013`.
- Manual setup now points at `database/schema/`, `database/seed/` and
  `database/migrations/`.

### Fixed

- `Create_User` now writes `User_Logs.Login_Location_ID`, runs in a transaction and
  rethrows errors instead of returning success after a failed insert.
- `Report_Type.Deadline_Duration` default is a valid `04:00:00` instead of `96:00:00`.
- `Customer.Phone` no longer overflows 10-digit mobile numbers.
- `Location` no longer allows only one country per continent and one city per country.
- `Notification.ID` and the ad/analytics counters no longer cap out at small integer
  limits.
- Identifier typos no longer confuse ORM scaffolding and ad-hoc queries.

### Removed

- Four `AD.Card_*` columns, replaced by `AD.Payment_Token`.
- The old `DATABASES/`, `DOCUMENTS/`, `DIAGRAMS/` and `MIGRATIONS/` paths after the move.

## [1.0.0] - 2026-12-13

### Added

- Docker Compose setup for SQL Server 2022 with a healthcheck.
- SQL source extracted from the original backups.
- Mermaid ERD and a generated database reference.
- Migrations `001`-`008` for bookmarks, stories, polls, mentions, media variants,
  indexes, `Create_User` and the report deadline default.
