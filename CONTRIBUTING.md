# Contributing

Thanks for improving the schema. This repository is a data layer, so changes are judged
by correctness, reversibility and reproducibility, not only by whether the SQL runs once.

## Before you start

- Read [CODE_OF_CONDUCT.md](CODE_OF_CONDUCT.md).
- Read [docs/migrations.md](docs/migrations.md) if you plan to change the schema.
- Check open issues and pull requests to avoid duplicate work.

## Local setup

```powershell
git clone https://github.com/beydah/mssql-social-media-db.git
cd mssql-social-media-db
./scripts/setup.ps1
./scripts/verify.ps1
```

```bash
git clone https://github.com/beydah/mssql-social-media-db.git
cd mssql-social-media-db
./scripts/setup.sh
./scripts/verify.sh
```

The setup script creates `.env`; never commit it.

## Making a change

### Schema change

1. Add a new file: `database/migrations/NNN_short_description.sql`.
2. Make it idempotent and forward-only. Guard every `CREATE`, `ALTER` and `DROP`.
3. Add a data-safety guard before any destructive change.
4. Update `database/tests/smoke_test.sql` with an assertion for the new state.
5. Run a clean build and an upgrade build:

   ```bash
   docker compose down -v
   ./scripts/setup.sh
   ./scripts/setup.sh          # second run must be a no-op
   ./scripts/verify.sh
   ```

6. Regenerate the reference and ERD, then update any prose that describes the change:

   ```bash
   python scripts/generate_docs.py
   python scripts/check_docs.py
   ```

### Documentation change

- Keep commands copy-pasteable.
- Show PowerShell and Bash when they differ.
- Use relative links so the docs work on GitHub and locally.
- Do not claim a feature that the schema does not have.

### Bug report

Use the issue template and include:

- What you ran and what you expected.
- The exact error message.
- `docker compose ps` and the relevant `docker compose logs sqlserver` lines.
- The output of `./scripts/verify.ps1` or `.sh`, with secrets removed.

## Tests

The smoke test is the contract:

```bash
./scripts/verify.sh
```

It checks table counts, seed data, the migration ledger and every repair from migrations
`007`-`013`. A pull request that changes the schema must keep it passing. Do not weaken an
assertion to make a change pass; update it deliberately when the expected state changes.

## Commit messages

Use a short imperative subject with a type prefix:

```text
feat: add bookmark collections
fix: guard payment token migration
docs: explain the migration ledger
chore: bump SQL Server image
```

Keep the body focused on **why**, not a file-by-file list. One logical change per commit.

## Pull request checklist

- [ ] The change is a new migration, not an edit to an applied one.
- [ ] `./scripts/setup.ps1` (or `.sh`) succeeds on a clean volume.
- [ ] The second setup run is a no-op.
- [ ] `./scripts/verify.ps1` (or `.sh`) passes.
- [ ] `database/tests/smoke_test.sql` covers the new state.
- [ ] `docs/database-reference.md`, the ERD and `docs/features.md` are updated.
- [ ] `CHANGELOG.md` has an entry under `Unreleased`.
- [ ] No `.env`, password, backup or generated container file is committed.

## Security

Do not open a public issue for a vulnerability. Follow [SECURITY.md](SECURITY.md).
