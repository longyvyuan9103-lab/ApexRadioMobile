"""Validate the pinned F1DB artifacts and run read-only desktop SQLite POC queries.

Usage:
    python poc/f1db/validate_f1db.py docs/verification/f1db/POC_2026-12-03.json

The script never extracts or modifies the database and never writes into assets/.
It writes only the requested JSON report.
"""
from __future__ import annotations

import hashlib
import json
import sqlite3
import sys
import zipfile
from datetime import datetime, timezone
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
POC_DIR = ROOT / "poc" / "f1db"
ZIP_PATH = POC_DIR / "f1db-sqlite.zip"
DB_PATH = POC_DIR / "f1db.db"
CHECKSUMS_PATH = POC_DIR / "checksums_sha256.txt"
EXPECTED_ZIP_SHA256 = "63baf8bf3c21743f940b8640e14aecc80fe3f4227e9f47b4343571b249e77bf7"
EXPECTED_DB_SIZE = 74_235_904


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as source:
        for chunk in iter(lambda: source.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def rows(connection: sqlite3.Connection, sql: str, parameters: tuple = ()) -> list[dict]:
    cursor = connection.execute(sql, parameters)
    return [dict(zip((column[0] for column in cursor.description), row)) for row in cursor]


def require(condition: bool, message: str) -> None:
    if not condition:
        raise RuntimeError(message)


def main() -> None:
    require(len(sys.argv) == 2, "Expected exactly one JSON output path")
    output = Path(sys.argv[1])
    if not output.is_absolute():
        output = ROOT / output
    output.parent.mkdir(parents=True, exist_ok=True)

    checksum_lines = CHECKSUMS_PATH.read_text(encoding="utf-8").splitlines()
    official = {
        name: value
        for value, name in (line.split(maxsplit=1) for line in checksum_lines if line.strip())
    }
    zip_sha256 = sha256(ZIP_PATH)
    require(official.get("f1db-sqlite.zip") == EXPECTED_ZIP_SHA256, "Official checksum mismatch")
    require(zip_sha256 == EXPECTED_ZIP_SHA256, "Downloaded ZIP checksum mismatch")
    require(DB_PATH.stat().st_size == EXPECTED_DB_SIZE, "Database size mismatch")
    with zipfile.ZipFile(ZIP_PATH) as archive:
        members = [{"name": item.filename, "size": item.file_size} for item in archive.infolist()]
        require(members == [{"name": "f1db.db", "size": EXPECTED_DB_SIZE}], "Unexpected ZIP contents")
        require(archive.testzip() is None, "ZIP CRC validation failed")

    db_hash_before = sha256(DB_PATH)
    connection = sqlite3.connect(f"{DB_PATH.resolve().as_uri()}?mode=ro", uri=True)
    try:
        connection.execute("PRAGMA query_only = ON")
        require(connection.execute("PRAGMA query_only").fetchone()[0] == 1, "query_only is off")
        integrity = connection.execute("PRAGMA integrity_check").fetchone()[0]
        require(integrity == "ok", f"SQLite integrity check failed: {integrity}")
        tables = [
            row[0]
            for row in connection.execute(
                "SELECT name FROM sqlite_master "
                "WHERE type = 'table' AND name NOT LIKE 'sqlite_%' ORDER BY name"
            )
        ]
        required_tables = {
            "season", "race", "circuit", "driver", "constructor", "race_data",
            "season_driver_standing", "season_constructor_standing", "season_entrant_driver",
        }
        require(required_tables.issubset(tables), "Required POC tables are missing")

        queries = {
            "season_range": (
                "SELECT MIN(year) AS first_year, MAX(year) AS last_year, COUNT(*) AS season_count FROM season",
                (),
            ),
            "latest_seasons": ("SELECT year FROM season ORDER BY year DESC LIMIT 5", ()),
            "race_count_2024": ("SELECT COUNT(*) AS races FROM race WHERE year = 2024", ()),
            "driver_standings_2024_top5": (
                "SELECT s.position_number, d.id AS driver_id, d.full_name, s.points "
                "FROM season_driver_standing s JOIN driver d ON d.id = s.driver_id "
                "WHERE s.year = 2024 ORDER BY s.position_display_order LIMIT 5",
                (),
            ),
            "constructor_standings_2024_top5": (
                "SELECT s.position_number, c.id AS constructor_id, c.full_name, s.points "
                "FROM season_constructor_standing s JOIN constructor c ON c.id = s.constructor_id "
                "WHERE s.year = 2024 ORDER BY s.position_display_order LIMIT 5",
                (),
            ),
            "abu_dhabi_2024": (
                "SELECT r.id, r.year, r.round, r.date, gp.full_name AS grand_prix, "
                "c.full_name AS circuit, c.latitude, c.longitude, r.course_length, "
                "r.laps, r.distance, r.scheduled_laps, r.scheduled_distance "
                "FROM race r JOIN grand_prix gp ON gp.id = r.grand_prix_id "
                "JOIN circuit c ON c.id = r.circuit_id "
                "WHERE r.year = 2024 AND r.round = 24",
                (),
            ),
            "race_data_types_2024": (
                "SELECT rd.type, COUNT(*) AS row_count FROM race_data rd "
                "JOIN race r ON r.id = rd.race_id WHERE r.year = 2024 "
                "GROUP BY rd.type ORDER BY rd.type",
                (),
            ),
            "mclaren_driver_entries_2024": (
                "SELECT sed.rounds_text, d.full_name, sed.test_driver "
                "FROM season_entrant_driver sed JOIN driver d ON d.id = sed.driver_id "
                "WHERE sed.year = 2024 AND sed.constructor_id = 'mclaren' "
                "ORDER BY sed.rounds, d.full_name",
                (),
            ),
        }
        results = {name: rows(connection, sql, parameters) for name, (sql, parameters) in queries.items()}
        results["abu_dhabi_2024_top3"] = rows(
            connection,
            "SELECT rd.position_number, d.full_name, c.full_name AS constructor, "
            "rd.race_time, rd.race_gap, rd.race_interval, rd.race_points "
            "FROM race_data rd JOIN race r ON r.id = rd.race_id "
            "JOIN driver d ON d.id = rd.driver_id "
            "JOIN constructor c ON c.id = rd.constructor_id "
            "WHERE r.year = 2024 AND r.round = 24 AND rd.type = 'RACE_RESULT' "
            "ORDER BY rd.position_display_order LIMIT 3",
        )

        require(results["season_range"][0]["first_year"] == 1950, "Unexpected first season")
        require(results["season_range"][0]["last_year"] >= 2024, "Expected historical coverage through 2024")
        require(results["race_count_2024"] == [{"races": 24}], "Unexpected 2024 race count")
        require(results["driver_standings_2024_top5"][0]["driver_id"] == "max-verstappen", "Unexpected 2024 champion")
        require(results["constructor_standings_2024_top5"][0]["constructor_id"] == "mclaren", "Unexpected 2024 constructor champion")
        require(len(results["abu_dhabi_2024"]) == 1, "Expected one 2024 round 24 race")
        require(len(results["abu_dhabi_2024_top3"]) == 3, "Expected three race result rows")
        require(results["mclaren_driver_entries_2024"], "Expected McLaren season entries")
    finally:
        connection.close()
    require(sha256(DB_PATH) == db_hash_before, "Database changed during read-only POC")

    report = {
        "scope": "Pinned F1DB desktop SQLite read-only POC; not Flutter, Android, UI, or application integration validation",
        "validated_at_utc": datetime.now(timezone.utc).isoformat(),
        "source": {
            "release": "v2026.22.0",
            "zip_url": "https://github.com/f1db/f1db/releases/download/v2026.22.0/f1db-sqlite.zip",
            "checksums_url": "https://github.com/f1db/f1db/releases/download/v2026.22.0/checksums_sha256.txt",
        },
        "artifacts": {
            "zip": {"path": str(ZIP_PATH), "bytes": ZIP_PATH.stat().st_size, "sha256": zip_sha256},
            "database": {"path": str(DB_PATH), "bytes": DB_PATH.stat().st_size, "sha256": db_hash_before},
            "zip_members": members,
            "official_checksum_matched": True,
            "zip_crc_valid": True,
        },
        "sqlite": {
            "python_sqlite_version": sqlite3.sqlite_version,
            "uri_mode": "ro",
            "query_only": True,
            "integrity_check": integrity,
            "table_count": len(tables),
            "tables": tables,
            "database_unchanged_after_queries": True,
        },
        "queries": {name: {"sql": sql, "rows": results[name]} for name, (sql, _) in queries.items()},
        "additional_queries": {
            "abu_dhabi_2024_top3": {
                "sql": "SELECT rd.position_number, d.full_name, c.full_name AS constructor, rd.race_time, rd.race_gap, rd.race_interval, rd.race_points FROM race_data rd JOIN race r ON r.id = rd.race_id JOIN driver d ON d.id = rd.driver_id JOIN constructor c ON c.id = rd.constructor_id WHERE r.year = 2024 AND r.round = 24 AND rd.type = 'RACE_RESULT' ORDER BY rd.position_display_order LIMIT 3",
                "rows": results["abu_dhabi_2024_top3"],
            }
        },
        "limitations": [
            "These checks demonstrate artifact integrity and desktop SQLite readability, not universal data accuracy.",
            "No Flutter asset packaging, Android SQLite opening, application repository, UI, migration, or device test was performed.",
            "No decision to bundle the full 74 MB database in the application has been made.",
            "The separately supplied Claude review attachment remains unread and is not cleared by this POC.",
        ],
        "status": "DESKTOP_SQLITE_POC_PASSED",
    }
    output.write_text(json.dumps(report, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(json.dumps({
        "status": report["status"],
        "zip_sha256": zip_sha256,
        "database_bytes": EXPECTED_DB_SIZE,
        "database_sha256": db_hash_before,
        "table_count": len(tables),
        "integrity_check": integrity,
        "season_range": results["season_range"][0],
        "output": str(output),
    }, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
