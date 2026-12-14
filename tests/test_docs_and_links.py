"""Documentation link integrity, table descriptions, and visual asset tests."""

from __future__ import annotations

import json
import xml.etree.ElementTree as ET
from pathlib import Path

from scripts.check_docs import check_file, markdown_files

REPO = Path(__file__).resolve().parents[1]


def test_zero_broken_relative_markdown_links() -> None:
    problems: list[str] = []
    for md in markdown_files():
        problems.extend(check_file(md))
    assert problems == [], f"broken markdown links found: {problems}"


def test_table_descriptions_cover_all_36_domain_tables() -> None:
    data = json.loads((REPO / "docs" / "table-descriptions.json").read_text(encoding="utf-8"))
    assert len(data) == 36, f"expected 36 table descriptions, found {len(data)}"
    assert "User_Timeline" in data
    for tbl, desc in data.items():
        assert isinstance(desc, str) and len(desc.strip()) >= 8, f"missing description for {tbl}"


def test_matte_carbon_banner_and_social_preview_assets_valid() -> None:
    banner = REPO / "docs" / "assets" / "banner.svg"
    social = REPO / "docs" / "assets" / "social-preview.png"
    assert banner.exists() and social.exists()
    root = ET.parse(banner).getroot()
    assert root.tag.endswith("svg")
    assert social.read_bytes().startswith(b"\x89PNG\r\n\x1a\n")
