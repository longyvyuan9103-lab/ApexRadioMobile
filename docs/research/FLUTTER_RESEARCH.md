# Flutter 与 Android 基线研究

查阅日期：2026-12-02  
对应来源：`SOURCE_REGISTER.md` 的 SR-001 至 SR-010

## 1. 当前范围

本文只记录 Flutter/Dart SDK、Android 构建工具链、当前 Material 包配置和已有最小框架证据。Riverpod、Release、签名、真机及现代 Android 多版本适配仍需按需研究和验证。

## 2. 已核验事实

| 事项 | 事实与依据 | 状态 |
|---|---|---|
| Flutter 安装方式 | 官方手动安装说明包含 SDK 解压、用户 `Path` 配置和版本／Doctor 验证，见 SR-001。 | `FACTS_VERIFIED` |
| Flutter 当前安装版本 | 安装页反映 3.50，官方存在 `3.50.0` 标签，实际 SDK 为 Flutter 3.50.0、框架修订 `ab2912035e`，见 SR-001、SR-003。 | `FACTS_VERIFIED` |
| Flutter SDK 许可证 | 3.50.0 标签原始许可证为 Flutter Authors 的 BSD 3-Clause 文本，见 SR-005。 | `FACTS_VERIFIED` |
| Dart 版本 | 官方 Changelog 显示 Dart 3.14 于 2026-11-11 发布，实际 SDK 为 Dart 3.14.0，见 SR-006。 | `FACTS_VERIFIED` |
| Dart SDK 许可证 | 3.14.0 标签原始许可证为 Dart project authors 的 BSD 3-Clause 文本，见 SR-008。 | `FACTS_VERIFIED` |
| Flutter Android 配置 | 官方页面反映 Flutter 3.50，要求 API 36，并列出 Build-Tools、Command-line Tools、Emulator、Platform-Tools、CMake 和 NDK（Side by side），见 SR-002。 | `FACTS_VERIFIED` |
| AGP 9.3 系列矩阵 | 官方 9.3 页面列出最高 API 37、Gradle 最低／默认 9.5.0、Build Tools 最低／默认 36.0.0、默认 NDK 28.2.13676358、JDK 最低／默认 17，见 SR-009。 | `FACTS_VERIFIED` |
| 项目精确配置 | `android/settings.gradle.kts` 为 AGP 9.3.1、Kotlin 2.4.20；Wrapper 为 Gradle 9.5.0；实际 NDK 28.2.13676358、Build Tools 36.0.0、JDK 21.0.6。AGP／Gradle／Build Tools／NDK 与 SR-009 一致，JDK 高于最低 17。 | `FACTS_VERIFIED` |
| Material 解耦与迁移 | SR-010 说明 `material_ui` 包、导入路径和兼容桥。项目 `pubspec.yaml` 当前为 `material_ui: ^1.1.0`。 | `RESEARCHED`；包版本是否为最新及许可证原文待核验 |

Kotlin 2.4.20 与 AGP 9.3.1 的独立官方兼容矩阵本轮未单独核验；不得由成功构建反推所有版本组合均获官方支持。

## 3. 当前工程实施与 POC 证据

以下状态只适用于最小静态框架，证据位于 `docs/verification/flutter-framework/`：

| 项目 | 实际结果 | 状态 |
|---|---|---|
| 最小 Android Flutter 工程 | 已创建，入口、App 和静态首页分离，显式 Material 3。 | `IMPLEMENTED` |
| 静态分析 | `flutter analyze` 最终结果为 No issues found。 | `TESTED` |
| Widget 测试 | `flutter test` 两个测试通过，覆盖首页内容和 360 × 640 窄屏布局。 | `TESTED` |
| Debug APK | `flutter build apk --debug` 成功；产物哈希和日志已保存。 | `POC_PASSED` |
| x86_64 模拟器启动 | ADB 安装、`MainActivity` 启动、进程、窗口焦点、首页截图和日志检查已有证据。 | `POC_PASSED` |
| Android SDK 许可 | 新版工具曾提示 `--licenses` 不再需要；后续构建日志明确记录 Android SDK Platform 36 许可已接受。 | `FACTS_VERIFIED`（两种实际提示均已保留） |

这些结果不证明 Release、签名、真机、现代 Android 多版本或任何业务模块通过。

## 4. 来源冲突

- Flutter Windows Release JSON 的 `current_release.stable` 仍为 3.44.1，与安装页、官方 3.50.0 标签和实际 SDK 不一致。当前版本采用三者一致的证据，冲突完整登记于 SR-004 和来源冲突表。
- Dart 3.14.0 标签 `CHANGELOG.md` 仍写 `Unreleased`，与官方 Changelog 网页的 2026-11-11 发布记录不一致。不得把标签中的旧状态写成当前未发布，详见 SR-006、SR-007。

两处冲突的原因均未确认，不作猜测。

## 5. 后续按需研究

| 主题 | 需要核验的内容 | 当前状态 |
|---|---|---|
| Riverpod | 官方当前版本、状态模型、生命周期、测试方式及与核心状态机的适配；选定前不引入依赖。 | `RESEARCH_PENDING` |
| Release 与签名 | 官方签名、混淆／资源收缩、包名和发布产物要求。 | `RESEARCH_PENDING`／`POC_PENDING` |
| 真机与现代 Android | 目标 API、权限、后台限制、不同屏幕和系统版本、现有 logcat 提示的影响。 | `RESEARCH_PENDING`／`POC_PENDING` |
| `material_ui` | 锁定版本、Changelog、许可证原文和升级策略。 | `RESEARCH_PENDING` |
| Kotlin 兼容矩阵 | Kotlin 2.4.20 与当前 AGP 的官方精确依据。 | `RESEARCH_PENDING` |

## 6. 当前结论

Flutter/Dart 版本、SDK 许可证、Android 配置要求及 AGP 9.3 系列精确构建矩阵已有官方依据；最小 Debug 框架另有实际 POC 证据。可继续在该基线上开展业务设计，但不得把上述事实扩展解释为完整 App 或发布链路已验收。
