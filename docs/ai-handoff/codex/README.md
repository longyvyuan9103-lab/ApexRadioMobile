# Apex Radio 当前工作副本说明

日期：2026-12-04

## 1. 工作区性质

- 当前 Codex 工作区：`E:\Apex Radio`
- 原始正式工程：`D:\ApexRadio`
- 本次工作从原工程复制到独立工作区后继续，未修改原始正式工程。
- 工作开始前的源码备份：`E:\Apex Radio\_backups\source-snapshot-2026-12-04`

本工作副本用于独立 UI/UX 深化和验证，不等同于正式工程决策或发布验收。

## 2. 本次交付内容

- Flutter 源码与测试：`lib/`、`test/`
- Android 工程：`android/`
- 本地资源：`assets/`
- 项目正式文档和验证记录：`docs/`
- F1DB POC 与工具：`poc/`、`tool/`
- 协作规则：`AGENTS.md`、`.kimi-code/`
- 当前 Debug APK：压缩包内 `bin/ApexRadio-0.1.0-race-photo-debug.apk`
- 本次实机截图和 UI XML：压缩包内 `artifacts/codex/2026-12-04/`

## 3. 建议阅读顺序

1. `README.md`
2. `docs/ai-handoff/codex/PROJECT_CHANGES_2026-12-04.md`
3. `SESSION_HANDOFF.md`
4. `PROJECT_STATE.md`
5. `DECISIONS.md`
6. `docs/API_CONTRACT.md`
7. `docs/verification/`

原有正式文档中的正式根目录、工作流和协作职责仍以 `AGENTS.md` 为准。`docs/ai-handoff/codex/` 仅说明当前隔离工作副本的实际修改与验证。

## 4. 当前验证状态

- `flutter analyze`：无问题
- `flutter test -j 1 --timeout=30s`：118/118 通过
- Android：API 25 x86_64 模拟器 `ApexRadio_API_25_x64`
- APK 已安装并完成冷启动、页面切换、历年本地数据库和断网旧内容保留验证
- Flutter 日志未发现异常
- 当前 Debug APK SHA-256：
  `786756319319172D619C6D93662EDDC5805FAB092AF56ACA707AAA326892D048`

## 5. 排除内容

项目压缩包不包含以下可重建或仅限本机的缓存：

- `.tooling/`
- `.dart_tool/`
- `build/`
- `.idea/`
- `android/.gradle/`
- `android/build/`
- 原始工作区备份 `_backups/`
- `deliverables/` 中历史 APK 和其他历史交接包
- `artifacts/` 中为校验安装包而复制的 APK 副本

压缩包已经单独放入当前 Debug APK，因此不需要复制上述历史交付目录。

