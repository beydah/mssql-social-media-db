"""Security hygiene tests for roles, DDM protection, .gitignore, and zero leaked secrets."""

from __future__ import annotations

import re
from pathlib import Path

REPO = Path(__file__).resolve().parents[1]

SECRET_PATTERNS = (
    ("OpenAI key", re.compile(r"\bsk-[A-Za-z0-9_-]{20,}\b")),
    ("GitHub token", re.compile(r"\b(?:ghp|gho|ghu|ghs)_[A-Za-z0-9]{20,}\b|\bgithub_pat_[A-Za-z0-9_]{20,}\b")),
    ("AWS key", re.compile(r"\bAKIA[0-9A-Z]{16}\b")),
    ("Private key block", re.compile(r"-----BEGIN [A-Z ]*PRIVATE KEY-----")),
)


def test_security_roles_deny_unmask_and_protect_migration_ledger() -> None:
    roles_sql = (REPO / "database" / "security" / "roles.sql").read_text(encoding="utf-8")
    assert "CREATE ROLE smdb_reader" in roles_sql
    assert "CREATE ROLE smdb_writer" in roles_sql
    assert "CREATE ROLE smdb_executor" in roles_sql
    assert "DENY UNMASK TO smdb_reader" in roles_sql
    assert "DENY INSERT, UPDATE, DELETE ON dbo.Schema_Migrations TO smdb_writer" in roles_sql


def test_gitignore_excludes_env_and_no_secrets_in_tracked_text_files() -> None:
    gitignore = (REPO / ".gitignore").read_text(encoding="utf-8").splitlines()
    assert ".env" in [line.strip() for line in gitignore]

    scan_exts = {".sql", ".py", ".md", ".yml", ".yaml", ".ps1", ".sh", ".json"}
    for path in REPO.rglob("*"):
        if not path.is_file() or path.suffix.lower() not in scan_exts:
            continue
        if ".git" in path.parts or "__pycache__" in path.parts:
            continue
        if path.name == ".env":
            continue
        text = path.read_text(encoding="utf-8", errors="ignore")
        for label, pattern in SECRET_PATTERNS:
            assert not pattern.search(text), f"{path.relative_to(REPO)}: potential secret ({label})"
