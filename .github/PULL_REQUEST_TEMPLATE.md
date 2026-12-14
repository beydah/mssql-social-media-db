## What changed

<!-- One or two sentences. Link the issue if there is one. -->

## Why

<!-- The problem this solves. -->

## Type

- [ ] Schema migration
- [ ] Documentation
- [ ] Tooling or scripts
- [ ] Bug fix
- [ ] Other

## Test evidence

- [ ] `./scripts/setup.ps1` or `./scripts/setup.sh` on a clean volume
- [ ] Second setup run is a no-op
- [ ] `./scripts/verify.ps1` or `./scripts/verify.sh` passes
- [ ] `python3 scripts/check_docs.py` passes
- [ ] New smoke test assertion added (schema changes)

## Checklist

- [ ] The migration is new and numbered; no applied file was edited.
- [ ] Destructive changes have a data-safety guard.
- [ ] `docs/database-reference.md`, the ERD and `docs/features.md` are updated.
- [ ] `CHANGELOG.md` has an entry.
- [ ] No secrets, `.env` or backups are included.
