"""Schema contract tests for views, stored procedures, DDM, JSON, and backups."""

from __future__ import annotations

from pathlib import Path

REPO = Path(__file__).resolve().parents[1]
MIGRATIONS_DIR = REPO / "database" / "migrations"
BACKUPS_DIR = REPO / "database" / "backups"


def _all_migrations_sql() -> str:
    return "\n".join(p.read_text(encoding="utf-8") for p in sorted(MIGRATIONS_DIR.glob("*.sql")))


def test_modernization_objects_defined_across_migrations() -> None:
    sql = _all_migrations_sql()
    expected_objects = [
        "dbo.Schema_Migrations",
        "dbo.User_Timeline",
        "dbo.vw_Active_Feed",
        "dbo.vw_User_Profile_Summary",
        "dbo.vw_Trending_Hashtags",
        "dbo.vw_Moderation_Queue",
        "dbo.vw_Unread_Notifications",
        "dbo.Create_User",
        "dbo.sp_Get_Home_Feed",
        "dbo.sp_Toggle_Like",
        "dbo.sp_Toggle_Follow",
        "dbo.sp_Send_Direct_Message",
        "dbo.sp_Soft_Delete_Content",
        "Row_Version rowversion",
        "Deleted_At datetime2(3)",
        "Password_Hash",
        "ADD MASKED WITH",
        "ISJSON(Metadata_JSON)",
        "ISJSON(Payload_JSON)",
    ]
    for token in expected_objects:
        assert token in sql, f"missing expected SQL contract token: {token}"


def test_corrupt_basic_backup_removed_and_restorable_backups_present() -> None:
    assert not (BACKUPS_DIR / "basic-media.bak").exists(), "corrupt basic-media.bak should be removed"
    assert (BACKUPS_DIR / "advanced-media.bak").exists()
    assert (BACKUPS_DIR / "edu-media.bak").exists()
