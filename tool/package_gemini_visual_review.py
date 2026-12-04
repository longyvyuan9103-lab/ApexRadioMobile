#!/usr/bin/env python3
"""Build and validate the minimal Gemini visual-review handoff.

This script copies only allowlisted UI sources and resources. It never includes
the full project, Android project, tests, databases, APKs, caches or VCS data.
"""

from __future__ import annotations

import hashlib
import json
import re
import shutil
import sys
import zipfile
from datetime import datetime
from pathlib import Path

from PIL import Image

ROOT = Path(__file__).resolve().parents[1]
OUT_PARENT = ROOT / "docs" / "ai-handoff" / "gemini"
STAGE = OUT_PARENT / "ApexRadio-Gemini-Visual-Review-2026-12-03"
ZIP_PATH = OUT_PARENT / "ApexRadio-Gemini-Visual-Review-2026-12-03.zip"
EXTERNAL_HASH = OUT_PARENT / "ApexRadio-Gemini-Visual-Review-2026-12-03-SHA256.txt"
ARCHIVE_ROOT = "ApexRadio-Gemini-Visual-Review"

DART_SOURCES = [
    "lib/app.dart",
    "lib/pages/main_shell.dart",
    "lib/pages/brand_splash_page.dart",
    "lib/pages/home_page.dart",
    "lib/pages/news_page.dart",
    "lib/pages/schedule_page.dart",
    "lib/pages/race_detail_page.dart",
    "lib/pages/session_result_page.dart",
    "lib/pages/archive_page.dart",
    "lib/pages/paddock_page.dart",
    "lib/pages/media_page.dart",
    "lib/pages/transcript_demo_page.dart",
    "lib/widgets/app_scroll_view.dart",
    "lib/widgets/app_refresh_indicator.dart",
    "lib/widgets/common.dart",
    "lib/widgets/news_cards.dart",
    "lib/widgets/race_summary_card.dart",
    "lib/widgets/race_time.dart",
    "lib/widgets/race_session_highlights.dart",
    "lib/widgets/circuit_outline.dart",
    "lib/widgets/network_media.dart",
    "lib/widgets/media_viewer.dart",
    "lib/widgets/driver_editorial_gallery.dart",
    "lib/widgets/season_performance_section.dart",
    "lib/widgets/bilingual_text.dart",
    "lib/widgets/race_display.dart",
    "lib/widgets/source_badge.dart",
    "lib/widgets/data_states.dart",
    "lib/data/schedule_controller.dart",
    "lib/data/news_controller.dart",
    "lib/data/news_localization_controller.dart",
    "lib/data/media_library_controller.dart",
    "lib/data/media_picker.dart",
]

REQUIRED_DOCS = [
    "README_FOR_GEMINI.md",
    "GEMINI_VISUAL_REVIEW_PROMPT.md",
    "product/PRODUCT_OVERVIEW.md",
    "product/FEATURE_STATUS.md",
    "product/APP_INFORMATION_ARCHITECTURE.md",
    "design/VISUAL_IDENTITY.md",
    "design/UI_UX_DESIGN_CONSTRAINTS.md",
    "engineering/ENGINEERING_BASELINE.md",
    "engineering/UI_IMPLEMENTATION_AUDIT.md",
    "screenshots/SCREENSHOT_INDEX.md",
    "concepts/README.md",
]

ALLOWED_SUFFIXES = {".md", ".dart", ".yaml", ".png", ".json", ".txt"}
TEXT_SUFFIXES = {".md", ".dart", ".yaml", ".json", ".txt"}
FORBIDDEN_PARTS = {".git", ".dart_tool", "build", ".tooling", "android", "test"}

SECRET_PATTERNS = {
    "private_key_or_certificate": re.compile(
        r"-----BEGIN (?:[A-Z ]*PRIVATE KEY|CERTIFICATE)-----"
    ),
    "common_cloud_api_key": re.compile(r"\bAIza[0-9A-Za-z_-]{35}\b"),
    "github_token": re.compile(
        r"\b(?:gh[pousr]_[A-Za-z0-9]{30,}|github_pat_[A-Za-z0-9_]{40,})\b"
    ),
    "common_bearer_secret": re.compile(
        r"\b(?:sk-[A-Za-z0-9]{32,}|xox[baprs]-[A-Za-z0-9-]{20,})\b"
    ),
    "jwt": re.compile(
        r"\beyJ[A-Za-z0-9_-]{12,}\.[A-Za-z0-9_-]{12,}\.[A-Za-z0-9_-]{12,}\b"
    ),
    "credential_assignment": re.compile(
        r"(?i)\b(?:password|passwd|api[_-]?key|access[_-]?token|"
        r"refresh[_-]?token|client[_-]?secret)\s*[:=]\s*"
        r"['\"][^'\"]{8,}['\"]"
    ),
    "windows_local_path": re.compile(
        r"(?i)(?<![A-Za-z0-9])[A-Z]:[\\/](?:Users|Windows|Program Files|"
        r"KimiData|ApexRadio)(?:[\\/]|$)"
    ),
    "unix_user_path": re.compile(r"(?:/Users/[^/]+/|/home/[^/]+/)"),
    "local_or_private_address": re.compile(
        r"\b(?:127\.0\.0\.1|localhost|10(?:\.\d{1,3}){3}|"
        r"192\.168(?:\.\d{1,3}){2})\b"
    ),
}


def sha256(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for chunk in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(chunk)
    return digest.hexdigest()


def relative_files() -> list[Path]:
    return sorted(
        (path for path in STAGE.rglob("*") if path.is_file()),
        key=lambda path: path.relative_to(STAGE).as_posix(),
    )


def copy_sources() -> list[str]:
    copied = []
    for relative in DART_SOURCES:
        source = ROOT / relative
        if not source.is_file():
            raise RuntimeError(f"Missing allowlisted source: {relative}")
        target = STAGE / "engineering" / "source" / relative
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(source, target)
        if sha256(source) != sha256(target):
            raise RuntimeError(f"Source copy hash mismatch: {relative}")
        copied.append(relative)

    for relative in ["pubspec.yaml", "assets/branding/apex_splash.png"]:
        source = ROOT / relative
        if not source.is_file():
            raise RuntimeError(f"Missing required source/resource: {relative}")
        target = STAGE / "engineering" / "source" / relative
        target.parent.mkdir(parents=True, exist_ok=True)
        shutil.copy2(source, target)
        if sha256(source) != sha256(target):
            raise RuntimeError(f"Copy hash mismatch: {relative}")
    return copied


def validate_layout() -> None:
    missing = [relative for relative in REQUIRED_DOCS if not (STAGE / relative).is_file()]
    if missing:
        raise RuntimeError(f"Missing required documents: {missing}")
    screenshots = list((STAGE / "screenshots").glob("*.png"))
    if len(screenshots) != 18:
        raise RuntimeError(f"Expected 18 screenshots, found {len(screenshots)}")
    for screenshot in screenshots:
        with Image.open(screenshot) as image:
            if image.size != (1080, 2400) or image.format != "PNG":
                raise RuntimeError(f"Unexpected screenshot format/size: {screenshot.name}")
            image.verify()

    for path in relative_files():
        relative = path.relative_to(STAGE)
        if path.suffix.lower() not in ALLOWED_SUFFIXES:
            raise RuntimeError(f"Disallowed file type: {relative}")
        if any(part in FORBIDDEN_PARTS for part in relative.parts):
            raise RuntimeError(f"Forbidden project content: {relative}")
        if path.suffix.lower() in {".zip", ".apk", ".db", ".sqlite", ".pem", ".key"}:
            raise RuntimeError(f"Forbidden binary or credential file: {relative}")


def scan_sensitive_content() -> dict[str, int]:
    findings = {name: 0 for name in SECRET_PATTERNS}
    for path in relative_files():
        if path.suffix.lower() not in TEXT_SUFFIXES:
            continue
        text = path.read_text(encoding="utf-8")
        for name, pattern in SECRET_PATTERNS.items():
            count = len(pattern.findall(text))
            findings[name] += count
    return findings


def write_security_report(findings: dict[str, int]) -> None:
    total = sum(findings.values())
    status = "未发现高置信敏感内容命中" if total == 0 else "发现命中，已阻止打包"
    report = f"""# 安全检查与脱敏报告

检查日期：2026-12-03  
结果：{status}。

## 范围与方法

- 只复制脚本明确列出的 UI 页面、Theme、公共组件、直接交互 Controller、`pubspec.yaml` 和一张品牌资源。
- 对全部 Markdown、Dart、YAML、JSON 和 TXT 逐文件读取内容，而非只按文件名过滤。
- 检查私钥／证书块、常见云 API Key、GitHub Token、常见 Bearer Secret、JWT、凭据赋值、本机 Windows／Unix 用户路径，以及本机回环／私有服务地址。
- 检查文件类型和目录，排除完整工程、Android、测试、数据库、APK、ZIP、Git、构建缓存、Python 环境和无关媒体。
- 对 18 张 PNG 逐一解码，核对格式和 1080 × 2400 尺寸；未检查或改写像素内容。
- 报告只记录规则类别与命中总数，不输出任何敏感原文。

## 命中统计

| 类别 | 命中数 |
|---|---:|
"""
    for name, count in findings.items():
        report += f"| `{name}` | {count} |\n"
    report += f"""
## 脱敏处理

本包采用“最小 Allowlist＋不包含敏感配置”的方式，没有对源码做删行或改写；33 个 Dart 文件、`pubspec.yaml` 和品牌 PNG 均与当前正式工作区对应文件逐字节一致。未纳入本机配置、个人目录、账号信息或凭据文件，因此不需要伪造替换值来保持 UI 上下文。

## 尚存限制

自动规则不能证明绝对不存在所有业务秘密或个人信息，也不能判断远程新闻和人物图片的再分发许可。截图保留真实新闻、车手和车队公开内容，未包含用户私人文件。外部顾问仍只能将资料用于本次视觉审查，不应二次上传无关内容。
"""
    (STAGE / "SECURITY_SANITIZATION_REPORT.md").write_text(report, encoding="utf-8")


def write_manifest() -> None:
    entries = []
    for path in relative_files():
        if path.name in {"MANIFEST.json", "SHA256SUMS.txt"}:
            continue
        relative = path.relative_to(STAGE).as_posix()
        if relative.startswith("engineering/source/"):
            category = "ui_source_or_resource"
        elif relative.startswith("screenshots/") and path.suffix == ".png":
            category = "runtime_screenshot"
        elif path.suffix == ".md":
            category = "review_document"
        else:
            category = "package_metadata"
        entries.append(
            {
                "path": relative,
                "category": category,
                "bytes": path.stat().st_size,
                "sha256": sha256(path),
                **(
                    {
                        "captured_at": datetime.fromtimestamp(
                            path.stat().st_mtime
                        ).astimezone().isoformat(timespec="seconds")
                    }
                    if category == "runtime_screenshot"
                    else {}
                ),
            }
        )
    manifest = {
        "package": ZIP_PATH.name,
        "created_for": "Gemini temporary external visual and product design review",
        "application_version": "0.1.0+1",
        "workspace_baseline": "2026-12-03; main has no commits",
        "source_copy_policy": "allowlist; byte-identical copies; not independently buildable",
        "runtime_environment": {
            "device": "ApexRadio_API_25_x64 / emulator-5554",
            "android": "7.1.1 / API 25 / x86_64",
            "resolution": [1080, 2400],
            "density_dpi": 420,
        },
        "counts": {
            "dart_sources": len(DART_SOURCES),
            "runtime_screenshots": 18,
            "review_documents_including_this_report_set": 12,
        },
        "files": entries,
    }
    (STAGE / "MANIFEST.json").write_text(
        json.dumps(manifest, ensure_ascii=False, indent=2) + "\n", encoding="utf-8"
    )


def write_sums() -> None:
    lines = [
        f"{sha256(path)}  {path.relative_to(STAGE).as_posix()}"
        for path in relative_files()
        if path.name != "SHA256SUMS.txt"
    ]
    (STAGE / "SHA256SUMS.txt").write_text(
        "\n".join(lines) + "\n", encoding="utf-8", newline="\n"
    )


def create_and_verify_zip() -> dict[str, object]:
    if ZIP_PATH.exists():
        raise RuntimeError(f"Refusing to overwrite existing delivery: {ZIP_PATH.name}")
    files = relative_files()
    with zipfile.ZipFile(ZIP_PATH, "x", compression=zipfile.ZIP_DEFLATED) as archive:
        for path in files:
            relative = path.relative_to(STAGE).as_posix()
            archive.write(path, f"{ARCHIVE_ROOT}/{relative}")

    with zipfile.ZipFile(ZIP_PATH) as archive:
        bad = archive.testzip()
        if bad is not None:
            raise RuntimeError(f"ZIP CRC failed: {bad}")
        names = archive.namelist()
        if len(names) != len(files):
            raise RuntimeError("ZIP file count mismatch")
        for required in REQUIRED_DOCS + [
            "SECURITY_SANITIZATION_REPORT.md",
            "MANIFEST.json",
            "SHA256SUMS.txt",
        ]:
            if f"{ARCHIVE_ROOT}/{required}" not in names:
                raise RuntimeError(f"ZIP missing required file: {required}")
        forbidden_suffixes = (".apk", ".db", ".sqlite", ".zip", ".pem", ".key")
        if any(name.lower().endswith(forbidden_suffixes) for name in names):
            raise RuntimeError("ZIP contains forbidden binary")
        for name in names:
            parts = Path(name).parts
            if any(part in FORBIDDEN_PARTS for part in parts):
                raise RuntimeError(f"ZIP contains forbidden directory: {name}")

    zip_hash = sha256(ZIP_PATH)
    EXTERNAL_HASH.write_text(
        f"{zip_hash}  {ZIP_PATH.name}\n", encoding="utf-8", newline="\n"
    )
    files = relative_files()
    return {
        "zip": str(ZIP_PATH.relative_to(ROOT)),
        "bytes": ZIP_PATH.stat().st_size,
        "sha256": zip_hash,
        "file_count": len(files),
        "documents": sum(path.suffix == ".md" for path in files),
        "screenshots": sum(
            path.suffix == ".png" and path.parent.name == "screenshots" for path in files
        ),
        "dart_sources": sum(path.suffix == ".dart" for path in files),
        "source_config_files": sum(path.name == "pubspec.yaml" for path in files),
        "brand_resources": sum(path.name == "apex_splash.png" for path in files),
        "crc": "PASS",
        "required_files": "PASS",
        "excluded_content": "PASS",
        "sensitive_content_scan": "PASS",
        "source_hash_comparison": "PASS",
    }


def main() -> int:
    if not STAGE.is_dir():
        raise RuntimeError("Staging directory with authored documents is missing")
    copy_sources()
    validate_layout()
    findings = scan_sensitive_content()
    if sum(findings.values()):
        write_security_report(findings)
        print(json.dumps(findings, indent=2), file=sys.stderr)
        raise RuntimeError("Sensitive-content scan blocked packaging")
    write_security_report(findings)
    write_manifest()
    validate_layout()
    final_findings = scan_sensitive_content()
    if sum(final_findings.values()):
        print(json.dumps(final_findings, indent=2), file=sys.stderr)
        raise RuntimeError("Final sensitive-content scan blocked packaging")
    write_sums()
    validate_layout()
    result = create_and_verify_zip()
    print(json.dumps(result, ensure_ascii=False, indent=2))
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
