# ApexRadio Mobile

> 把 F1 数据带到手机上：赛程、成绩、车手档案、围场新闻，**没有网络也能翻历年数据**。

![首页](docs/screenshots/01-home.png)

## 30 秒速览

| 项 | 值 |
|---|---|
| 平台 | Android · Flutter 3.50.0 / Dart 3.14.0 |
| 代码量 | `lib/` **126 个 Dart 文件 · 26,296 行**；`test/` + `integration_test/` **68 个文件 · 12,035 行** |
| 自动化测试 | **356 个用例全部通过**（`flutter test` 实测记录见 `docs/verification/`） |
| 数据模块 | **6 个**：jolpica / openf1 / f1official / formula1 官网 / autosport + 本地 **F1DB 离线库** |
| Release 包 | 106,833,900 字节，正式签名 `CN=Apex Radio`，安装包见 [Releases v1.0.0](https://github.com/longyvyuan9103-lab/ApexRadioMobile/releases/tag/v1.0.0) |
| 校验与冒烟 | 安装包 SHA-256 `0EEDEF27…B9F8`、签名证书 SHA-256 `ca465bd0…e03`；**真机验证**：Android 真机 + 鸿蒙 4.2 真机各一台，安装、启动、主要页面、离线历年数据，以及精确闹钟 / 通知系统弹窗交互（人工核对、无截图）均已实机核对（记录见 `docs/verification/real-device/`）；模拟器侧保留 Android 7.1.1 / API 25 与 Android 16 / API 36 两档；本次重建仅重跑了自动化测试（356 通过） |
| 许可证 | MIT |

## 截图

| 赛季与新闻首页 | 分站详情 |
|---|---|
| ![首页](docs/screenshots/01-home.png) | ![分站详情](docs/screenshots/02-race-detail.png) |

| 车手 standings | 新闻详情（英文全文 + 逐段中文翻译） |
|---|---|
| ![车手排名](docs/screenshots/03-driver-standings.png) | ![新闻详情](docs/screenshots/04-news-article.png) |

| 历年赛季（本地 F1DB，断网可查） | TR 工作台（本地文件导入，文件不出本机） |
|---|---|
| ![历年赛季](docs/screenshots/05-archive-f1db.png) | ![TR 工作台](docs/screenshots/06-offline-import.png) |

> 上表为模拟器侧截图。**真机侧**（Android 真机 + 鸿蒙 4.2 真机，2026-12-06 拍摄）截图见 `docs/screenshots/real-device/`，核对记录见 [docs/verification/real-device/README.md](docs/verification/real-device/README.md)。

| 真机首页 | 真机历年赛季（本地 F1DB，断网可查） |
|---|---|
| ![真机首页](docs/screenshots/real-device/01-home.jpg) | ![真机历年赛季](docs/screenshots/real-device/17-archive-2023-season.jpg) |

## 跑起来

```bash
flutter pub get
flutter analyze
flutter test --timeout=60s
flutter build apk --release
```

需要 Flutter 3.50.0+ 与 Android SDK。签名构建、离线数据准备与踩过的坑，见
[docs/INSTALLATION.md](docs/INSTALLATION.md)。

## 我是怎么做的（这一节最重要）

**代码主体由 AI 生成。** 本人负责的是：

- **产品定义与功能取舍** —— 定底部四栏、定哪些数据值得做、砍掉哪些
- **数据源选择与口径校对** —— 5 个在线源 + 本地 F1DB 的分工、字段与时间口径对齐
- **架构与分层约束** —— 规定 `lib/data` → `lib/` → `lib/ui` 的依赖方向与接口契约
- **验收标准与测试覆盖** —— 每个对外数字都能回到一条测试或一条实测记录
- **构建与发布验证** —— Release 签名包的指纹、真机（Android + 鸿蒙 4.2）与模拟器安装启动冒烟

协作方式（决策记录、上下文管理、证据化验收、复核机制）沉淀在
**[ai-delivery-playbook](https://github.com/longyvyuan9103-lab/ai-delivery-playbook)**。

## 边界与已知限制（主动交代）

- **已在物理真机验证**：Android 真机与鸿蒙 4.2 真机各一台，完成**安装、启动、主要页面浏览**、**F1DB 离线历年数据查询**，以及**精确闹钟 / 通知系统弹窗交互**（人工核对，**无截图留存**）（模拟器侧仍保留 Android 7.1.1 / API 25 与 Android 16 / API 36 两档验证）
- **iOS 未支持**
- **TR 真实链路未完成**：目前只有本地文件导入与演示项，真实播放、音频提取、
  离线 ASR、音视频时间轴对齐均未实现；演示数据不能当作真实识别结果
- 历年赛季依赖本地 F1DB 库，需先按 `docs/INSTALLATION.md` 准备数据

## 仓库里有什么

| 目录 / 文件 | 内容 |
|---|---|
| `lib/` | 应用源码（数据层 → 逻辑层 → UI 层） |
| `test/` `integration_test/` | 自动化测试 |
| `docs/screenshots/` | 对外展示截图（模拟器侧 + 真机侧） |
| `docs/verification/` | 验证记录：日志、实测输出；真机记录见 `docs/verification/real-device/` |
| `docs/INSTALLATION.md` | 安装、签名构建、离线数据准备 |
| `DECISIONS.md` | 正式技术与协作决策记录 |
| `PROJECT_STATE.md` `SESSION_HANDOFF.md` | 当前状态与交接说明 |
| `docs/内部交接说明.md` | 原始内部交接文档（面向接手者，非面向访客） |
| `.kimi-code/skills/` | 项目自带的 AI 协作规则（工程 Skills） |

## 相关链接

- 配套官网（真实在线运行）：http://43.136.35.84/
- 协作方法论：https://github.com/longyvyuan9103-lab/ai-delivery-playbook
- 个人主页：https://github.com/longyvyuan9103-lab
