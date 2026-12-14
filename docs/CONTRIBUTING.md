# Contributing & Changelog

Pull requests for migrations, stored procedures, query optimizations, tests, and documentation are welcome.

## Schema Change Checklist

1. Never edit an already-applied migration (`000`–`017`); create the next numbered file (`018_description.sql`).
2. Start every SQL script with `SET ANSI_NULLS ON;` and `SET QUOTED_IDENTIFIER ON;`, and guard every DDL change for full idempotency.
3. Add assertions to `database/tests/smoke_test.sql` (rolling back behavioral writes inside transactions) and update `TABLE_DESCRIPTIONS` in `scripts/generate_docs.py` if adding a table.
4. Run the complete verification workflow before opening a PR:

```bash
./scripts/setup.sh                 # or ./scripts/setup.ps1
./scripts/verify.sh                # or ./scripts/setup.ps1 -VerifyOnly
python scripts/generate_docs.py    # updates docs/REFERENCE.md (tables + Mermaid ERD)
python scripts/check_docs.py       # verifies zero broken relative Markdown links
python -m pytest -v                # runs all 5 static verification suites
```

---

## Changelog

### v2.0.0 — 2026-12-14
- **Schema Modernization (`014`–`017`):**
  - `014`: Soft deletes (`Deleted_At`), `Updated_At`, `Row_Version` optimistic concurrency, and 4 filtered active-row indexes on `Customer`, `Content`, `Comment`, `Message`.
  - `015`: Renamed/widened `Customer.Password_Hash varchar(255)` + Dynamic Data Masking on `Email`, `Phone`, and `IP_Address` (`DENY UNMASK TO smdb_reader`).
  - `016`: Added 5 read views (`vw_Active_Feed`, `vw_User_Profile_Summary`, `vw_Trending_Hashtags`, `vw_Moderation_Queue`, `vw_Unread_Notifications`) and 5 transactional stored procedures (`sp_Get_Home_Feed`, `sp_Toggle_Like`, `sp_Toggle_Follow`, `sp_Send_Direct_Message`, `sp_Soft_Delete_Content`).
  - `017`: Added `dbo.User_Timeline` hybrid fan-out feed table (36th domain table) and `ISJSON()`-validated `Metadata_JSON` / `Payload_JSON` columns.
- **Verification & Tooling:** Expanded `database/tests/smoke_test.sql` with live behavioral tests, consolidated `scripts/` to 5 scripts, and added 5 zero-Docker Python static `pytest` suites under `tests/`.
- **Docs & Repo Hygiene:** Removed corrupt `basic-media.bak` (3.1 MB), `.github/ISSUE_TEMPLATE`, `.github/PULL_REQUEST_TEMPLATE.md`, `docs/adr/`, and `docs/diagrams/`; standardized `docs/` to 5 uppercase guides (`README.md`, `ARCHITECTURE.md`, `REFERENCE.md`, `SECURITY.md`, `CONTRIBUTING.md`) + matte carbon `assets/`.

### v1.0.0 — 2026-12-13
- Initial Docker Compose SQL Server 2022 stack, 25-table extracted SQL schema, 560 demo customers, SHA-256 checksum migration ledger (`000`–`013`), Mermaid ERDs, and `SQL CI` workflow.
