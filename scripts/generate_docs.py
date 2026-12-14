#!/usr/bin/env python3
"""Regenerate the database reference and Mermaid ERDs from a live database.

Usage:
    python scripts/generate_docs.py

The script talks to the running Docker container through sqlcmd. It writes:
    docs/database-reference.md
    docs/diagrams/erd.md
    docs/diagrams/erd-overview.md

Table descriptions live in docs/table-descriptions.json. Add an entry when you
add a table; missing entries produce an empty description.
"""

from __future__ import annotations

import json
import re
import subprocess
import sys
from collections import defaultdict
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
DOCS = ROOT / "docs"
DIAGRAMS = DOCS / "diagrams"
SQLCMD = "/opt/mssql-tools18/bin/sqlcmd"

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

KNOWN_ISSUES = """## Known considerations

1. **Password hashing.** `Customer.Password_Hash` is `varchar(255)` for Argon2id/bcrypt
   hashes; the legacy demo seed rows still hold synthetic placeholder strings. Always hash
   passwords in the application layer before calling `dbo.Create_User`.
2. **Dynamic Data Masking (DDM).** `Customer.Email`, `Customer.Phone`, and
   `User_Logs.IP_Address` are masked by default and `UNMASK` is denied to `smdb_reader`.
   DDM is a presentation safeguard, not encryption at rest — pair with TDE or Always
   Encrypted for regulated production workloads.
3. **All foreign keys are `NO ACTION`.** Soft deletes (`Deleted_At` + `sp_Soft_Delete_Content`)
   are preferred over hard deletes; physical purges must follow FK dependency order.
4. **Collation.** Both SQL sources and reference `.bak` files use `Turkish_CI_AS`.
5. **Data layer only.** This repository ships the SQL Server schema, views, stored
   procedures, security roles, migrations, and verification suite — no HTTP API or worker.
"""

REPAIRS = """## Repairs and additions

| Migration | Change |
| :--- | :--- |
| `000_migration_ledger.sql` | Adds `dbo.Schema_Migrations` |
| `001_bookmarks.sql` | Adds `Bookmark_Collection`, `Bookmark` |
| `002_stories.sql` | Adds `Story`, `Story_View` |
| `003_polls.sql` | Adds `Poll`, `Poll_Option`, `Poll_Vote` |
| `004_mentions.sql` | Adds `Mention` |
| `005_media_variants.sql` | Adds `Media`, `Media_Variant` |
| `006_indexes.sql` | Adds FK, feed, messaging and moderation indexes |
| `007_fix_create_user.sql` | Repairs `dbo.Create_User` (location, transaction, errors) |
| `008_fix_report_type_default.sql` | Replaces `96:00:00` with `04:00:00` |
| `009_rename_identifiers.sql` | Fixes `Clikcs`, `Dailty_Content_Num`, `Operaeting_System`, `Recevier_User_ID` and the algorithm check value |
| `010_phone_as_text.sql` | `Customer.Phone` becomes `varchar(20)` with a format check |
| `011_location_natural_key.sql` | Replaces over-strict country/continent keys with natural keys |
| `012_payment_token.sql` | Drops four `AD.Card_*` columns and adds `AD.Payment_Token` |
| `013_widen_narrow_columns.sql` | Widens `Notification.ID` and counters to `int` |
| `014_soft_deletes_and_audit_columns.sql` | Adds `Deleted_At`, `Updated_At`, `Row_Version` and filtered active-row indexes |
| `015_password_hash_and_ddm.sql` | Renames/widens `Password_Hash` (`varchar(255)`) and adds DDM on Email/Phone/IP |
| `016_views_and_atomic_procedures.sql` | Adds 5 read views and 5 transactional SPs (feed, like, follow, DM, soft delete) |
| `017_feed_timeline_and_json_metadata.sql` | Adds `dbo.User_Timeline` hybrid feed table and `ISJSON` metadata columns |
"""


def read_password() -> str:
    env_file = ROOT / ".env"
    if not env_file.exists():
        raise SystemExit(".env not found. Run scripts/setup.ps1 (or setup.sh) first.")
    for line in env_file.read_text(encoding="utf-8").splitlines():
        if line.strip().startswith("MSSQL_SA_PASSWORD="):
            value = line.split("=", 1)[1].strip()
            return value.strip("\"'")
    raise SystemExit("MSSQL_SA_PASSWORD is missing from .env.")


def container_id() -> str:
    result = subprocess.run(
        ["docker", "compose", "ps", "-q", "sqlserver"],
        cwd=ROOT,
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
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
        capture_output=True,
        text=True,
        encoding="utf-8",
        errors="replace",
    )
    if result.returncode != 0:
        raise SystemExit(f"sqlcmd failed:\n{result.stdout}\n{result.stderr}")

    rows: list[list[str]] = []
    for raw in result.stdout.splitlines():
        line = raw.rstrip("\r")
        if not line.strip():
            continue
        if re.fullmatch(r"\(\d+ rows? affected\)", line.strip()):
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
LEFT JOIN sys.index_columns AS ic
    ON ic.object_id = i.object_id AND ic.index_id = i.index_id
LEFT JOIN sys.columns AS c
    ON c.object_id = ic.object_id AND c.column_id = ic.column_id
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
    (SELECT CONVERT(varchar(10), MAX(Applied_At), 23) FROM dbo.Schema_Migrations),
    (SELECT COUNT(*) FROM dbo.Schema_Migrations),
    (SELECT COUNT(*) FROM dbo.Customer);
"""

    column_rows = query(cid, password, columns_sql)
    fk_rows = query(cid, password, fk_sql)
    index_rows = query(cid, password, index_sql)
    stats = query(cid, password, stats_sql)[0]

    columns = defaultdict(list)
    for row in column_rows:
        if len(row) != 10:
            raise SystemExit(f"Unexpected column row ({len(row)} fields): {row}")
        table, column_id, name, data_type, nullable, identity, default, is_pk, is_fk, is_uk = row
        columns[table].append(
            {
                "id": int(column_id),
                "name": name,
                "type": data_type,
                "nullable": nullable == "yes",
                "identity": identity == "yes",
                "default": default,
                "pk": is_pk == "1",
                "fk": is_fk == "1",
                "uk": is_uk == "1",
            }
        )

    fks = []
    for row in fk_rows:
        if len(row) != 9:
            raise SystemExit(f"Unexpected FK row ({len(row)} fields): {row}")
        name, child, child_col, parent, parent_col, on_delete, on_update, ordinal, nullable = row
        fks.append(
            {
                "name": name,
                "child": child,
                "child_col": child_col,
                "parent": parent,
                "parent_col": parent_col,
                "on_delete": on_delete,
                "on_update": on_update,
                "ordinal": int(ordinal),
                "nullable": nullable == "1",
            }
        )

    indexes = defaultdict(list)
    for row in index_rows:
        if len(row) != 9:
            raise SystemExit(f"Unexpected index row ({len(row)} fields): {row}")
        table, name, kind, unique, pk, uc, filter_def, key_cols, included = row
        indexes[table].append(
            {
                "name": name,
                "kind": kind,
                "unique": unique == "1",
                "pk": pk == "1",
                "uc": uc == "1",
                "filter": filter_def,
                "key_cols": key_cols,
                "included": included,
            }
        )

    return columns, fks, indexes, stats


def render_reference(columns, fks, indexes, stats, descriptions) -> str:
    tables = sorted(columns)
    table_count = len(tables)
    column_count = sum(len(cols) for cols in columns.values())
    fk_names = {(fk["child"], fk["name"]) for fk in fks}
    fk_count = len(fk_names)
    unique_indexes = [i for cols in indexes.values() for i in cols if i["unique"] and not i["pk"]]
    unique_constraints = [i for i in unique_indexes if i["uc"]]
    filtered = [i for i in unique_indexes if i["filter"]]
    nonclustered = [
        i for cols in indexes.values() for i in cols
        if i["kind"] == "NONCLUSTERED" and not i["pk"] and not i["uc"]
    ]
    check_count, proc_count, view_count, trigger_count, func_count, _applied_on, migration_count, customers = stats

    refs = defaultdict(list)
    for fk in fks:
        refs[fk["parent"]].append(f"{fk['child']}.{fk['child_col']}")

    lines = [
        "# Database Reference",
        "",
        f"Generated from the SQL Server 2022 schema **after migrations `000`-`017`**. "
        f"The final schema has **{table_count} "
        f"application tables**, **{column_count} columns**, **{fk_count} foreign keys** and "
        f"**{len(unique_indexes)} unique indexes**. The 25-table base schema lives in "
        "`database/schema/`; the 11 feature tables and programmable objects are listed under "
        "[Repairs and additions](#repairs-and-additions).",
        "",
        "> The full diagram is [erd.md](diagrams/erd.md); the relationship-only map is "
        "[erd-overview.md](diagrams/erd-overview.md). Table descriptions come from "
        "`docs/table-descriptions.json`.",
        "",
        "## At a glance",
        "",
        "| Item | Value |",
        "| :--- | :--- |",
        f"| Application tables | {table_count} (25 base + {table_count - 25} added by migrations; plus `Schema_Migrations`) |",
        f"| Columns | {column_count} |",
        f"| Foreign keys | {fk_count} (all `NO ACTION`) |",
        f"| Primary keys | {table_count} domain tables, clustered `ID` |",
        f"| Unique indexes | {len(unique_indexes)} ({len(unique_constraints)} constraints + {len(filtered)} filtered) |",
        f"| Check constraints | {check_count} |",
        f"| Default constraints | {sum(1 for cols in columns.values() for c in cols if c['default'])} |",
        f"| Nonclustered indexes (excluding key constraints) | {len(nonclustered)} |",
        f"| Stored procedures | {proc_count} (`Create_User` + 5 atomic SPs) |",
        f"| Functions / views / triggers | {func_count} / {view_count} / {trigger_count} |",
        f"| Seed data | {customers} demo customers plus minimal reference rows |",
        "| Collation | `Turkish_CI_AS` |",
        f"| Migrations applied | {migration_count} (`000`-`017`, forward-only, idempotent) |",
        "",
        "## Entity groups",
        "",
        "| Group | Tables |",
        "| :--- | :--- |",
    ]

    for group, group_tables in GROUPS:
        present = [f"`{name}`" for name in group_tables if name in columns]
        lines.append(f"| {group} | {', '.join(present)} |")

    lines.extend(["", "## Tables", ""])

    for table in tables:
        description = descriptions.get(table, "").strip()
        lines.append(f"### dbo.{table}")
        lines.append("")
        if description:
            lines.append(description)
            lines.append("")
        lines.append("| # | Column | Type | Null | Default | Key |")
        lines.append("|---:|:---|:---|:---:|:---|:---:|")
        for position, column in enumerate(columns[table], start=1):
            keys = []
            if column["pk"]:
                keys.append("PK")
            if column["fk"]:
                keys.append("FK")
            if column["uk"]:
                keys.append("UK")
            default = column["default"].replace("|", "\\|")
            lines.append(
                f"| {position} | `{column['name']}` | `{column['type']}` | "
                f"{'yes' if column['nullable'] else 'no'} | {default} | {', '.join(keys)} |"
            )
        lines.append("")

        pk_cols = [c["name"] for c in columns[table] if c["pk"]]
        if pk_cols:
            lines.append(f"**Primary key:** {', '.join(f'`{c}`' for c in pk_cols)}")

        identity_cols = [c["name"] for c in columns[table] if c["identity"]]
        if identity_cols:
            lines.append(f"**Identity:** {', '.join(f'`{c}`' for c in identity_cols)}")

        unique_cols = [c["name"] for c in columns[table] if c["uk"]]
        if unique_cols:
            lines.append(f"**Unique columns:** {', '.join(f'`{c}`' for c in unique_cols)}")

        if refs[table]:
            lines.append(f"**Referenced by:** {', '.join(f'`{r}`' for r in sorted(refs[table]))}")

        # Unique-constraint indexes have SQL Server-generated names (UQ__...);
        # their columns already appear under "Unique columns". Show only named
        # indexes so the generated docs stay stable across clean installs.
        table_indexes = [i for i in indexes[table] if not i["pk"] and not i["uc"]]
        if table_indexes:
            lines.append("")
            lines.append("**Indexes**")
            lines.append("")
            lines.append("| Name | Type | Unique | Columns | Included | Filter |")
            lines.append("| :--- | :--- | :---: | :--- | :--- | :--- |")
            for index in table_indexes:
                lines.append(
                    f"| `{index['name']}` | {index['kind'].lower()} | "
                    f"{'yes' if index['unique'] else 'no'} | "
                    f"{', '.join(f'`{c}`' for c in index['key_cols'].split(', ') if c)} | "
                    f"{', '.join(f'`{c}`' for c in index['included'].split(', ') if c)} | "
                    f"{index['filter']} |"
                )
        lines.append("")

    lines.extend(
        [
            "## Relationships",
            "",
            "| Child table | Column | Parent table | Parent column | On delete | On update |",
            "| :--- | :--- | :--- | :--- | :--- | :--- |",
        ]
    )
    for fk in sorted(fks, key=lambda f: (f["child"], f["name"], f["ordinal"])):
        lines.append(
            f"| `{fk['child']}` | `{fk['child_col']}` | `{fk['parent']}` | "
            f"`{fk['parent_col']}` | `{fk['on_delete'].lower().replace('_', ' ')}` | "
            f"`{fk['on_update'].lower().replace('_', ' ')}` |"
        )

    lines.extend(["", KNOWN_ISSUES, REPAIRS])
    return "\n".join(lines).rstrip() + "\n"


def render_erd(columns, fks, stats, overview: bool) -> str:
    table_count = len(columns)
    column_count = sum(len(cols) for cols in columns.values())
    fk_count = len({(fk["child"], fk["name"]) for fk in fks})
    title = "ERD Overview" if overview else "Entity Relationship Diagram"
    intro = (
        "Relationship-only map of the schema"
        if overview
        else "Complete Mermaid ERD generated from the SQL Server 2022 schema"
    )
    lines = [
        f"# {title}",
        "",
        f"{intro} after migrations `000`-`017`. It covers {table_count} application tables, "
        f"{column_count} columns and {fk_count} foreign keys. The migration ledger and the "
        "SSMS helper table are excluded.",
        "",
    ]
    if overview:
        lines.append("Open [erd.md](erd.md) for the version with every column.")
        lines.append("")
    else:
        lines.append("`PK` primary key, `FK` foreign key, `UK` unique key. "
                     "`||--o{` is a nullable relationship; `||--|{` is required.")
        lines.append("A relationship-only overview is in [erd-overview.md](erd-overview.md).")
        lines.append("")

    lines.append("```mermaid")
    lines.append("erDiagram")

    if not overview:
        for table in sorted(columns):
            lines.append(f"    {table} {{")
            for column in columns[table]:
                base_type = re.sub(r"\(.*\)$", "", column["type"])
                keys = []
                if column["pk"]:
                    keys.append("PK")
                if column["fk"]:
                    keys.append("FK")
                if column["uk"]:
                    keys.append("UK")
                suffix = f" {', '.join(keys)}" if keys else ""
                lines.append(f"        {base_type} {column['name']}{suffix}")
            lines.append("    }")
            lines.append("")

    grouped = defaultdict(list)
    for fk in fks:
        grouped[(fk["child"], fk["name"])].append(fk)

    relationships = []
    for _, parts in grouped.items():
        first = parts[0]
        child_cols = "+".join(part["child_col"] for part in sorted(parts, key=lambda p: p["ordinal"]))
        nullable = any(part["nullable"] for part in parts)
        cardinality = "||--o{" if nullable else "||--|{"
        relationships.append((first["parent"], first["child"], child_cols, cardinality))

    for parent, child, child_cols, cardinality in sorted(relationships, key=lambda r: (r[1], r[0], r[2])):
        lines.append(f'    {parent} {cardinality} {child} : "{child_cols}"')

    lines.append("```")
    return "\n".join(lines).rstrip() + "\n"


def main() -> int:
    password = read_password()
    cid = container_id()
    columns, fks, indexes, stats = fetch_metadata(cid, password)

    descriptions_file = DOCS / "table-descriptions.json"
    descriptions = {}
    if descriptions_file.exists():
        descriptions = json.loads(descriptions_file.read_text(encoding="utf-8"))

    DOCS.mkdir(parents=True, exist_ok=True)
    DIAGRAMS.mkdir(parents=True, exist_ok=True)

    (DOCS / "database-reference.md").write_text(
        render_reference(columns, fks, indexes, stats, descriptions), encoding="utf-8"
    )
    (DIAGRAMS / "erd.md").write_text(
        render_erd(columns, fks, stats, overview=False), encoding="utf-8"
    )
    (DIAGRAMS / "erd-overview.md").write_text(
        render_erd(columns, fks, stats, overview=True), encoding="utf-8"
    )

    print(
        f"Generated docs for {len(columns)} tables, "
        f"{sum(len(cols) for cols in columns.values())} columns and "
        f"{len({(fk['child'], fk['name']) for fk in fks})} foreign keys."
    )
    return 0


if __name__ == "__main__":
    sys.exit(main())
