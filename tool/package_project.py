"""Create and verify a source-only Apex Radio project archive."""

from __future__ import annotations

import hashlib
from pathlib import Path
import zipfile

ROOT = Path(__file__).resolve().parents[1]
OUTPUT = ROOT / "deliverables" / "ApexRadio-handoff-2026-12-03.zip"
ROOT_FILES = {
    ".gitignore",
    ".metadata",
    "AGENTS.md",
    "DECISIONS.md",
    "PROJECT_STATE.md",
    "README.md",
    "SESSION_HANDOFF.md",
    "analysis_options.yaml",
    "pubspec.lock",
    "pubspec.yaml",
}
SOURCE_DIRS = (
    ".kimi-code",
    "android",
    "assets",
    "docs",
    "lib",
    "poc",
    "test",
    "tool",
)
EXCLUDED_PARTS = {
    ".git",
    ".dart_tool",
    ".gradle",
    ".idea",
    ".cxx",
    ".tooling",
    "build",
    "deliverables",
    "__pycache__",
}
EXCLUDED_FILES = {"local.properties", ".DS_Store"}
EXCLUDED_SUFFIXES = (".apk", ".db", ".zip", ".iml", ".pyc")
REQUIRED_ENTRIES = {
    "ApexRadio/pubspec.yaml",
    "ApexRadio/lib/main.dart",
    "ApexRadio/android/gradlew.bat",
    "ApexRadio/android/gradle/wrapper/gradle-wrapper.properties",
    "ApexRadio/README.md",
    "ApexRadio/AGENTS.md",
    "ApexRadio/PROJECT_STATE.md",
    "ApexRadio/SESSION_HANDOFF.md",
    "ApexRadio/DECISIONS.md",
    "ApexRadio/docs/API_CONTRACT.md",
    "ApexRadio/docs/verification/real-data/VERIFICATION_2026-12-03.md",
    "ApexRadio/docs/verification/real-data/SELF_REVIEW_2026-12-03.md",
    "ApexRadio/docs/verification/f1db/POC_2026-12-03.md",
    "ApexRadio/docs/verification/f1db/POC_2026-12-03.json",
    "ApexRadio/docs/research/F1DB_MOBILE_POC.md",
    "ApexRadio/lib/pages/brand_splash_page.dart",
    "ApexRadio/test/brand_splash_page_test.dart",
    "ApexRadio/assets/branding/apex_splash.png",
    "ApexRadio/docs/verification/branding/VERIFICATION_2026-12-03.md",
    "ApexRadio/lib/poc/f1db_poc_main.dart",
    "ApexRadio/lib/poc/f1db_download_poc_main.dart",
    "ApexRadio/lib/data/f1db/f1db_asset_installer.dart",
    "ApexRadio/lib/data/f1db/f1db_poc_repository.dart",
    "ApexRadio/lib/data/f1db/f1db_download_repository.dart",
    "ApexRadio/lib/poc/f1db_download_poc_page.dart",
    "ApexRadio/test/f1db_download_repository_test.dart",
    "ApexRadio/test/f1db_download_poc_page_test.dart",
    "ApexRadio/assets/f1db/manifest.json",
    "ApexRadio/tool/sync_f1db_asset.py",
    "ApexRadio/docs/verification/f1db/ANDROID_POC_2026-12-03.md",
    "ApexRadio/docs/verification/f1db/ANDROID_POC_2026-12-03.json",
    "ApexRadio/docs/verification/f1db/DOWNLOAD_POC_PLAN_2026-12-03.md",
    "ApexRadio/docs/verification/f1db/DOWNLOAD_POC_2026-12-03.md",
    "ApexRadio/docs/verification/f1db/DOWNLOAD_POC_2026-12-03.json",
    "ApexRadio/docs/verification/f1db/ARCHIVE_2026-12-03.md",
    "ApexRadio/docs/verification/f1db/ARCHIVE_UI_2026-12-03.md",
    "ApexRadio/docs/verification/f1db/archive-ui-final-results.png",
    "ApexRadio/docs/verification/f1db/archive-ui-final-horizontal.png",
    "ApexRadio/lib/widgets/bilingual_text.dart",
    "ApexRadio/lib/pages/session_result_page.dart",
    "ApexRadio/test/display_name_catalog_test.dart",
    "ApexRadio/poc/f1db/validate_f1db.py",
    "ApexRadio/poc/f1db/schema-inspection.json",
    "ApexRadio/docs/ai-handoff/gemini/GEMINI_WORKING_RULES.md",
}


def included(path: Path) -> bool:
    relative = path.relative_to(ROOT)
    if any(part in EXCLUDED_PARTS for part in relative.parts):
        return False
    return path.name not in EXCLUDED_FILES and path.suffix not in EXCLUDED_SUFFIXES


def source_files() -> list[Path]:
    files = [ROOT / name for name in sorted(ROOT_FILES) if (ROOT / name).is_file()]
    for directory in SOURCE_DIRS:
        files.extend(
            path
            for path in (ROOT / directory).rglob("*")
            if path.is_file() and included(path)
        )
    return sorted(set(files), key=lambda path: path.as_posix())


def main() -> None:
    files = source_files()
    OUTPUT.parent.mkdir(exist_ok=True)
    with zipfile.ZipFile(
        OUTPUT, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=6, allowZip64=True
    ) as archive:
        for path in files:
            archive.write(path, Path("ApexRadio") / path.relative_to(ROOT))

    with zipfile.ZipFile(OUTPUT) as archive:
        bad_file = archive.testzip()
        if bad_file is not None:
            raise RuntimeError(f"ZIP CRC verification failed: {bad_file}")
        entries = set(archive.namelist())
        missing = REQUIRED_ENTRIES - entries
        if missing:
            raise RuntimeError(f"ZIP is missing required files: {sorted(missing)}")
        forbidden = [
            name
            for name in entries
            if any(part in EXCLUDED_PARTS for part in Path(name).parts)
            or name.endswith(EXCLUDED_SUFFIXES)
        ]
        if forbidden:
            raise RuntimeError(f"ZIP contains excluded files: {forbidden[:10]}")

    digest = hashlib.sha256(OUTPUT.read_bytes()).hexdigest()
    print(f"ZIP={OUTPUT}")
    print(f"FILES={len(files)}")
    print(f"BYTES={OUTPUT.stat().st_size}")
    print(f"SHA256={digest}")
    print("ZIP_TEST=PASS")


if __name__ == "__main__":
    main()
