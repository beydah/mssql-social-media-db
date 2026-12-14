#!/usr/bin/env python3
"""Regenerate docs/REFERENCE.md (tables, indexes, FKs, and full Mermaid ERDs) from SQL Server.

Usage:
    python scripts/generate_docs.py
"""

from __future__ import annotations

import re
import subprocess
import sys
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DOCS = ROOT / "docs"
SQLCMD = "/opt/mssql-tools18/bin/sqlcmd"

TABLE_DESCRIPTIONS: dict[str, str] = {
    "AD": "Advertising campaigns, targeting and spend tracking.",
    "Algorithm": "Per-user ranking/recommendation algorithm settings.",
    "Analytics": "Daily per-user activity summary.",
    "Blocking": "Directed user-to-user blocks.",
    "Blocking_Reason": "Lookup table for block reasons.",
    "Bookmark": "Saved content per user, optionally grouped into collections.",
    "Bookmark_Collection": "Named bookmark collections per user.",
    "Comment": "Comments and threaded replies on content.",
    "Content": "Posts (text, image, video, voice), engagement counters, and JSON metadata.",
    "Conversation": "One-to-one conversation threads and read state.",
    "Cookies": "Cookie/session metadata (legacy, see modernization notes).",
    "Customer": "User accounts, profiles, masked PII, and denormalized counters.",
    "Follow": "Directed follow edges between users.",
    "Hashtag": "Hashtags and popularity metrics.",
    "Hashtag_Category": "Hashtag categories and age limits.",
    "Language": "Language lookup table.",
    "Liked": "Likes on content, comments or users.",
    "Location": "Continent / country / city lookup.",
    "Media": "Media assets attached to content or messages.",
    "Media_Variant": "Renditions (thumbnail, small, medium, large) per media asset.",
    "Mention": "Resolved @mentions in content, comments or messages.",
    "Message": "Chat messages and their delivery state.",
    "Notification": "In-app notifications with extensible JSON payloads.",
    "Poll": "Polls attached to a post (one per content item).",
    "Poll_Option": "Ordered answer options for a poll.",
    "Poll_Vote": "One vote per option and user.",
    "Recommendation_Content": "Recommended content per user and algorithm.",
    "Recommendation_User": "Recommended users per user and algorithm.",
    "Report": "Moderation reports and resolution state.",
    "Report_Type": "Lookup table for report reasons and SLA deadlines.",
    "Request": "Pending follow requests for private accounts.",
    "Settings": "Per-user preferences (one row per user).",
    "Story": "24-hour stories with expiry and archive state.",
    "Story_View": "Per-viewer seen state for stories.",
    "User_Logs": "Login and account-security audit log with masked IP addresses.",
    "User_Timeline": "Pre-computed hybrid fan-out home feed entries per viewer.",
}

GROUPS = [
    (
        "Users and social graph",
        [
            "Customer", "Settings", "Follow", "Request", "Blocking",
            "Blocking_Reason", "Location", "Language", "Cookies", "User_Logs",
        ],
    ),
    (
        "Content and engagement",
        [
            "Content", "Comment", "Liked", "Hashtag", "Hashtag_Category",
            "Notification", "Bookmark", "Bookmark_Collection", "Story",
            "Story_View", "Poll", "Poll_Option", "Poll_Vote", "Mention",
            "Media", "Media_Variant", "User_Timeline",
        ],
    ),
    ("Messaging", ["Conversation", "Message"]),
    ("Moderation", ["Report", "Report_Type"]),
    (
        "Recommendations and analytics",
        ["Algorithm", "Analytics", "Recommendation_Content", "Recommendation_User"],
    ),
    ("Advertising", ["AD"]),
]


def read_password() -> str:
    env_file = ROOT / ".env"
    if not env_file.exists():
        raise SystemExit(".env not found. Run scripts/setup.ps1 (or setup.sh) first.")
    for line in env_file.read_text(encoding="utf-8").splitlines():
        if line.strip().startswith("MSSQL_SA_PASSWORD="):
            return line.split("=", 1)[1].strip().strip("\"'")
    raise SystemExit("MSSQL_SA_PASSWORD is missing from .env.")


def container_id() -> str:
    result = subprocess.run(
        ["docker", "compose", "ps", "-q", "sqlserver"],
        cwd=ROOT, capture_output=True, text=True, encoding="utf-8", errors="replace",
    )
    cid = result.stdout.strip().splitlines()
    if not cid:
        raise SystemExit("The sqlserver container is not running. Run the setup script first.")
    return cid[0].strip()


def query(cid: str, password: str, sql: str) -> list[list[str]]:
    result = subprocess.run(
        [
            "docker", "exec", cid, SQLCMD,
            "-S", "localhost", "-U", "sa", "-P", password,
            "-C", "-b", "-d", "SocialMediaDB",
            "-h", "-1", "-W", "-s", "|",
            "-Q", "SET NOCOUNT ON; " + sql,
        ],
        capture_output=True, text=True, encoding="utf-8", errors="replace",
    )
    if result.returncode != 0:
        raise SystemExit(f"sqlcmd failed:\n{result.stdout}\n{result.stderr}")
    rows: list[list[str]] = []
    for raw in result.stdout.splitlines():
        line = raw.rstrip("\r")
        if not line.strip() or re.fullmatch(r"\(\d+ rows? affected\)", line.strip()):
            continue
        rows.append([part.strip() for part in line.split("|")])
    return rows


def type_expression() -> str:
    return """CASE
        WHEN ty.name IN ('varchar', 'char', 'varbinary', 'binary')
            THEN ty.name + '(' + CASE WHEN c.max_length = -1 THEN 'max' ELSE CAST(c.max_length AS varchar(10)) END + ')'
        WHEN ty.name IN ('nvarchar', 'nchar')
            THEN ty.name + '(' + CASE WHEN c.max_length = -1 THEN 'max' ELSE CAST(c.max_length / 2 AS varchar(10)) END + ')'
        WHEN ty.name IN ('decimal', 'numeric')
            THEN ty.name + '(' + CAST(c.precision AS varchar(10)) + ',' + CAST(c.scale AS varchar(10)) + ')'
        WHEN ty.name IN ('datetime2', 'time', 'datetimeoffset')
            THEN ty.name + '(' + CAST(c.scale AS varchar(10)) + ')'
        ELSE ty.name
    END"""


def fetch_metadata(cid: str, password: str):
    columns_sql = f"""
SELECT OBJECT_NAME(c.object_id), c.column_id, c.name, {type_expression()},
       CASE WHEN c.is_nullable = 1 THEN 'yes' ELSE 'no' END,
       CASE WHEN c.is_identity = 1 THEN 'yes' ELSE 'no' END,
       ISNULL(dc.definition, ''),
       CASE WHEN EXISTS (
           SELECT 1 FROM sys.index_columns ic
           JOIN sys.indexes i ON i.object_id = ic.object_id AND i.index_id = ic.index_id
           WHERE ic.object_id = c.object_id AND ic.column_id = c.column_id AND i.is_primary_key = 1
       ) THEN '1' ELSE '0' END,
       CASE WHEN EXISTS (
           SELECT 1 FROM sys.foreign_key_columns fkc
           WHERE fkc.parent_object_id = c.object_id AND fkc.parent_column_id = c.column_id
       ) THEN '1' ELSE '0' END,
       CASE WHEN EXISTS (
           SELECT 1 FROM sys.index_columns ic
           JOIN sys.indexes i ON i.object_id = ic.object_id AND i.index_id = ic.index_id
           WHERE ic.object_id = c.object_id AND ic.column_id = c.column_id
             AND i.is_unique = 1 AND i.is_primary_key = 0
       ) THEN '1' ELSE '0' END
FROM sys.columns AS c
JOIN sys.tables AS t ON t.object_id = c.object_id
JOIN sys.types AS ty ON ty.user_type_id = c.user_type_id
LEFT JOIN sys.default_constraints AS dc
    ON dc.parent_object_id = c.object_id AND dc.parent_column_id = c.column_id
WHERE t.is_ms_shipped = 0 AND t.name <> N'Schema_Migrations'
ORDER BY OBJECT_NAME(c.object_id), c.column_id;
"""
    fk_sql = """
SELECT fk.name, OBJECT_NAME(fkc.parent_object_id), COL_NAME(fkc.parent_object_id, fkc.parent_column_id),
       OBJECT_NAME(fkc.referenced_object_id), COL_NAME(fkc.referenced_object_id, fkc.referenced_column_id),
       fk.delete_referential_action_desc, fk.update_referential_action_desc,
       fkc.constraint_column_id, c.is_nullable
FROM sys.foreign_key_columns AS fkc
JOIN sys.foreign_keys AS fk ON fk.object_id = fkc.constraint_object_id
JOIN sys.columns AS c ON c.object_id = fkc.parent_object_id AND c.column_id = fkc.parent_column_id
ORDER BY OBJECT_NAME(fkc.parent_object_id), fk.name, fkc.constraint_column_id;
"""
    index_sql = """
SELECT OBJECT_NAME(i.object_id), i.name, i.type_desc, i.is_unique, i.is_primary_key,
       i.is_unique_constraint, ISNULL(i.filter_definition, ''),
       ISNULL(STRING_AGG(CASE WHEN ic.is_included_column = 0 THEN c.name END, ', ')
              WITHIN GROUP (ORDER BY ic.key_ordinal), ''),
       ISNULL(STRING_AGG(CASE WHEN ic.is_included_column = 1 THEN c.name END, ', '), '')
FROM sys.indexes AS i
JOIN sys.tables AS t ON t.object_id = i.object_id
LEFT JOIN sys.index_columns AS ic ON ic.object_id = i.object_id AND ic.index_id = i.index_id
LEFT JOIN sys.columns AS c ON c.object_id = ic.object_id AND c.column_id = ic.column_id
WHERE t.is_ms_shipped = 0 AND t.name <> N'Schema_Migrations' AND i.type > 0
GROUP BY i.object_id, i.name, i.type_desc, i.is_unique, i.is_primary_key,
         i.is_unique_constraint, i.filter_definition
ORDER BY OBJECT_NAME(i.object_id), i.name;
"""
    stats_sql = """
SELECT
    (SELECT COUNT(*) FROM sys.check_constraints),
    (SELECT COUNT(*) FROM sys.procedures WHERE is_ms_shipped = 0),
    (SELECT COUNT(*) FROM sys.views WHERE is_ms_shipped = 0),
    (SELECT COUNT(*) FROM sys.triggers WHERE is_ms_shipped = 0),
    (SELECT COUNT(*) FROM sys.objects WHERE type IN ('FN', 'IF', 'TF') AND is_ms_shipped = 0),
    (SELECT COUNT(*) FROM dbo.Schema_Migrations),
    (SELECT COUNT(*) FROM dbo.Customer);
"""
    columns = defaultdict(list)
    for row in query(cid, password, columns_sql):
        table, column_id, name, data_type, nullable, identity, default, is_pk, is_fk, is_uk = row
        columns[table].append(
            {
                "id": int(column_id), "name": name, "type": data_type,
                "nullable": nullable == "yes", "identity": identity == "yes",
                "default": default, "pk": is_pk == "1", "fk": is_fk == "1", "uk": is_uk == "1",
            }
        )

    fks = []
    for row in query(cid, password, fk_sql):
        name, child, child_col, parent, parent_col, on_delete, on_update, ordinal, nullable = row
        fks.append(
            {
                "name": name, "child": child, "child_col": child_col,
                "parent": parent, "parent_col": parent_col,
                "on_delete": on_delete, "on_update": on_update,
                "ordinal": int(ordinal), "nullable": nullable == "1",
            }
        )

    indexes = defaultdict(list)
    for row in query(cid, password, index_sql):
        table, name, kind, unique, pk, uc, filter_def, key_cols, included = row
        indexes[table].append(
            {
                "name": name, "kind": kind, "unique": unique == "1",
                "pk": pk == "1", "uc": uc == "1", "filter": filter_def,
                "key_cols": key_cols, "included": included,
            }
        )

    stats = query(cid, password, stats_sql)[0]
    return columns, fks, indexes, stats


def render_erd_block(columns, fks) -> list[str]:
    lines = ["```mermaid", "erDiagram"]
    grouped = defaultdict(list)
    for fk in fks:
        grouped[(fk["child"], fk["name"])].append(fk)

    relationships = []
    for parts in grouped.values():
        first = parts[0]
        child_cols = "+".join(part["child_col"] for part in sorted(parts, key=lambda p: p["ordinal"]))
        cardinality = "||--o{" if any(part["nullable"] for part in parts) else "||--|{"
        relationships.append((first["parent"], first["child"], child_cols, cardinality))

    for parent, child, child_cols, cardinality in sorted(relationships, key=lambda r: (r[1], r[0], r[2])):
        lines.append(f'    {parent} {cardinality} {child} : "{child_cols}"')
    lines.append("```")
    return lines


def render_reference(columns, fks, indexes, stats) -> str:
    tables = sorted(columns)
    table_count = len(tables)
    column_count = sum(len(cols) for cols in columns.values())
    fk_count = len({(fk["child"], fk["name"]) for fk in fks})
    unique_indexes = [i for cols in indexes.values() for i in cols if i["unique"] and not i["pk"]]
    unique_constraints = [i for i in unique_indexes if i["uc"]]
    filtered = [i for i in unique_indexes if i["filter"]]
    nonclustered = [
        i for cols in indexes.values() for i in cols
        if i["kind"] == "NONCLUSTERED" and not i["pk"] and not i["uc"]
    ]
    check_count, proc_count, view_count, trigger_count, func_count, migration_count, customers = stats

    refs = defaultdict(list)
    for fk in fks:
        refs[fk["parent"]].append(f"{fk['child']}.{fk['child_col']}")

    lines = [
        "# Database Reference & Full ERD",
        "",
        f"Auto-generated from live SQL Server 2022 via `python scripts/generate_docs.py` after migrations `000`-`017`. "
        f"Covers **{table_count} domain tables**, **{column_count} columns**, **{fk_count} foreign keys**, "
        f"**{len(nonclustered)} nonclustered indexes**, **{view_count} views**, and **{proc_count} stored procedures**.",
        "",
        "## At a Glance",
        "",
        "| Metric | Value |",
        "| :--- | :--- |",
        f"| Domain tables | {table_count} (25 base + {table_count - 25} added by migrations; plus `Schema_Migrations`) |",
        f"| Columns | {column_count} |",
        f"| Foreign keys | {fk_count} (all `NO ACTION`) |",
        f"| Unique indexes | {len(unique_indexes)} ({len(unique_constraints)} constraints + {len(filtered)} filtered) |",
        f"| Check / Default constraints | {check_count} / {sum(1 for cols in columns.values() for c in cols if c['default'])} |",
        f"| Nonclustered indexes | {len(nonclustered)} |",
        f"| Stored procedures / Views / Triggers / Functions | {proc_count} / {view_count} / {trigger_count} / {func_count} |",
        f"| Seed data | {customers} demo customers + lookup rows |",
        f"| Migrations applied | {migration_count} (`000`-`017`, SHA-256 checksum ledger) |",
        "| Collation | `Turkish_CI_AS` |",
        "",
        "## Full Relationship ERD (36 Tables)",
        "",
        "`||--o{` nullable FK · `||--|{` required FK.",
        "",
    ]
    lines.extend(render_erd_block(columns, fks))
    lines.extend(["", "## Entity Groups", "", "| Group | Tables |", "| :--- | :--- |"])
    for group, group_tables in GROUPS:
        present = [f"`{name}`" for name in group_tables if name in columns]
        lines.append(f"| {group} | {', '.join(present)} |")

    lines.extend(["", "## Tables", ""])
    for table in tables:
        description = TABLE_DESCRIPTIONS.get(table, "").strip()
        lines.append(f"### dbo.{table}")
        lines.append("")
        if description:
            lines.append(description)
            lines.append("")
        lines.append("| # | Column | Type | Null | Default | Key |")
        lines.append("|---:|:---|:---|:---:|:---|:---:|")
        for position, col in enumerate(columns[table], start=1):
            keys = [k for k, flag in (("PK", col["pk"]), ("FK", col["fk"]), ("UK", col["uk"])) if flag]
            default = col["default"].replace("|", "\\|")
            lines.append(
                f"| {position} | `{col['name']}` | `{col['type']}` | "
                f"{'yes' if col['nullable'] else 'no'} | {default} | {', '.join(keys)} |"
            )
        lines.append("")

        pk_cols = [c["name"] for c in columns[table] if c["pk"]]
        if pk_cols:
            lines.append(f"**Primary key:** {', '.join(f'`{c}`' for c in pk_cols)}")
        if refs[table]:
            lines.append(f"**Referenced by:** {', '.join(f'`{r}`' for r in sorted(refs[table]))}")

        table_indexes = [i for i in indexes[table] if not i["pk"] and not i["uc"]]
        if table_indexes:
            lines.extend(["", "**Indexes**", "", "| Name | Type | Unique | Columns | Included | Filter |", "| :--- | :--- | :---: | :--- | :--- | :--- |"])
            for idx in table_indexes:
                kcols = ", ".join(f"`{c}`" for c in idx["key_cols"].split(", ") if c)
                icols = ", ".join(f"`{c}`" for c in idx["included"].split(", ") if c)
                lines.append(f"| `{idx['name']}` | {idx['kind'].lower()} | {'yes' if idx['unique'] else 'no'} | {kcols} | {icols} | {idx['filter']} |")
        lines.append("")

    lines.extend(["## Foreign Keys", "", "| Child | Column | Parent | Parent Column | On Delete | On Update |", "| :--- | :--- | :--- | :--- | :--- | :--- |"])
    for fk in sorted(fks, key=lambda f: (f["child"], f["name"], f["ordinal"])):
        lines.append(
            f"| `{fk['child']}` | `{fk['child_col']}` | `{fk['parent']}` | `{fk['parent_col']}` | "
            f"`{fk['on_delete'].lower().replace('_', ' ')}` | `{fk['on_update'].lower().replace('_', ' ')}` |"
        )
    return "\n".join(lines).rstrip() + "\n"


def main() -> int:
    password = read_password()
    cid = container_id()
    columns, fks, indexes, stats = fetch_metadata(cid, password)
    DOCS.mkdir(parents=True, exist_ok=True)
    out = DOCS / "REFERENCE.md"
    out.write_text(render_reference(columns, fks, indexes, stats), encoding="utf-8", newline="\n")
    print(
        f"Generated {out.relative_to(ROOT)} for {len(columns)} tables, "
        f"{sum(len(cols) for cols in columns.values())} columns and "
        f"{len({(fk['child'], fk['name']) for fk in fks})} foreign keys."
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
