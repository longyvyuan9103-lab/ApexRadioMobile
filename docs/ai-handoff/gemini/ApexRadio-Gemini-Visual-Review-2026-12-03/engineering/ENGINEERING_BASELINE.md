# 工程核查基线

核查日期：2026-12-03  
应用版本：`0.1.0+1`

## 路径与版本控制

- 正式工程是单一 Flutter 工程，应用 ID 为 `dev.apexradio.apex_radio`，该 ID 是开发占位，不是最终发布包名。
- 分支为 `main`，尚无提交；正式文件为未跟踪工作区状态。本包只能对应当前工作区快照，不能编造 Commit。
- 本轮没有提交、推送、历史重写，也没有修改 Flutter 业务源码、API、Domain 或数据库。
- 历史 `ApexRadio-Gemini-Handoff.zip` 保持不动，本包是独立的新快照。

## Flutter 与依赖

实际运行：`Flutter 3.50.0 stable`、`Dart 3.14.0`。`pubspec.yaml` SDK 约束为 `^3.14.0`。

直接依赖：`material_ui ^1.1.0`、`file_picker ^13.3.3`、`xml ^7.1.0`、`url_launcher ^6.3.2`、`timezone ^0.11.2`、`html ^0.15.7`、`google_mlkit_translation ^1.0.3`、`cached_network_image ^4.1.1`、`sqflite 2.4.6`、`path 1.9.1`。

- 状态管理：有状态 Widget、`ChangeNotifier` Controller、`AnimatedBuilder`；没有 Riverpod。
- 导航：`NavigationBar`＋`IndexedStack`，二级页 `Navigator.push(MaterialPageRoute(...))`；没有 GoRouter。
- 正式入口：`lib/main.dart`。两个 F1DB POC 使用独立入口，不属于本包产品页面。
- 本地 Asset 只注册 `assets/circuits/` 与 `assets/branding/`；大型 F1DB 不注册为 Asset。
- 没有自定义字体、生产后端、本地 Web 端口、视频播放器、FFmpeg、Sherpa-ONNX、Rive 或 Lottie。

## Android 基线

既有工程记录：Gradle 9.5.0、AGP 9.3.1、Kotlin 2.4.20、NDK 28.2.13676358，Kotlin／Java 编译目标 JVM 17。Android Studio 打开工程根目录，`android/` 是同一工程模块。

本轮实际截图环境：

- AVD：`ApexRadio_API_25_x64`，`emulator-5554`。
- Android 7.1.1／API 25，x86_64。
- 1080 × 2400 像素，420 dpi。
- 正式应用通过包名启动，未使用 POC 入口。

运行基准为此前由正式 `lib/main.dart` 构建的 Debug APK，SHA-256：`8671b3ab787493cc5aff555f1b50bff5793672344100a6c89215f33fd3894fc2`。本轮没有重新构建或把 Debug 包描述为 Release。

## 既有验证记录

- `flutter analyze`：`No issues found!`。
- `flutter test -j 1 --timeout=30s`：110／110 通过。
- 正式 Debug 构建成功，指定 API 25 模拟器安装与历年固定列横滑实测通过。
- 上述是此前最近完整回归结果；本轮资料制作只重新运行 App、采集并实际查看截图，没有重新执行全量分析、测试或构建。

## 本包源码边界

`engineering/source/` 只包含视觉审查需要的页面、Theme、公共组件和直接交互控制代码，以及 `pubspec.yaml`。它能说明布局、样式与交互，但不是完整可构建工程；未包含完整数据层、Domain、Android、测试和资源。

## 不得外推

未验证物理真机、现代 Android 多版本、iOS、Release、正式签名、不同真实屏幕、全面可访问性或重要阶段独立验收。真实 TR 技术栈、通用新闻翻译质量、历年其他赛段和生产数据库／迁移仍未完成。
