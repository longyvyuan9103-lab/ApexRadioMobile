# Apex Radio 项目交接与运行说明

更新日期：2026-12-03

## 1. 当前工程

- 正式根目录：`D:\ApexRadio`。
- Flutter 单工程，Android Studio 直接打开根目录；`android/` 是同一工程的 Android 模块。
- 应用 ID：`dev.apexradio.apex_radio`（开发占位，不是最终发布包名）。
- 当前版本：`0.1.0+1`。
- 底部四栏：首页、赛程、排名、TR 工作台。
- 当前实现包含 F1 赛程、分站详情、成绩、排名、新闻、图片、品牌首屏，以及 F1DB 历年赛季最小模块。
- 历年成绩页支持英文＋小字中文、紧凑行距和固定车手列；其余数据列可横向滑动。
- TR 真实播放、音频提取、Sherpa-ONNX ASR 和音视频离线翻译尚未完成，演示页不能当作真实识别结果。

## 2. 交接包内容

`ApexRadio-handoff-2026-12-03.zip` 包含：

- Flutter／Dart 源码：`lib/`、`test/`。
- Android／Gradle 工程：`android/`。
- 本地赛道和品牌资源：`assets/`。
- 协作规则、职责、决策和状态：`AGENTS.md`、`DECISIONS.md`、`PROJECT_STATE.md`、`SESSION_HANDOFF.md`。
- API／展示契约、研究资料、外部 AI 工作边界：`docs/`。
- 自动化测试、真实运行记录、截图和日志：`test/`、`docs/verification/`。
- 打包、品牌资源、赛道资料和 F1DB 校验脚本：`tool/`、`poc/f1db/`。
- 正式 Skills 与历史候选规则：`.kimi-code/`。

不包含：`.git`、Flutter／Android SDK、`.tooling/`、`.dart_tool/`、Gradle／IDE／构建缓存、`local.properties`、APK、F1DB 数据库、数据库 ZIP 和其他嵌套 ZIP。上述排除项用于避免本机路径、缓存和大型二进制进入源码交接包，不表示相关功能或证据被删除。

## 3. 必读的正式文档

1. `SESSION_HANDOFF.md`：当前状态、实测结果、恢复环境和下一阶段任务。
2. `PROJECT_STATE.md`：功能、架构、交付、缺口与开发顺序。
3. `AGENTS.md`：V1.1.4 核心职责、外部顾问、Git 和数据保护边界。
4. `DECISIONS.md`：D-001 至 D-022 正式技术与协作决策。
5. `docs/API_CONTRACT.md`：DRAFT v0.6，未冻结。
6. `docs/verification/f1db/ARCHIVE_UI_2026-12-03.md`：最新 UI 和 Android 验证。
7. `docs/verification/f1db/ARCHIVE_2026-12-03.md`：历年模块基础验证。

Gemini 仅是账号方便使用时的临时外部视觉与产品设计顾问；Grok 是非正式创意顾问。项目不依赖其持续参与，正式决策不得只保存在外部会话或交接包。

## 4. 已验证环境与命令

实际验证使用 Flutter 3.50.0 stable、Dart 3.14.0、Android Studio bundled JDK 和 Android SDK。源码包不包含这些工具，接收方需自行准备兼容环境。

```bash
flutter pub get
flutter analyze
flutter test -j 1 --timeout=30s
flutter build apk --debug --target lib/main.dart
```

Windows 当前工程使用项目专用环境：

```bash
export PUB_CACHE="D:\ApexRadio\.tooling\pub-cache"
export GRADLE_USER_HOME="D:\ApexRadio\.tooling\gradle-home"
export JAVA_HOME="C:\Program Files\Android\Android Studio\jbr"
export ANDROID_HOME="C:\Users\Lenovo\AppData\Local\Android\Sdk"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export PATH="D:\ApexRadio\.tooling\sdk\flutter\bin:$PATH"
```

这些是本机路径，不是接收方必须照搬的目录。不得把 `.tooling/` 缺失误认为源码不完整。

## 5. 安装与数据准备

当前正式 APK 单独交付：

- 文件：`ApexRadio-0.1.0-archive-ui-debug.apk`。
- 类型：Debug 可安装包，不是 Release 或正式签名发布包。
- 已在 Android 7.1.1／API 25 x86_64 模拟器安装并实测。

安装命令：

```bash
adb install --no-streaming -r ApexRadio-0.1.0-archive-ui-debug.apk
```

首次进入“赛程 → 历年赛季”后，点击“准备历年数据”。App 优先复用有效本地副本；没有有效副本时才下载固定官方 F1DB ZIP，校验并解压后只读查询。源码包不包含 74,235,904 字节数据库，也不需要在 `pubspec.yaml` 注册大型 F1DB Asset。

## 6. 当前验证事实

- `flutter analyze`：无问题。
- `flutter test -j 1 --timeout=30s`：110／110 通过。
- 正式 `lib/main.dart` Debug 构建成功。
- API 25 x86_64 模拟器安装成功；真实 F1DB 20 条正赛成绩完成固定车手列横滑复验。
- 未执行物理真机、现代 Android 多版本、iOS、Release、正式签名或完整独立验收。

## 7. 下一阶段 Flutter 任务（尚未开始）

1. 历年排位赛最小闭环：真实 Q1／Q2／Q3 数据、Mapper／Repository、复用分阶段成绩页和代表赛季实测。
2. 历年练习赛与冲刺赛：按上游真实类型分别接入，不用正赛记录伪造。
3. TR 真实链路垂直切片：本地视频播放、音频提取、Sherpa-ONNX 离线 ASR 和时间轴对齐，逐步独立验证。

## 8. 重新生成交接包

在工程根目录执行：

```bash
python tool/package_project.py
```

脚本会生成 `deliverables/ApexRadio-handoff-2026-12-03.zip`，检查 ZIP CRC、必需文件和排除项，并输出文件数、大小及 SHA-256。APK 和数据库不会被写入该源码包。
