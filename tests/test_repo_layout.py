"""Repository layout cleanliness and SQL CI contract verification tests."""

from __future__ import annotations

from pathlib import Path

REPO = Path(__file__).resolve().parents[1]


def test_clean_root_and_no_stale_github_templates() -> None:
    for obsolete in (
        "README.md",
        "CONTRIBUTING.md",
        "CHANGELOG.md",
        "SECURITY.md",
        "CODE_OF_CONDUCT.md",
        ".github/ISSUE_TEMPLATE",
        ".github/PULL_REQUEST_TEMPLATE.md",
    ):
        assert not (REPO / obsolete).exists(), f"obsolete path should be moved/removed: {obsolete}"


def test_docs_readme_has_top10_sections_and_ci_paths_intact() -> None:
    readme = (REPO / "docs" / "README.md").read_text(encoding="utf-8")
    assert "./assets/banner.svg" in readme
    assert "```mermaid" in readme
    assert "erDiagram" in readme
    assert "Set up with an AI Agent" in readme

    ci_required = [
        "scripts/check_docs.py",
        "scripts/generate_docs.py",
        "scripts/setup.sh",
        "scripts/verify.sh",
        "docs/database-reference.md",
        "docs/diagrams/erd.md",
        "docs/diagrams/erd-overview.md",
        ".github/workflows/sql-ci.yml",
    ]
    for rel in ci_required:
        assert (REPO / rel).exists(), f"missing SQL CI required path: {rel}"

    assert len(list((REPO / "tests").glob("test_*.py"))) == 5
