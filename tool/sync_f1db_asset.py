"""Validate and sync the pinned F1DB database into the temporary POC asset."""
from __future__ import annotations

import hashlib
import json
import os
from datetime import datetime, timezone
from pathlib import Path
import zipfile

ROOT = Path(__file__).resolve().parents[1]
SOURCE_DIR = ROOT / "poc" / "f1db"
SOURCE_DB = SOURCE_DIR / "f1db.db"
SOURCE_ZIP = SOURCE_DIR / "f1db-sqlite.zip"
CHECKSUMS = SOURCE_DIR / "checksums_sha256.txt"
OUTPUT_DIR = ROOT / "assets" / "f1db"
OUTPUT_DB = OUTPUT_DIR / "f1db-v2026.22.0.db"
EXPECTED_ZIP_HASH = "63baf8bf3c21743f940b8640e14aecc80fe3f4227e9f47b4343571b249e77bf7"
EXPECTED_DB_HASH = "1703ff219124a07b440112df211c00b2b1d86a72e5a2de181eb608c347f8fcfc"
EXPECTED_DB_SIZE = 74_235_904


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as source:
        for chunk in iter(lambda: source.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def require(condition: bool, message: str) -> None:
    if not condition:
        raise RuntimeError(message)


def main() -> None:
    official = {
        name: value
        for value, name in (
            line.split(maxsplit=1)
            for line in CHECKSUMS.read_text(encoding="utf-8").splitlines()
            if line.strip()
        )
    }
    require(official.get("f1db-sqlite.zip") == EXPECTED_ZIP_HASH, "Official ZIP checksum mismatch")
    require(sha256(SOURCE_ZIP) == EXPECTED_ZIP_HASH, "Local ZIP checksum mismatch")
    with zipfile.ZipFile(SOURCE_ZIP) as archive:
        members = [(item.filename, item.file_size) for item in archive.infolist()]
        require(members == [("f1db.db", EXPECTED_DB_SIZE)], "Unexpected ZIP members")
        require(archive.testzip() is None, "ZIP CRC validation failed")
    require(SOURCE_DB.stat().st_size == EXPECTED_DB_SIZE, "Database size mismatch")
    require(sha256(SOURCE_DB) == EXPECTED_DB_HASH, "Database checksum mismatch")

    OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    temporary = OUTPUT_DIR / f"{OUTPUT_DB.name}.syncing"
    with SOURCE_DB.open("rb") as source, temporary.open("wb") as target:
        for chunk in iter(lambda: source.read(1024 * 1024), b""):
            target.write(chunk)
        target.flush()
        os.fsync(target.fileno())
    require(temporary.stat().st_size == EXPECTED_DB_SIZE, "Copied asset size mismatch")
    require(sha256(temporary) == EXPECTED_DB_HASH, "Copied asset checksum mismatch")
    os.replace(temporary, OUTPUT_DB)

    manifest = {
        "release": "v2026.22.0",
        "commit": "4e06358bab6493eec219e9479283cced5f40c8e3",
        "asset": "assets/f1db/f1db-v2026.22.0.db",
        "database_bytes": EXPECTED_DB_SIZE,
        "database_sha256": EXPECTED_DB_HASH,
        "zip_sha256": EXPECTED_ZIP_HASH,
        "license": "CC BY 4.0",
        "authors": "Marcel Overdijk and F1DB contributors",
        "project_url": "https://github.com/f1db/f1db",
        "license_url": "https://creativecommons.org/licenses/by/4.0/",
        "modification": "Unmodified upstream SQLite database copied as a temporary technical POC asset",
        "synced_at_utc": datetime.now(timezone.utc).isoformat(),
    }
    (OUTPUT_DIR / "manifest.json").write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )
    print(json.dumps({"status": "SYNC_OK", **manifest}, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
