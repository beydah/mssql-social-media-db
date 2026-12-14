"""Static tests for SQL migration ordering, headers, and idempotency guards."""

from __future__ import annotations

import re
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
MIGRATIONS_DIR = REPO / "database" / "migrations"


def test_migrations_are_sequential_from_000_to_017() -> None:
    files = sorted(MIGRATIONS_DIR.glob("*.sql"))
    assert len(files) >= 18, f"expected at least 18 migrations (000-017), found {len(files)}"
    prefixes = [int(f.name.split("_", 1)[0]) for f in files]
    assert prefixes == list(range(len(files))), f"non-sequential migration prefixes: {prefixes}"


def test_every_migration_has_ansi_headers_idempotency_and_safe_ddl() -> None:
    guard_re = re.compile(
        r"\b(IF\s+(NOT\s+)?EXISTS|IF\s+OBJECT_ID|IF\s+COL_LENGTH|CREATE\s+OR\s+ALTER)\b",
        re.IGNORECASE,
    )
    for path in sorted(MIGRATIONS_DIR.glob("*.sql")):
        sql = path.read_text(encoding="utf-8")
        upper = sql.upper()
        assert "SET ANSI_NULLS ON" in upper, f"{path.name}: missing SET ANSI_NULLS ON"
        assert "SET QUOTED_IDENTIFIER ON" in upper, f"{path.name}: missing SET QUOTED_IDENTIFIER ON"
        assert guard_re.search(sql), f"{path.name}: missing idempotency guard"
        assert "DROP DATABASE" not in upper, f"{path.name}: forbidden DROP DATABASE"
        assert "TRUNCATE TABLE" not in upper, f"{path.name}: forbidden TRUNCATE TABLE"
