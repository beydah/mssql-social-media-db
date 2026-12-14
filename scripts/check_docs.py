#!/usr/bin/env python3
"""Check relative links in the repository's Markdown files.

Usage:
    python scripts/check_docs.py

Exits with status 1 when a relative link points at a missing file. External URLs,
mail links and pure anchors are ignored. Anchors inside a local link are not
resolved; only the target file is checked.
"""

from __future__ import annotations

import re
import sys
from pathlib import Path
from urllib.parse import unquote

ROOT = Path(__file__).resolve().parent.parent
SKIP_DIRS = {".git", "node_modules", "bin", "obj", ".venv", "venv"}
LINK_RE = re.compile(r"!?\[[^\]]*\]\(([^)]+)\)")
HREF_RE = re.compile(r"""href=["']([^"']+)["']""", re.IGNORECASE)
SKIP_SCHEMES = ("http://", "https://", "mailto:", "tel:", "data:", "#")


def markdown_files() -> list[Path]:
    return [
        path
        for path in ROOT.rglob("*.md")
        if not any(part in SKIP_DIRS for part in path.relative_to(ROOT).parts)
    ]


def clean_target(raw: str) -> str:
    target = raw.strip()
    if target.startswith("<") and target.endswith(">"):
        target = target[1:-1]
    # Drop an optional Markdown title: (path "title")
    if " " in target and not target.startswith("http"):
        target = target.split(" ", 1)[0]
    return target.split("#", 1)[0]


def check_file(path: Path) -> list[str]:
    problems: list[str] = []
    text = path.read_text(encoding="utf-8")
    for regex in (LINK_RE, HREF_RE):
        for match in regex.finditer(text):
            raw = match.group(1).strip()
            if not raw or raw.lower().startswith(SKIP_SCHEMES):
                continue
            target = clean_target(raw)
            if not target:
                continue
            target = unquote(target)
            if target.startswith("/") or re.match(r"^[A-Za-z]:[\\/]", target):
                problems.append(f"{path.relative_to(ROOT)}: absolute link not portable: {raw}")
                continue
            resolved = (path.parent / target).resolve()
            if not resolved.exists():
                problems.append(f"{path.relative_to(ROOT)}: missing target: {raw}")
    return problems


def main() -> int:
    problems: list[str] = []
    files = markdown_files()
    for path in files:
        problems.extend(check_file(path))

    if problems:
        print(f"Broken links in {len(problems)} place(s):")
        for problem in problems:
            print(f"  - {problem}")
        return 1

    print(f"Checked {len(files)} Markdown files: no broken relative links.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
