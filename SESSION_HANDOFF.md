# Apex Radio 会话交接

快照日期：2026-12-07

## 当前阶段

正式 App 已包含最小历年赛季模块：赛程页入口 → 用户主动准备 F1DB → 赛季选择／冠军／分站 → 分站摘要 → 正赛成绩。本轮新增车手／车队／赛事／赛道英文＋小字中文、紧凑成绩行和固定车手列；没有增加第五个底部栏目，没有执行 Gemini redesign，也没有把独立 POC 当成正式功能。

本轮完成日历与提醒模块的服务层修复：赛程改期后按新赛程重算本地提醒的触发时间，并修正「只开启提醒的订阅会被写入系统日历事件」等两处同步缺陷。静态分析无问题，**217／217** 自动化测试通过，其中日历与提醒专项 **75** 项（217 含 75，不重复相加）。Release 签名已与 Debug 彻底分离，提醒归属修复已落地。赛程变更同步尚未接入生产调用流程；物理真机和重要阶段独立复核仍未完成。

## 协作职责

- `AGENTS.md` V1.1.4：Kimi Work 唯一主工程负责；ChatGPT 独立产品／技术／UI／UX 审查与任务规划；Codex + DeepSeek 授权辅助开发。
- Claude Free 为临时辅助顾问；Gemini 为外部账号方便使用时的临时视觉与产品设计顾问；Grok 为非正式创意顾问。
- Gemini 不承担必须任务、强制审批或资料唯一存储，暂时不可用不得阻塞项目。正式设计决策写入 `DECISIONS.md`，本轮职责修正为 D-022。
- 外部账号只接收最小化、脱敏资料，不上传凭据、私钥或无关源码。

## 工程与 Git

- 工程：`<项目根目录>`。
- 分支：`main`，尚无提交；未执行提交、推送或历史重写。
- 正式 Flutter 文件、验证证据和项目文档当前均未跟踪；不得覆盖其他 Agent 的未提交工作。
- 应用标识 `dev.apexradio.apex_radio` 仅为开发占位，显示名为 `Apex Radio`。
- Android Studio 打开根目录；`android/` 是同一工程的 Android／Gradle 模块。
- 大型 `assets/f1db/*.db` 被 Git 和源码 ZIP 排除；正式 `pubspec.yaml` 不注册大型 F1DB Asset。

## 历年模块与本轮 UI 文件

- `lib/domain/archive.dart`：`ArchiveChampion` 增加可空 ID，供中文目录使用。
- `lib/data/f1db/f1db_archive_repository.dart`、`f1db_archive_mapper.dart`：保留只读查询并映射冠军 ID。
- `lib/data/driver_catalog.dart`、`team_catalog.dart`、`circuit_catalog.dart`：统一中文名称和 ID normalization；赛道原 `CircuitFacts` 参数已恢复并保留。
- `lib/widgets/bilingual_text.dart`、`race_display.dart`：英文＋小字中文和赛事目录。
- `lib/pages/archive_page.dart`、`paddock_page.dart`：历年与排名页接入统一目录。
- `lib/pages/session_result_page.dart`：固定 192 宽车手列，右侧数据列横滑；表头 40、数据行 64；原成绩逻辑不变。
- `test/display_name_catalog_test.dart`：目录 normalization、别名和未知名称。
- `test/archive_page_test.dart`、`session_result_test.dart`：窄屏双语与真实横向 drag 回归。
- `docs/verification/f1db/ARCHIVE_2026-12-03.md`：历年基础验证。
- `docs/verification/f1db/ARCHIVE_UI_2026-12-03.md`：本轮最终验证。
- `docs/API_CONTRACT.md`：DRAFT v0.6。
- `DECISIONS.md`：新增 D-021。

## 数据与关键设计

- 固定 Release：`v2026.22.0`；Commit：`4e06358bab6493eec219e9479283cced5f40c8e3`。
- ZIP SHA-256：`63baf8bf3c21743f940b8640e14aecc80fe3f4227e9f47b4343571b249e77bf7`。
- DB：74,235,904 字节；SHA-256：`1703ff219124a07b440112df211c00b2b1d86a72e5a2de181eb608c347f8fcfc`。
- 只有用户点击后才调用下载器；有效本地副本直接复用，无有效副本才下载固定官方 ZIP。
- `openDatabase(readOnly: true, singleInstance: true)`，并设置 `PRAGMA query_only = ON`；完整性必须为 `ok`。
- `ArchivePage` 是 Repository 所有者；分站和成绩二级页共享但不释放它。根页面 dispose 增加代次并关闭连接。
- 正赛 SQL 使用 `race_data.type = 'RACE_RESULT'`；最快圈按 `race_id + driver_id` 左连接独立 `FASTEST_LAP` 记录。
- 官方总里程不重算；退赛不伪造完赛时间；早期赛季无车队冠军保持未知。
- 页面署名 F1DB、Marcel Overdijk 与贡献者，保留项目和 CC BY 4.0 链接。该许可不覆盖 F1 商标、新闻或图片。

## Android 实测结果

设备：`ApexRadio_API_25_x64`，Android 7.1.1／API 25 x86_64。

- 初始不自动准备；点击后显示“已复用本地数据库并通过完整性检查”。
- 2026 → 2024 赛季切换成功。
- 2024：24 场；Max Emilian Verstappen 437 分；McLaren Racing 666 分。
- 第 24 轮：Yas Marina Circuit，5.281 km、58 圈、306.183 km。
- 正赛 20 条：Norris 1:26:33.291；Sainz 头名差距 +5.832；Leclerc +31.928。
- 前一名差距：Sainz +5.832s；Leclerc +26.096s。
- 来源显示 `F1DB v2026.22.0`，不是 Jolpica。
- 首次实测最快圈为空，自审定位到独立 `FASTEST_LAP` 类型并修复；最终 Norris 1:27.438／Lap 52、Sainz 1:27.765／Lap 55、Leclerc 1:28.018／Lap 51。
- 正赛→分站→历年→赛程逐级返回正常；最终日志无崩溃、DatabaseException、RenderFlex overflow 或 sqflite 异常。
- 单次内存采样 TOTAL PSS 454,672 kB；不是连续峰值或泄漏结论。
- 截图：`archive-initial.png`、`archive-2026.png`、`archive-2024.png`、`archive-abu-dhabi.png`、`archive-race-results.png`、`archive-race-gaps.png`、`archive-race-fastest-laps.png`，均位于 `docs/verification/f1db/`。

## 自动化与交付

- `flutter analyze`：No issues found（**2026-12-08 13:5x 实跑，11.6 s**；此前 2026-12-07 实跑 71.4 s）。
- `flutter test`：**245／245** 通过，其中日历与提醒专项 **103** 项（**2026-12-08 13:5x 实跑**；此前记录的 217／217、75 项为更早时点值）。
- **构建命令（2026-12-07 21:49 再次更正）**：旧版本写「本机 `flutter build apk --debug` 必然失败」，该结论已被**干净克隆**对照实测证伪——干净克隆中 `flutter build apk --debug`（exit 0，89.1 s）与 `flutter build apk --release`（exit 0，225.6 s）**都成功**，Release 产物签名指纹 `ca465bd0…` 与 `docs/INSTALLATION.md` §5.4 记录值一致。真实原因是工作副本 `build/` 的陈旧构建状态（3.75 GB，仅清 `build\<模块>\kotlin` 无效）。绕开顺序：干净工作树 → 移走整个 `build/` → 兜底 `cd android && gradlew.bat assembleDebug '-Pkotlin.incremental=false' --no-daemon`（`-P` 参数必须加引号）。
- 最终流式安装异常耗时后取消；`adb install --no-streaming -r` 返回 Success。
- 当前 APK（构建产物）：`build/app/outputs/flutter-apk/app-debug.apk`。
- 字节：**254,250,828**（**2026-12-08 14:36 按第十三轮源码重建**）。
- SHA-256：**`3214F002ECD88DFDCBF093F3B0C3039FF5586FB9E4C3854AC5BA66DF6440AE02`**（此前记录的 254,227,776 / `6DB8BA87…` 为 APP-01 修复轮旧值）。
- 交付副本 `DELIVERY_2026_12_07\apk\ApexRadio-0.1.0-p0-1-debug.apk` 与构建产物**逐字节一致**（**第十三轮已追平**，见 v8 归档）。
- **该构建产物已于 2026-12-07 21:43 被并发会话重建为 219,133,643 字节**：只带 x86_64 `libflutter.so`，缺 `lib/arm64-v8a/libflutter.so` 与 `lib/armeabi-v7a/libflutter.so`，ARM 真机无法启动，**不可对外交付**。
- `deliverables/` 目录已随交付清理，其中历史 APK 不再存在于磁盘，仅保留体积记录供追溯。
- Gemini ZIP 未修改：`ApexRadio-Gemini-Handoff.zip`，SHA-256 `b1f443cb85b8b5785e897e3dc6a86593b4b2dc8a78ccc8427ed21b829665da01`；它是历年模块前的历史快照，不是项目资料的唯一存储位置。

## 既有功能快照

- 底部四栏：首页、赛程、排名、TR 工作台；`IndexedStack` 保留状态。
- 首页为“顶部赛道赛程卡＋下方分页新闻”；下拉阈值 240，支持懒构建、分页和返回顶部。
- Jolpica 提供当前赛程、积分、正赛、冲刺和赛季表现；OpenF1 提供练习赛和排位赛。
- 新闻默认 Formula 1 官方列表；全文用 ML Kit 翻译，可显示／隐藏译文；通用长句机翻质量未解决。
- 排名包含官方图片、写真、当前两人阵容和特殊记录；23 条赛道参数和正赛最快圈已复核。
- 品牌首屏和 Android 图标已接入；TR 双语时间轴仍是独立演示。
- Asset POC 和下载 POC 均保留独立入口与历史证据，不等同于正式历年模块或生产更新终局。

## 恢复环境与运行

```bash
cd /d/ApexRadio
export PUB_CACHE="<项目根目录>\.tooling\pub-cache"
export GRADLE_USER_HOME="<项目根目录>\.tooling\gradle-home"
export JAVA_HOME="C:\Program Files\Android\Android Studio\jbr"
export ANDROID_HOME="%LOCALAPPDATA%\Android\Sdk"
export ANDROID_SDK_ROOT="$ANDROID_HOME"
export PATH="<项目根目录>\.tooling\sdk\flutter\bin:$PATH"
flutter analyze
env 'PROGRAMFILES(X86)=C:\Program Files (x86)' flutter test -j 1 --timeout=30s
# Debug APK：干净工作树里 flutter build apk --debug 可直接成功；工作副本 build/ 陈旧时用 Gradle 直连构建（见下方说明）
cd android && gradlew.bat assembleDebug '-Pkotlin.incremental=false' --no-daemon
```

- 正式 App 入口：`lib/main.dart`。
- 旧只读 Asset POC：`lib/f1db_poc_main.dart`；旧下载 POC：`lib/f1db_download_poc_main.dart`。必须显式区分 target 和 APK。
- 不执行 `flutter upgrade`；项目专用 Gradle init 镜像必须保留。
- 保留当前 `ApexRadio_API_25_x64` 模拟器，不重复启动已有实例。
- App 没有 localhost 页面或后端端口；ADB daemon 为 `127.0.0.1:5037`。

## 未完成任务与覆盖缺口

- 历年练习赛、排位赛、冲刺赛未接入；全库逐表审计和全赛季逐场 UI 验收未完成。
- F1DB 生产自动更新、断点续传、诊断 ZIP／旧备份清理策略未完成或冻结。
- 新闻通用翻译质量、天气、实时比赛／延迟开赛／赛会状态未完成。
- TR 真实播放、音频提取、ASR、TR 音视频离线翻译、生产数据库和核心状态机未完成。
- 未执行 Release、正式签名、物理真机、现代 Android 多版本、iOS 或完整独立 UI 验收。
- 当前红色 Flutter 主题与既定青／橙品牌方向不一致，最终视觉待定稿。
- F1 动态专业知识库后续任务书未实施。
- 重要阶段独立复核尚未完成；内部自审不替代独立验收。

## 下一阶段 Flutter 开发任务（待实际推进）

1. **历年排位赛最小闭环**：只读核对 F1DB 排位类型与 Q1／Q2／Q3 字段，扩展 Mapper／Repository并复用现有分阶段成绩页；代表赛季执行单元、Widget 和 API 25 实测，不用正赛伪造排位。
2. **历年练习赛与冲刺赛**：排位赛验收后按真实上游类型分别接入，保持空成绩、退赛、缺失时间和来源语义。
3. **TR 真实链路垂直切片**：随后按独立授权推进本地视频播放、音频提取、Sherpa-ONNX 离线 ASR 与时间轴对齐，每一步单独构建和实测。

当前只完成任务整理，没有开始上述新功能，也不等待 Gemini 才能推进。

## 恢复材料

- `AGENTS.md`（V1.1.4）
- `PROJECT_STATE.md`
- `DECISIONS.md`（D-001 至 D-022）
- `docs/API_CONTRACT.md`（DRAFT v0.6）
- `docs/verification/f1db/ARCHIVE_2026-12-03.md`
- `docs/verification/f1db/ARCHIVE_UI_2026-12-03.md`
- `docs/verification/f1db/ANDROID_POC_2026-12-03.md`
- `docs/verification/f1db/DOWNLOAD_POC_2026-12-03.md`
- `docs/verification/branding/VERIFICATION_2026-12-03.md`
- `docs/verification/real-data/VERIFICATION_2026-12-03.md`
- `.tooling/gradle-home/init.d/apex-mirrors.gradle`
