#!/usr/bin/env python3
"""Validate and package the reviewed Gemini handoff without source code."""

from __future__ import annotations

import hashlib
import json
import re
import struct
import zipfile
from datetime import date
from pathlib import Path, PurePosixPath

ROOT = Path(__file__).resolve().parents[1]
HANDOFF = ROOT / "docs" / "ai-handoff" / "gemini"
ZIP_PATH = ROOT / "ApexRadio-Gemini-Handoff.zip"
SHA_PATH = ROOT / "ApexRadio-Gemini-Handoff-SHA256.txt"
PREFIX = PurePosixPath("ApexRadio-Gemini-Handoff")

REQUIRED_DOCS = [
    "README_FOR_GEMINI.md",
    "PRODUCT_OVERVIEW.md",
    "FEATURE_STATUS.md",
    "APP_INFORMATION_ARCHITECTURE.md",
    "UI_IMPLEMENTATION_AUDIT.md",
    "TECHNICAL_ARCHITECTURE_FOR_DESIGN.md",
    "VISUAL_IDENTITY.md",
    "UI_UX_DESIGN_CONSTRAINTS.md",
    "DESIGN_RESEARCH_TODO.md",
    "GEMINI_WORKING_RULES.md",
    "SCREENSHOT_INDEX.md",
    "ENGINEERING_BASELINE.md",
    "SECURITY_REVIEW.md",
    "SELF_REVIEW.md",
]
REQUIRED_SCREENSHOTS = [
    "current_brand_splash.png",
    "current_home.png",
    "current_event.png",
    "current_schedule.png",
    "current_standings.png",
    "current_media.png",
    "current_radio_cards.png",
]
SECRET_PATTERNS = {
    "private_key": re.compile(r"-----BEGIN (?:RSA |EC |OPENSSH )?PRIVATE KEY-----"),
    "aws_access_key": re.compile(r"\bAKIA[0-9A-Z]{16}\b"),
    "github_token": re.compile(r"\b(?:ghp|github_pat)_[A-Za-z0-9_]{20,}\b"),
    "google_api_key": re.compile(r"\bAIza[0-9A-Za-z_-]{30,}\b"),
    "generic_secret_assignment": re.compile(
        r"(?i)\b(?:api[_-]?key|access[_-]?token|password|secret)\b"
        r"\s*[:=]\s*[\"']?[A-Za-z0-9_+\-/=.-]{20,}"
    ),
}


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def png_dimensions(path: Path) -> tuple[int, int]:
    with path.open("rb") as handle:
        header = handle.read(24)
    if len(header) != 24 or header[:8] != b"\x89PNG\r\n\x1a\n" or header[12:16] != b"IHDR":
        raise ValueError(f"Invalid PNG: {path}")
    return struct.unpack(">II", header[16:24])


def fail_if(condition: bool, message: str) -> None:
    if condition:
        raise RuntimeError(message)


def main() -> None:
    fail_if(not HANDOFF.is_dir(), f"Missing handoff directory: {HANDOFF}")
    for name in REQUIRED_DOCS:
        fail_if(not (HANDOFF / name).is_file(), f"Missing required document: {name}")
    for name in REQUIRED_SCREENSHOTS:
        path = HANDOFF / "screenshots" / name
        fail_if(not path.is_file(), f"Missing required screenshot: {name}")
        fail_if(png_dimensions(path) != (1080, 2400), f"Unexpected PNG dimensions: {name}")
    fail_if((HANDOFF / "screenshots" / "current_video_player.png").exists(),
            "A real video player does not exist; refusing its screenshot")

    features = (HANDOFF / "FEATURE_STATUS.md").read_text(encoding="utf-8")
    for required in [
        "| 真实视频播放 | `PLANNED` |",
        "| Sherpa-ONNX 离线 ASR | `PLANNED` |",
        "| TR 音视频离线翻译 | `PLANNED` |",
        "| 历年赛季正式 UI | `PLANNED` |",
    ]:
        fail_if(required not in features, f"Feature boundary missing: {required}")
    visual = (HANDOFF / "VISUAL_IDENTITY.md").read_text(encoding="utf-8")
    for color in ["#080D16", "#202A36", "#35D6CE", "#FF7043", "#F2F5F8"]:
        fail_if(color not in visual, f"Brand color missing: {color}")

    candidates = sorted(
        [p for p in HANDOFF.rglob("*") if p.is_file() and p.suffix.lower() in {".md", ".png"}],
        key=lambda p: p.relative_to(HANDOFF).as_posix(),
    )
    fail_if(not candidates, "No package candidates found")
    findings: list[dict[str, str]] = []
    for path in candidates:
        fail_if(path.is_symlink(), f"Symlink not allowed: {path}")
        relative = path.relative_to(HANDOFF).as_posix()
        fail_if(any(part in {".git", ".tooling", ".dart_tool", "build", "__pycache__"}
                    for part in PurePosixPath(relative).parts), f"Excluded path: {relative}")
        if path.suffix.lower() == ".md":
            text = path.read_text(encoding="utf-8")
            for label, pattern in SECRET_PATTERNS.items():
                match = pattern.search(text)
                if match:
                    findings.append({"file": relative, "type": label})
    fail_if(bool(findings), "Potential secrets found: " + json.dumps(findings, ensure_ascii=False))

    files = candidates
    manifest_path = HANDOFF / "MANIFEST.json"
    entries = [
        {
            "path": path.relative_to(HANDOFF).as_posix(),
            "bytes": path.stat().st_size,
            "sha256": sha256(path),
        }
        for path in files
    ]
    manifest = {
        "schema": 1,
        "project": "Apex Radio",
        "purpose": "Independent Gemini visual and UI/UX design handoff",
        "created": date.today().isoformat(),
        "application_version": "0.1.0+1",
        "git_baseline": "main; no commits yet; working-tree snapshot",
        "source_entrypoint": "lib/main.dart",
        "screenshot_device": "ApexRadio_API_25_x64 / emulator-5554 / Android API 25 / 1080x2400",
        "contains_full_source": False,
        "security_scan": {
            "status": "passed",
            "patterns": sorted(SECRET_PATTERNS),
            "findings": findings,
            "note": "Pattern scanning supplements, not replaces, manual review.",
        },
        "file_count_excluding_manifest": len(entries),
        "files": entries,
    }
    manifest_path.write_text(json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    files = [*files, manifest_path]

    with zipfile.ZipFile(ZIP_PATH, "w", compression=zipfile.ZIP_DEFLATED, compresslevel=9) as archive:
        for path in files:
            relative = PurePosixPath(path.relative_to(HANDOFF).as_posix())
            archive.write(path, (PREFIX / relative).as_posix())
    with zipfile.ZipFile(ZIP_PATH, "r") as archive:
        fail_if(archive.testzip() is not None, "ZIP CRC validation failed")
        fail_if(len(archive.infolist()) != len(files), "ZIP entry count mismatch")

    zip_hash = sha256(ZIP_PATH)
    SHA_PATH.write_text(f"{zip_hash}  {ZIP_PATH.name}\n", encoding="ascii")
    result = {
        "zip": str(ZIP_PATH),
        "sha256_file": str(SHA_PATH),
        "files": len(files),
        "markdown": sum(path.suffix.lower() == ".md" for path in files),
        "screenshots": sum(path.suffix.lower() == ".png" for path in files),
        "bytes": ZIP_PATH.stat().st_size,
        "sha256": zip_hash,
        "zip_crc": "passed",
        "security_scan": "passed",
    }
    print(json.dumps(result, ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
