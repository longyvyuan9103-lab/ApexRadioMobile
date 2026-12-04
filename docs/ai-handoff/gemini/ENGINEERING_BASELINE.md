# 工程核查基线

核查日期：2026-12-03

## 1. 路径与 Git

- 实际工作目录：`D:\ApexRadio`，目录可读取。
- 分支：`main`。
- `git status --short --branch` 返回 `## No commits yet on main`，工程文件为未跟踪状态。
- 最近提交：不存在，因此本资料包只能对应“2026-12-03 工作区快照 + 应用版本 0.1.0+1”，不能编造 Commit。
- 本轮未提交、未推送、未重写历史，未修改 Flutter 业务源码。

## 2. 工程结构

- 有 `pubspec.yaml`、`lib/`、`android/`、`assets/`、`test/`、`docs/`、`tool/` 和独立 `poc/`。
- 无 `ios/` 目录。
- `lib/main.dart` 是正式入口；`lib/f1db_poc_main.dart` 与 `lib/f1db_download_poc_main.dart` 是独立技术 POC 入口。
- 本地 Asset 注册仅 `assets/circuits/` 与 `assets/branding/`；大型 F1DB 未注册进正式 App。
- 无自定义字体文件或声明。

## 3. 构建与运行

- 本次正式入口 Debug 构建成功，安装到现有 `emulator-5554` 成功。
- 使用现有模拟器，没有重复启动。
- 本次截图页面与边界见 `SCREENSHOT_INDEX.md`。
- 最近全量自动化证据来自 F1DB 下载 POC 阶段：`flutter analyze` 无问题、95／95 测试通过；本轮未重新把该记录冒充为新一轮全量测试。
- 共享构建检查器过去因 Flutter 动态 SDK 配置保持 `pending`，但实际 Gradle 构建成功；本包不声称检查器全部 ready。

## 4. 已审阅的正式证据

- `docs/API_CONTRACT.md`：DRAFT v0.4，未冻结；覆盖当前数据、翻译、双时区、缓存和本地导入。
- `docs/verification/real-data/VERIFICATION_2026-12-03.md`：正式 App 历史实测。
- `docs/verification/branding/VERIFICATION_2026-12-03.md`：品牌资产与 API 25 运行证据。
- `docs/research/F1DB_MOBILE_POC.md`、`docs/verification/f1db/ANDROID_POC_2026-12-03.md`、`DOWNLOAD_POC_2026-12-03.md`：两个独立 POC。

部分旧文档保留当时状态。例如 `F1DB_MOBILE_POC.md` 前文写“pubspec 没有直接声明 SQLite 包”是 POC 前记录，后文和当前 `pubspec.yaml` 已明确 `sqflite 2.4.6`、`path 1.9.1` 为直接依赖；应以当前文件为准。类似地，早期“F1DB 只通过桌面 POC”已被同日后续 Android 记录 supersede，不能断章取义。

## 5. 依赖与网络

当前直接依赖：`material_ui`、`file_picker`、`xml`、`url_launcher`、`timezone`、`html`、`google_mlkit_translation`、`cached_network_image`、`sqflite`、`path`，以及 Flutter SDK。

没有生产后端、本地 Web 端口、视频播放器、FFmpeg、Sherpa-ONNX、Rive 或 Lottie。远端服务均为 HTTPS；凭据不属于本交接包内容。

## 6. 不能确认或不能外推

- 物理真机、现代 Android 多版本、Release 与正式签名。
- iOS、平板、折叠屏和全面可访问性。
- 真实 TR 技术栈、性能、模型大小和任务恢复。
- 历年正式模块、生产 Schema／迁移和更新策略。
- Formula 1 文章／图片的最终发布许可。
- 重要阶段完整独立审查结论。
