"""Repository 5-file symmetry, uppercase docs naming, and CI contract verification."""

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
        "docs/adr",
        "docs/diagrams",
        "docs/table-descriptions.json",
    ):
        assert not (REPO / obsolete).exists(), f"obsolete path should be removed: {obsolete}"


def test_exact_five_uppercase_docs_five_scripts_and_five_tests() -> None:
    docs_dir = REPO / "docs"
    doc_files = sorted(p for p in docs_dir.iterdir() if p.is_file())
    doc_dirs = sorted(p.name for p in docs_dir.iterdir() if p.is_dir())
    assert doc_dirs == ["assets"], f"docs/ should only have assets/ folder, found {doc_dirs}"
    assert [p.name for p in doc_files] == [
        "ARCHITECTURE.md",
        "CONTRIBUTING.md",
        "README.md",
        "REFERENCE.md",
        "SECURITY.md",
    ], f"unexpected docs/ files: {[p.name for p in doc_files]}"
    for p in doc_files:
        assert p.stem == p.stem.upper(), f"doc filename must be uppercase: {p.name}"

    scripts = sorted(p.name for p in (REPO / "scripts").iterdir() if p.is_file())
    assert len(scripts) == 5, f"expected exact 5 scripts, found {scripts}"

    tests = sorted(p.name for p in (REPO / "tests").glob("test_*.py"))
    assert len(tests) == 5, f"expected exact 5 test suites, found {tests}"


def test_docs_readme_has_top10_sections_and_ci_scripts_intact() -> None:
    readme = (REPO / "docs" / "README.md").read_text(encoding="utf-8")
    assert "./assets/banner.svg" in readme
    assert "```mermaid" in readme
    assert "erDiagram" in readme
    assert "Set up with an AI Agent" in readme

    for rel in (
        "scripts/check_docs.py",
        "scripts/generate_docs.py",
        "scripts/setup.ps1",
        "scripts/setup.sh",
        "scripts/verify.sh",
        ".github/workflows/sql-ci.yml",
    ):
        assert (REPO / rel).exists(), f"missing required script/CI path: {rel}"
