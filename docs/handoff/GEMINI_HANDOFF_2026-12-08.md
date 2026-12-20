# Apex Radio APP 工程交接文档

- **文档版本**：2026-12-08
- **工程根目录**：`D:\ApexRadio`（D 盘工作副本）
- **面向对象**：接手本 APP 工程继续开发的工程师 / AI 助手（Gemini）
- **文档性质**：只读审查产出。除本文件外，本次审查**未修改任何 APP 源码、Kotlin、Gradle、依赖、数据库结构或测试文件**，也未执行任何 Git 写操作、Gradle 构建、模拟器安装或 `flutter test`。

> **引用口径约定**：本文所有行号均来自 2026-12-08 当日对工作区文件的实际读取（`tools.read` / `tools.grep`），格式为 `文件路径:行号`。未标注行号的结论以文件路径 + 字节数给出。文中标注为「尚未验证」的条目，表示本次审查没有实际执行对应的运行期验证。

---

## 1. 项目概览

### 1.1 定位

Apex Radio 是一个 **Flutter 编写的 Android 应用**（`pubspec.yaml:1`：`name: apex_radio`；`pubspec.yaml:2`：`"Apex Radio Flutter application."`），面向 F1 观赛场景，提供：

1. 当季 / 下季赛程读取与多源交叉认证；
2. 排位赛与正赛成绩（当季走 Jolpica / OpenF1，历史走本地 F1DB）；
3. F1 新闻流（双源交叉认证 + 端侧离线翻译）；
4. 车手 / 车队积分榜；
5. **把赛程订阅进 Android 系统日历，并安排本地闹钟提醒**（本工程最有区分度的能力，全 Dart + Kotlin 双层实现）；
6. 历年赛事归档（本地只读 F1DB SQLite）；
7. TR（车队无线电）媒体工作台的界面框架。

### 1.2 技术栈与版本

| 项目 | 取值 | 证据 |
|---|---|---|
| 应用包名 | `dev.apexradio.apex_radio` | `lib/data/calendar_service.dart:176`；Kotlin 源码目录 |
| 版本号 | `0.1.0+1` | `pubspec.yaml:4` |
| Dart SDK 约束 | `^3.14.0` | `pubspec.yaml:7` |
| UI 框架 | `material_ui: ^1.1.0`（非 Flutter 官方 Material 包） | `pubspec.yaml:11` |
| 本地数据库 | `sqflite: 2.4.6` | `pubspec.yaml:17` |
| 端侧翻译 | `google_mlkit_translation: ^1.0.3` | `pubspec.yaml:15` |
| 时区 | `timezone: ^0.11.2` | `pubspec.yaml:14` |
| 文件选择 | `file_picker: ^13.3.3` | `pubspec.yaml:12` |
| 其他 | `xml`、`url_launcher`、`html`、`cached_network_image`、`path` | `pubspec.yaml:13,16,18,20` |
| 打包声明的 assets | 仅 `assets/circuits/`、`assets/branding/` | `pubspec.yaml:26-28` |

> 注意：`assets/f1db/f1db-v2026.22.0.db`（74,235,904 B）**没有**被 `pubspec.yaml` 声明为打包资源，因此该数据库不在 APK 内，历史赛事模块必须先完成一次下载（见 §6）。

### 1.3 Git 状态（接手者必须先确认提交策略）

- 分支：`main`
- HEAD：`5e6f7087d64223a23dd6fa4d074081bb26df6239`
- remote：**无**（仓库未配置远端，无法 push）
- `git status --porcelain`：**90 个变更条目** = 36 个已跟踪文件被修改（`M`）+ 54 个未跟踪路径（`??`）。

**这意味着什么**：第十四轮的全部新增代码与测试都**只存在于工作区**，没有任何一个提交。任何一个接手者执行 `git checkout`、`git stash`、`git reset --hard` 都会**永久丢失**这批改动（含 5 个 Kotlin 文件、整套日历订阅体系、9 个新增测试文件）。因此：

1. 第一步应当是**先决定提交策略**（建议：在 `main` 上至少做一次「基线提交」，把当前工作区固化成可回滚的点），再做任何其它 Git 操作；
2. 在提交策略确定前，**禁止任何 Git 写操作**（包括 `add`、`commit`、`stash`、`checkout`、`reset`、`clean`）；
3. 未跟踪项中包含 `android/.kotlin/`（Kotlin 增量编译缓存目录），属构建产物，不应提交。

---

## 2. 目录结构

### 2.1 顶层目录职责

| 目录 | 职责 | 实测规模 |
|---|---|---|
| `lib/` | 全部 Dart 业务代码 | 112 个 `.dart` 文件 |
| `test/` | 单元 / Widget 测试 | 48 个 `*_test.dart` + `test/support/` 4 个替身文件 |
| `integration_test/` | 设备端集成测试 | 5 个文件，10 条用例 |
| `android/` | Android 宿主工程 | `app/src/main/kotlin/...` 下 6 个 Kotlin 文件；Gradle 为 Kotlin DSL（`.kts`） |
| `assets/` | 静态资源 | `circuits/` 24 个 JSON（23 条赛道轮廓 + `sources.json`）、`branding/apex_splash.png`（265,286 B）、`f1db/`（DB + manifest） |
| `docs/` | 交付与验证材料 | `delivery/`、`research/`、`verification/`（大量设备截图与 XML）、`ai-handoff/`（历史交接包）、`API_CONTRACT.md`、`INSTALLATION.md` |
| `poc/` | F1DB 数据库原始物料 | `poc/f1db/f1db.db`（74,235,904 B）、`f1db-sqlite.zip`、`checksums_sha256.txt`、两个 Python 校验脚本 |
| `tool/` | 一次性脚本 | 12 个 Dart / Python 脚本 + `tool/probes/`（2 个探针文件） |
| `build/` | 构建产物 | `build/app/outputs/flutter-apk/` 内 Debug 与 Release APK |
| 根级 | 决策与状态 | `DECISIONS.md`（决策日志，最后一条 D-044）、`PROJECT_STATE.md`、`SESSION_HANDOFF.md`、`README.md` |

### 2.2 `lib/` 内的分层约定

```text
lib/
├── main.dart              应用入口（initializeRaceTimeZones() → runApp）
├── app.dart               ApexRadioApp：MaterialApp、主题、背景、启动页包装
├── f1db_poc_main.dart     F1DB 调试入口（独立进程，不进主 App）
├── f1db_download_poc_main.dart  F1DB 下载调试入口（独立进程，不进主 App）
├── domain/    纯领域模型与判定逻辑，不依赖 Flutter 界面
├── data/      数据源、仓储、控制器、平台网关
├── pages/     页面（19 个顶层公开 Page 类）
├── widgets/   可复用 UI 组件
└── theme/     主题（Apex 视觉规范）
```

- **domain/**（16 个文件）：`race.dart`（赛程模型）、`race_clock.dart`、`race_progress.dart`（三级进度判定）、`schedule_verification.dart`（双源交叉认证）、`source_agreement.dart`、`news_agreement.dart`（新闻双源交叉）、`calendar.dart`（日历 / 提醒模型）、`archive.dart`、`session_result.dart`、`weekend_schedule.dart` 等。这一层是**纯 Dart**，不含 MethodChannel 与 Widget，是最适合独立测试的层。
- **data/**（56 个文件）：按来源分子目录 `jolpica/`、`f1official/`、`formula1/`、`autosport/`、`openf1/`、`f1db/`；其余为横切能力：`calendar_service.dart`（日历订阅业务）、`calendar_gateway.dart`（平台网关）、`app_store.dart` + `sqflite_app_store.dart`（持久化）、`schedule_controller.dart`、`news_controller.dart`、`news_localization_controller.dart`、`media_library_controller.dart`、各 `*_repository.dart` 接口。
- **pages/**（20 个 `.dart` 文件）：19 个顶层公开 Page 类清单见 §11 与 §5。
- **widgets/**（24 个文件）：`circuit_outline.dart`（赛道轮廓绘制）、`news_cards.dart`、`weekend_live_section.dart`、`data_states.dart`（加载 / 空 / 错误三态）、`app_scroll_view.dart`、`app_refresh_indicator.dart` 等。
- **theme/**：仅 `apex_theme.dart`（8,485 B），入口 `buildApexTheme()`。

---

## 3. Flutter 与 Kotlin 的职责划分

### 3.1 分层原则

```text
Widget 层 (lib/pages, lib/widgets)
    ↓ 纯 Dart 调用
Controller / Service 层 (lib/data/*_controller.dart, calendar_service.dart)
    ↓ Repository 抽象
数据源层 (Jolpica / OpenF1 / F1 官网 / Autosport / F1DB 本地 SQLite)
    ↓ CalendarGateway（唯一 MethodChannel 出口）
Kotlin 原生层 (6 个 .kt 文件)
    ↓ Android 系统 API
CalendarContract / AlarmManager / NotificationManager / 运行时权限
```

**关键约束**：Dart 侧**从不**直接触碰 Android API。所有平台调用都收敛在 `lib/data/calendar_gateway.dart` 一个文件里（`CalendarGateway` 类，构造时持有三个 MethodChannel，`:25-29`）。因此改动原生行为时，**只需要改 Kotlin + `calendar_gateway.dart` 两个地方**。

### 3.2 6 个 Kotlin 文件的职责

目录：`android/app/src/main/kotlin/dev/apexradio/apex_radio/`

| 文件 | 大小 | 职责 | 对外方法（MethodChannel 名） |
|---|---|---|---|
| `MainActivity.kt` | 5,789 B | Flutter 宿主 Activity。在 `configureFlutterEngine` 中注册 **4 个 MethodChannel**，并把 3 个 Bridge 实例挂上（`:22-66`）；同时承载 F1DB POC 通道（`sha256` / `availableBytes` / `pssKb` / `extractF1db`，`:31-52`）与后台线程封装 `runAsync`（`:91-101`） | channel：`dev.apexradio.apex_radio/f1db_poc`、`.../calendar`、`.../permissions`、`.../reminders` |
| `CalendarBridge.kt` | 22,392 B | Android Calendar Provider 桥。写入的事件一律带 `CUSTOM_APP_PACKAGE` / `CUSTOM_APP_URI` 标记，**删除只针对带自有标记的事件，绝不按标题或时间匹配**（文件头注释 `:11-19`） | `listCalendars`、`createEvents`、`updateEvents`、`readEvents`、`deleteEvents`、`findEventByUri`（`:25-32`） |
| `PermissionsBridge.kt` | 8,199 B | 运行时权限桥。只在用户实际触发对应动作时才申请；记录「已申请过」状态，以便把「永久拒绝」如实上报，而不是弹一个永远不会出现的系统对话框（文件头注释 `:14-19`） | `checkPermissions`、`canScheduleExactAlarms`、`requestCalendarPermission`、`requestNotificationPermission`、`requestExactAlarmPermission`、`openAppSettings`（`:30-50`） |
| `ReminderBridge.kt` | 14,870 B | AlarmManager 闹钟桥。触发时刻用 **UTC 绝对时刻**，因此换时区不会移动提醒；SharedPreferences 中的 shadow 副本只为「重启后重建闹钟」而存在，**权威状态在 App 数据库里**（文件头注释 `:13-21`）。同一 channel 也承担 Kotlin → Dart 的反向回报 | `scheduleReminders`、`cancelReminders`（`:29-32`）；反向方法 `onReminderFired`（Companion `METHOD_ON_REMINDER_FIRED`） |
| `ApexReminderReceiver.kt` | 3,177 B | 一个文件里两个 BroadcastReceiver：`ApexNotificationReceiver`（闹钟触发时发通知，并 best-effort 回报 Dart，失败不影响通知本身）；`ApexReminderReceiver`（监听 `BOOT_COMPLETED` / `TIME_CHANGED` / `TIMEZONE_CHANGED` / `MY_PACKAGE_REPLACED`，调用 `rescheduleAll()` 重建闹钟） | 无 MethodChannel；依赖 `ReminderBridge.ACTION_SHOW_REMINDER` |
| `ReminderRebuildPolicy.kt` | 3,893 B | 提醒重排的**纯决策规则**，刻意不依赖任何 Android 类型，因此可以用普通 JVM 单测覆盖。判定 `ARM` / `EXPIRE` / `KEEP` 与 `INVALID` / `EXPIRED` / `SCHEDULE`；边界为 `triggerUtcMillis <= nowUtcMillis` 即过期，与 Dart 侧口径一致（`:60-61`、`:79-82`） | 无（Kotlin 内部对象） |

---

## 4. 主要业务模块与依赖关系

### 4.1 赛程（Schedule）

- 入口页面：`lib/pages/schedule_page.dart`（22,371 B）、`lib/pages/home_page.dart`（首页「完整赛程」按钮，`home_page.dart:106`）
- 控制器：`lib/data/schedule_controller.dart`（`ScheduleController extends ChangeNotifier`）
- 双源交叉：`lib/data/multi_source_race_repository.dart`（`MultiSourceRaceRepository implements RaceRepository, ScheduleSource`，`:22`）
  - 主源 **Jolpica**（`lib/data/jolpica/jolpica_race_repository.dart`，提供环节时刻）
  - 次源 **F1 官网**（`lib/data/f1official/f1_official_race_repository.dart` + `f1_official_parser.dart`，提供「哪几天」）
  - 交叉判定：`lib/domain/schedule_verification.dart`（`ScheduleVerifier.verify`，容差 1 分钟，`:106`、`:122`）
  - 规则：**只有一个源报道的分站不发布**；两源不一致的分站发布「带时刻的那一份」并标记为 disputed（`multi_source_race_repository.dart:14-21`）
- 下赛季状态机：`ScheduleController` 的 `nextSeason` / `nextSeasonStatus` / `showsNextSeason` / `loadNextSeason` / `loadNextSeasonSessionsForFirstRace` / `loadAllNextSeasonSessions`（`schedule_controller.dart:90-105, 206-293`）
- 三级进度判定：`lib/domain/race_progress.dart`，枚举 `RaceProgressState { undated, upcoming, started, completed }`（`:26-40`），`SeasonProgress` 提供 `completedRaces` / `startedRaces` / `upcomingRaces` / `isSeasonFinished`（`:165-196`）

### 4.2 成绩（Results）

- 页面：`lib/pages/race_detail_page.dart`、`lib/pages/session_result_page.dart`（29,757 B）
- 仓储抽象：`lib/data/race_result_repository.dart`（接口）
- 当季组合：`lib/data/composite_race_result_repository.dart`（`CompositeRaceResultRepository`，`:6`）→ `lib/data/openf1/openf1_practice_repository.dart`（`https://api.openf1.org/v1/`，`:20`）与 Jolpica 成绩仓储
- 缓存：`lib/data/cached_race_result_repository.dart`（`CachedRaceResultRepository`）
- 历史：`lib/data/f1db/`（见 §4.5）

### 4.3 新闻（News）

- 页面：`lib/pages/news_page.dart`、`lib/pages/home_page.dart`（首页新闻区块，`home_page.dart:141-152`）
- 双源：`lib/data/multi_source_news_repository.dart` —— 主源 **F1 官网**（`Formula1NewsRepository`，`lib/data/formula1/formula1_news_repository.dart`）、次源 **Autosport**（`lib/data/autosport/autosport_news_repository.dart`）；两源都失败才抛错，单源失败只损失交叉认证（`multi_source_news_repository.dart:9-21`）
- 交叉判定：`lib/domain/news_agreement.dart`；列表徽标组件 `lib/widgets/source_badge.dart`
- 翻译：`lib/data/news_translator.dart` + `lib/data/news_localization_controller.dart`
  - `MlKitNewsTranslator`：ML Kit 端侧英译中（`news_translator.dart:17-31`）
  - `F1NewsTranslator`：在真实引擎外层套 F1 术语表（`news_translator.dart:36-57`）；代码注释明确写明「不宣称把端侧模型变成人工级语境翻译」
  - `NewsLocalizationController`：按文章身份 + 原文做缓存，逐条串行翻译（`news_localization_controller.dart:27-46`）；翻译失败保留英文原文（`home_page.dart:152`）

### 4.4 排名（Paddock）

- 页面：`lib/pages/paddock_page.dart`（30,433 B），两个 Tab「车手排名」/「车队排名」（`:79`、`:84`）
- 数据：榜单来自 `ScheduleController.data.standings`（Jolpica，`paddock_page.dart:37`、`:143`、`:164`）；赛季表现另走 `lib/widgets/season_performance_section.dart` → `lib/data/jolpica/jolpica_season_performance_repository.dart`
- 详情页：`DriverDetailPage`（`:381`）、`TeamDetailPage`（`:518`），同文件内
- 编辑内容：`lib/data/driver_editorial_repository.dart`、`lib/data/team_editorial_repository.dart`、`lib/data/team_roster.dart`

### 4.5 历史赛事（F1DB）

- 页面：`lib/pages/archive_page.dart`（33,682 B）内的 `ArchivePage`（`:25`）与 `ArchiveRacePage`（`:491`）
- 入口：赛程页顶部动作区（`schedule_page.dart:141`）
- 仓储：`lib/data/f1db/f1db_archive_repository.dart`（`ArchiveRepository` 接口 `:12`；`F1dbArchiveRepository` `:22`，`prepare()` `:33` → 先走下载，再以 `readOnly` + `PRAGMA query_only` 打开并做 `integrity_check`）
- 映射：`lib/data/f1db/f1db_archive_mapper.dart`；安装器 `f1db_asset_installer.dart`；下载器 `f1db_download_repository.dart`
- 数据版本标识：`F1dbArchiveRepository.sourceName = 'F1DB v2026.22.0'`（`:27`）

### 4.6 日历与提醒（Calendar & Reminder）

- 页面：`lib/pages/calendar_page.dart`（13,470 B）、`lib/pages/subscription_manage_page.dart`（16,200 B）、`lib/pages/permission_settings_page.dart`、`lib/pages/subscribe_schedule_page.dart`、`lib/pages/subscribe_flow_view.dart`、`lib/pages/calendar_subscribe_sheet.dart`、`lib/pages/subscribe_dialogs.dart`
- 服务：`lib/data/calendar_service.dart`（67,799 B，`CalendarService` `:165`）
- 网关：`lib/data/calendar_gateway.dart`（`CalendarGateway`）
- 持久化：`lib/data/app_store.dart`（`AppStore` 接口 `:281`）+ `lib/data/sqflite_app_store.dart`；表结构 `lib/data/app_database_schema.dart`（`version = 3`，`:8`；表 `session_snapshot`、`subscription`、`subscription_event`、`calendar_event_link`、`reminder`、`sync_run`）
- 订阅流程：`SubscribeFlowView` 五步（`features → scope → reminder → calendar → confirm`，`subscribe_flow_view.dart:103`），既可内嵌为 sheet 也可独立成页（`SubscribeSchedulePage` 包一层，`asSheet: false`）

### 4.7 媒体 / TR 工作台

- 页面：`lib/pages/media_page.dart`（13,213 B，底部第 4 个 Tab「TR 工作台」，`main_shell.dart:210`）、`lib/pages/transcript_demo_page.dart`（9,637 B）
- 控制器：`lib/data/media_library_controller.dart`（`MediaLibraryController`；`MediaImportStatus { idle, picking, ready, cancelled, error }`）；系统选择器 `lib/data/media_picker.dart`
- 演示语料：`lib/data/f1_media_catalog.dart`（12,249 B，车队无线电消息样本）

### 4.8 四个底部 Tab 的汇聚点

一切都在 `lib/pages/main_shell.dart`（10,788 B）：

- `IndexedStack` 内 4 个页面：`HomePage`、`SchedulePage`、`PaddockPage`、`MediaPage`（`main_shell.dart:186-208`）
- `NavigationBar` 四个目的地：「首页」「赛程」「排名」「TR 工作台」（`main_shell.dart:209-231`）
- 共享单例：`ScheduleController`、`NewsController`、`NewsLocalizationController`、`MediaLibraryController`、`CachedRaceResultRepository`（`main_shell.dart:47-51`、`:85-108`）
- `CalendarService` **按需创建**（`main_shell.dart:62-69`），只有真正打开日历功能才会打开数据库
- 生产同步：赛程指纹变化时自动把赛程同步进系统日历与提醒（`scheduleSyncFingerprint` `:239-262`、`syncScheduleForProduction` `:271-292`、`_runScheduleSync` `:146-188`）

---

## 5. 已实现功能清单

| # | 功能 | 主要文件位置 |
|---|---|---|
| 1 | 品牌启动页 → 主壳 | `lib/pages/brand_splash_page.dart`、`lib/app.dart` |
| 2 | 首页：当前 / 下一场大奖赛、新闻摘要、完整赛程入口 | `lib/pages/home_page.dart:106,141-152` |
| 3 | 赛程页：赛季分段（全部 / 待赛 / 已赛）、下赛季切换 | `lib/pages/schedule_page.dart:314-316, 397`、`lib/data/schedule_controller.dart` |
| 4 | 赛程双源交叉认证（仅单源的分站不发布，冲突标记 disputed） | `lib/data/multi_source_race_repository.dart`、`lib/domain/schedule_verification.dart` |
| 5 | 下赛季状态机与按需拉取分站环节 | `lib/data/schedule_controller.dart:90-105, 189-333` |
| 6 | 三级赛程进度判定（undated / upcoming / started / completed） | `lib/domain/race_progress.dart:26-40, 140-196` |
| 7 | 排位 / 正赛成绩展示（含最快圈、圈速、差距语义） | `lib/pages/session_result_page.dart`、`lib/widgets/race_session_highlights.dart` |
| 8 | 练习赛数据接入（OpenF1） | `lib/data/openf1/openf1_practice_repository.dart:20` |
| 9 | 新闻列表 + 分页 + 双源交叉认证徽标 | `lib/pages/news_page.dart`、`lib/widgets/news_cards.dart`、`lib/data/multi_source_news_repository.dart` |
| 10 | 新闻端侧离线翻译（ML Kit + F1 术语表），失败保留原文 | `lib/data/news_translator.dart`、`lib/data/news_localization_controller.dart` |
| 11 | 车手榜 / 车队榜 Tab + 车手详情 / 车队详情 | `lib/pages/paddock_page.dart:79-84, 381, 518` |
| 12 | 车队阵容与官方编辑内容（阵容调整说明） | `lib/data/team_roster.dart`、`lib/data/team_editorial_repository.dart`、`paddock_page.dart:656` |
| 13 | 赛道轮廓四层缎带绘制（投影 / 外暗边 / 中主体 / 内亮芯） | `lib/widgets/circuit_outline.dart:172-186`、`assets/circuits/*.json`（23 条） |
| 14 | 本地视频导入（系统文件选择器，不上传第三方） | `lib/pages/media_page.dart:58, 74-77`、`lib/data/media_library_controller.dart` |
| 15 | 订阅赛程独立页（五步流程，独立标题与返回） | `lib/pages/subscribe_schedule_page.dart`、`lib/pages/subscribe_flow_view.dart:103` |
| 16 | 订阅范围选择（整季 / 单场 / 单环节 / 自定义提醒提前量） | `subscribe_flow_view.dart:326, 404, 482, 683` |
| 17 | 重复订阅防护（已订阅范围显示「已订阅」徽标且不可点） | `subscribe_flow_view.dart:138-170`、`lib/data/calendar_service.dart:1710` |
| 18 | 已结束环节拦截（全范围已结束抛 `SubscriptionScopeFinishedException`，不留空订阅记录） | `lib/data/calendar_service.dart:147`、`subscribe_flow_view.dart:425` |
| 19 | 订阅结果反馈对话框（写入数 / 跳过 / 冲突 / 失败点名） | `lib/pages/subscribe_dialogs.dart`、`lib/data/calendar_service.dart:1764` |
| 20 | 写系统日历（带自有标记，增删改查） | `lib/data/calendar_gateway.dart`、`android/.../CalendarBridge.kt` |
| 21 | 本地闹钟提醒（UTC 绝对时刻；精确闹钟被拒时降级为非精确） | `lib/data/calendar_gateway.dart`、`android/.../ReminderBridge.kt` |
| 22 | 过期提醒拒绝排期（触发时间已过不排期，Dart / Kotlin 双侧同一边界） | `android/.../ReminderRebuildPolicy.kt:60-82`、`lib/data/calendar_service.dart:1215` |
| 23 | 重启 / 改时间后自动重建闹钟 | `android/.../ApexReminderReceiver.kt`、`ReminderBridge.rescheduleAll()` |
| 24 | 权限页与系统设置跳转（永久拒绝如实上报） | `lib/pages/permission_settings_page.dart`、`android/.../PermissionsBridge.kt` |
| 25 | 订阅管理（取消订阅、开关日历 / 提醒） | `lib/pages/subscription_manage_page.dart`、`lib/data/calendar_service.dart:544, 623, 659` |
| 26 | 生产自动同步（赛程指纹变化 → 同步日历 + 重排提醒） | `lib/pages/main_shell.dart:146-188, 239-292` |
| 27 | 历年归档：赛季列表、分站、正赛 / 排位成绩 | `lib/pages/archive_page.dart:125-126, 706-747`、`lib/data/f1db/f1db_archive_repository.dart` |
| 28 | 统一加载 / 空 / 错误三态组件 | `lib/widgets/data_states.dart` |
| 29 | 应用内主题与全局背景 | `lib/theme/apex_theme.dart`、`lib/widgets/apex_backdrop.dart` |

---

## 6. 尚未完成的功能

| 事项 | 现状与证据 |
|---|---|
| **TR 工作台仅完成导入入口与界面框架** | `lib/pages/media_page.dart:157-159` 三行明确写「音频提取 / 离线 ASR / 离线翻译」的值为「待接入」；`:197` 副标题「音频处理与离线 ASR 尚未接入」；`lib/pages/media_page.dart:84` 的「TR 同步演示」按钮跳到 `TranscriptDemoPage`（`media_page.dart:173`），演示数据来自静态目录 `lib/data/f1_media_catalog.dart`，**不是真实 ASR 管线** |
| **新闻翻译为通用离线翻译，非 F1 语境优化** | `lib/data/news_translator.dart:36-40` 注释明确：`F1NewsTranslator` 只在通用引擎外套一层术语表，「不宣称把端侧模型变成人工级语境翻译」；术语表后处理见 `F1Terminology.postprocess` |
| **Release 正式打包与签名未执行** | `build/app/outputs/flutter-apk/app-release.apk` 存在（105,771,107 B，时间戳 2026-12-07 21:35:34），但**早于第十四轮改动**，且本轮未生成真实签名密钥（见 `DECISIONS.md` D-044「边界」段：未生成真实签名密钥） |
| **物理真机未验证** | `DECISIONS.md` D-044「集成用例口径的查实」明确：当前可证口径为「用例 10 条、累计执行 12 次」，**全部在模拟器执行，无任何一条在物理真机上跑过**；本轮只产出真机验证清单（`docs/delivery/phase1-remediation-2026-12-07/REMINDER_PHYSICAL_DEVICE_CHECKLIST.md`），由用户自行在手机上执行 |
| **历史赛事数据库首次使用前需先完成一次下载** | `pubspec.yaml:26-28` 只声明 `assets/circuits/` 与 `assets/branding/`，**不含 `assets/f1db/`**，故 74 MB 的 F1DB 不在 APK 内；`F1dbArchiveRepository.prepare()`（`lib/data/f1db/f1db_archive_repository.dart:33-35`）第一步即调用下载器；UI 上对应「准备历年数据」按钮（`lib/pages/archive_page.dart:260`） |
| **练习赛与冲刺赛的历年成绩待接入** | `lib/pages/archive_page.dart:687`：「当前历年模块提供排位赛和正赛成绩；练习赛与冲刺赛仍待后续接入。」 |
| **F1DB 下载 / 归档 POC 仍是独立调试入口** | `lib/f1db_poc_main.dart`、`lib/f1db_download_poc_main.dart` + `lib/pages/f1db_poc_page.dart`、`f1db_download_poc_page.dart` 构成 2 个不进主 App 的调试入口 |

---

## 7. 已知问题及源码位置

> 原则：只列**有源码证据**的问题。每条给出 `文件:行号`。

### 7.1 `subscribe_flow_view.dart` 职责过重（36,545 B）

- 文件大小 **36,545 B**、代码行数超过 1,100 行（最后一个顶层类在 `subscribe_flow_view.dart:1109`）。
- 一个文件同时承担：流程状态机（`SubscribeStep` 五步，`:103`）、已订阅范围查询（`:138`）、日历列表加载（`:172`）、主构建（`:200`）、范围瓦片（`:326`）、赛季选择（`:404`）、赛季结束对话框（`:425`）、分站选择弹层（`:482`、`:806`）、自定义提前量（`:683`）、日历 / 提醒开关与权限申请（`:717-772`）、确认与提交（`:773`）。
- 同一文件内还并列 5 个私有组件类：`_RacePickerSheet`（`:806`）、`_PickerTile`（`:951`）、`_FeatureTile`（`:998`）、`_ChoiceTile`（`:1029`）、`_ConfirmRow`（`:1109`）。
- 影响：任何一步的改动都要在同一个大文件里定位；测试粒度被迫放在 `test/subscribe_scope_picker_test.dart` 这类外部黑盒用例上。

### 7.2 2027 赛季 F1 官方年历中 R6 miami 与 R13 hungary 的周末文案解析为空

- 解析器只在赛道卡片里匹配「`D - D Mon`」形式的文案（`lib/data/f1official/f1_official_parser.dart:184-186`）：

```dart
final weekendMatch = RegExp(
  r'typography-module_technical-[a-z0-9-]+__[^>]*>([0-9]{1,2} - [0-9]{1,2} [A-Za-z]{3})<',
).firstMatch(tile);
```

- 匹配失败时 `weekendText` 取空串（`:187`），`_weekendOf` 随即返回 `null`（`:188`、`:206-215`），于是该分站的 `weekendStart` / `weekendEnd` 均为 `null`。
- 下游表现：`lib/data/f1official/f1_official_race_repository.dart:117` 把空文案转成 `weekendText: null` 传给 `Race`；该分站在交叉认证时**失去了「比赛在哪几天」这一维度的可比性**，只能退化为「无日期」状态（对应 `lib/domain/race_progress.dart:26-33` 的 `undated`）。
- 影响面：赛程双源交叉（`multi_source_race_repository.dart`）对这两站的一致性判定必然降级；下赛季状态机与「赛程是否已结束」的判定也会把这两站当作未定日期处理。
- 说明：R6 miami 与 R13 hungary 的具体定位来自 2026-12-08 的现场抓取记录（本次审查未联网复抓）；源码层面的可确证事实是**上述正则只接受单一格式**这一处脆弱点。

### 7.3 `official_circuit_map.dart` 对 bahrain 做了赛道特判

- `lib/data/f1official/official_circuit_map.dart:20-23`：

```dart
if (slug == 'bahrain') {
  // The 2026 Bahrain Grand Prix was held at Sepang, the 2027 race is
  // back in Bahrain. The track name tells the two apart.
  return track.toLowerCase().contains('kuala lumpur') ? 'sepang' : '';
}
```

- 上下文：该文件头注释 `:12-14` 说明「2026 赛季的巴林大奖赛实际在马来西亚举办，URL slug 相同但赛道不同」。
- 问题性质：这是**按赛季硬编码的业务规则写进了通用映射表**。一旦 2026 赛季的「Kuala Lumpur」命名不再出现在 track 字段，或出现第二个「在别处举办的巴林站」，该特判就会给出错误或空的赛道 id（此时页面会退化为通用占位图，而不是错误地画出另一条赛道 —— 这是它的保护性设计，但仍然是隐性依赖）。
- 同类脆弱点：`_circuitIdsBySlug`（`:33-57`）与 `_zonesBySlug`（`:59-84`）两张表都是**白名单**，未知 slug 一律返回空（`:18`、`:29`）。

### 7.4 其他有源码证据的问题

| 问题 | 位置 |
|---|---|
| 日历服务单文件集中度过高：`calendar_service.dart` 达 **67,799 B**，对外暴露约 30 个公开成员（`buildSnapshots` `:203`、`syncSchedule` `:264`、`subscribe` `:404`、`cancelSubscription` `:544`、`writeCalendarEvents` `:946`、`scheduleReminders` `:1104`、`markReminderFired` `:1215`、`reschedulePendingReminders` `:1235` 等） | `lib/data/calendar_service.dart` |
| F1DB 的 74 MB 数据库文件在仓库内以**两份**存在（`poc/f1db/f1db.db` 与 `assets/f1db/f1db-v2026.22.0.db`，均 74,235,904 B） | `poc/f1db/`、`assets/f1db/` |
| 集成测试只在模拟器执行；`reminder_native_test.dart` 第二条在 2026-12-08 补强断言后**未在设备上复跑** | `DECISIONS.md` D-044 |
| 第十四轮改动全部停留在工作区（90 个未提交条目），无任何提交可回滚 | `git status --porcelain` |
| 探针文件 `test/_visual_probe_test.dart` 曾导致全量测试挂起，现已移至 `tool/probes/`（`_probe_assets.dart`、`_visual_probe.dart`），但**探针仍留在仓库内**，后续维护者可能误将其移回 `test/` | `tool/probes/`、`test/` |

---

## 8. 测试覆盖范围与局限

### 8.1 单元 / Widget 测试

- **303 条真实用例、48 个测试文件，全量通过**（`00:10 +303: All tests passed!`）。
- JSON reporter 复核口径：351 条 `testStart` = 48 条「文件加载」伪用例 + 303 条真实用例，0 失败。
- `dart analyze lib` → **No issues found!**。
- 分布特点（按文件名归类）：
  - **日历 / 提醒专项 11 个文件、103 条用例**，全部通过。文件包括 `calendar_service_test.dart`、`calendar_advanced_test.dart`、`calendar_page_test.dart`、`calendar_permission_test.dart`、`calendar_production_wiring_test.dart`、`calendar_reminder_expiry_cancel_test.dart`、`calendar_reminder_fired_test.dart`、`calendar_reminder_ownership_test.dart`、`calendar_schedule_resync_test.dart`、`calendar_subscription_guard_test.dart`、`calendar_sync_recovery_test.dart`。
  - 其余 37 个文件覆盖：赛程交叉认证（`schedule_verification_test.dart`、`schedule_season_pages_test.dart`、`schedule_controller_test.dart`）、三级进度（`race_progress_test.dart`）、赛道轮廓（`circuit_outline_test.dart`）、新闻双源（`news_cross_check_test.dart`、`news_cross_check_ui_test.dart`、`news_feed_test.dart`）、F1DB（`f1db_*_test.dart` 4 个）、周末与练习赛（`weekend_schedule_test.dart`、`practice_result_test.dart`、`weekend_track_snapshot_test.dart`）、编辑内容（`driver_editorial_test.dart`、`team_editorial_test.dart`、`team_roster_test.dart`）、翻译（`f1_translation_test.dart`）、页面级（`archive_page_test.dart`、`brand_splash_page_test.dart`、`subscribe_scope_picker_test.dart` 等）。
- 结构特点：**日历 / 提醒占全部用例的约三分之一**，是本工程测试投入最重的模块；反之 TR 工作台、翻译质量、主题 / 无障碍几乎没有专门用例。

### 8.2 集成测试

- `integration_test/` 共 **5 个文件、10 条用例**：`calendar_lifecycle_native_test.dart`（3）、`calendar_native_test.dart`（3）、`calendar_production_wiring_e2e_test.dart`（1）、`reminder_fired_native_test.dart`（1）、`reminder_native_test.dart`（2）。
- 累计执行 **12 次**（API 36 执行 10 条 + API 25 复跑 2 条）。
- **全部在模拟器执行，无任何一条在物理真机上跑过**（依据 `DECISIONS.md` D-044 逐条设备记录核对）。
- `reminder_native_test.dart` 第二条在 2026-12-08 补强断言后**未在设备上复跑**。

### 8.3 局限（必须写清楚的口径）

1. **Mock 替身不等于真机行为**。测试使用的平台替身是 `test/support/fake_calendar_platform.dart`（`FakeCalendarPlatform`，`:8`）与 `test/support/fake_services.dart`（`FakeRaceRepository` `:11`、`FakeScheduleSource` `:48`、`FakeNewsRepository` `:107`、`FakeNewsTranslator` `:158`、`FakeMediaPicker` `:171`）。
   - 通过 `FakeCalendarPlatform` 断言的是**本 APP 对平台调用的参数与顺序**，**不验证** Android Calendar Provider 是否真的写入了事件、是否真的出现在系统日历 App 里、事件被用户手动删掉后能否自愈；
   - 通过 `FakeScheduleSource` 断言的是**双源交叉算法的判定逻辑**，**不验证**真实 Jolpica 与 F1 官网的 HTML 结构是否仍然与解析器匹配；
   - 通过 `FakeNewsTranslator` 断言的是**翻译调度与缓存逻辑**，**不验证** ML Kit 端侧模型的真实译文质量。
2. **单测全绿 ≠ 现场数据可用**。解析器对官网 HTML 结构敏感（§7.2、§7.3 即为实例），这类风险只能在真实抓取时暴露。
3. **模拟器 ≠ 真机**。精确闹钟、开机自启、厂商后台限制、通知渠道权限在真机上的行为与模拟器不同，**尚未验证**。
4. **探针文件教训**：本轮全量测试曾因 `test/_visual_probe_test.dart`（探针文件）挂起，已移至 `tool/probes/`。任何新增测试文件都必须是**自动结束**的用例，不得含长时等待或手动交互。

---

## 9. APK 版本与构建状态

| 项 | 值 |
|---|---|
| Debug APK 路径 | `build/app/outputs/flutter-apk/app-debug.apk` |
| 大小 | **254,362,802 B**（实测 `Get-Item`） |
| SHA-256 | **`0E408F1B0F1B979577FF07E0AF81FCC9B857BFD833BD8AEA2D6DB1157E137970`**（实测 `Get-FileHash`） |
| 构建时间 | **2026-12-08 19:58:54**（实测 `LastWriteTime`） |
| 是否含第十四轮代码 | **是**（构建时间晚于本轮全部源码改动） |
| Release APK | `build/app/outputs/flutter-apk/app-release.apk`，**105,771,107 B**，时间戳 **2026-12-07 21:35:34** → **早于本轮改动**，不是当前代码的产物 |
| 构建命令 | `gradlew :app:assembleDebug "-Pkotlin.incremental=false" --no-daemon --offline` |

**关于 `-Pkotlin.incremental=false`**：该参数**必须带上**。本工程在 D 盘工作副本上构建时，如果不关闭 Kotlin 增量编译，会命中 Kotlin 增量缓存报错导致构建失败（`DECISIONS.md` 多轮构建记录中一致使用该参数，例如 D-044 的 APK 重建记录）。

**关于两个 APK 的区分**：用户手机上的旧 APK（构建于 12-08 11:37，SHA 前缀 `C0161FE3…`）**不包含**第十四轮代码。现场验证必须使用 12-08 19:58:54 构建的 Debug APK（SHA `0E408F1B…`），否则结论无效。

**未验证项**：本次审查**没有**执行任何构建，也没有安装到模拟器或真机；上表中的 Debug APK 数值是对**已存在产物**的只读测量。

---

## 10. 建议接手者独立开发的模块划分

按「边界清晰 / 可独立推进 / 不互相踩」排序。建议按 **M1 → M2 → M3 → M4 → M5** 顺序推进。

### M1｜F1DB 归档与历年模块（建议最先做）

- **入口文件**：`lib/pages/archive_page.dart`、`lib/data/f1db/f1db_archive_repository.dart`
- **对外接口**：`ArchiveRepository`（`prepare` / `seasons` / `races` / `fetchResult` / `close`，`f1db_archive_repository.dart:12-19`）；页面出口 `ArchiveRacePage`（`:491`）、`SessionResultPage`（`:706`、`:733`）
- **耦合点**：`lib/data/f1db/f1db_archive_mapper.dart`（F1DB 行 → `SessionResult` 的映射）、`lib/domain/archive.dart`、`lib/pages/session_result_page.dart`（共用成绩表组件）、Kotlin 通道 `dev.apexradio.apex_radio/f1db_poc`（`sha256` / `availableBytes` / `extractF1db`，`MainActivity.kt:31-52`）
- **建议范围**：补齐练习赛 / 冲刺赛历年成绩（当前缺失，`archive_page.dart:687`）；把 74 MB 数据库的下载 / 校验 / 更新做成可观测的状态机（当前只有一次性「准备历年数据」按钮，`:260`）
- **为什么先做**：数据边界最清晰（本地只读 SQLite），不涉及 Flutter 界面框架改动与系统权限。

### M2｜TR 工作台链路

- **入口文件**：`lib/pages/media_page.dart`、`lib/pages/transcript_demo_page.dart`
- **对外接口**：`MediaPicker`（`lib/data/media_picker.dart`）、`MediaLibraryController`（`importVideo` / `items` / `status` / `errorMessage`）、`NewsTranslator`（可复用端侧翻译器）
- **耦合点**：`file_picker` 依赖（`pubspec.yaml:12`）；若引入离线 ASR 需要新增原生依赖，**会动到 `android/app/build.gradle.kts`**，请与 M4 的原生改动排期错开
- **建议范围**：把「音频提取 / 离线 ASR / 离线翻译」三行「待接入」（`media_page.dart:157-159`）换成真实实现，并让 `TranscriptDemoPage` 的静态语料（`lib/data/f1_media_catalog.dart`）与真实管线共用渲染层

### M3｜翻译质量（F1 语境）

- **入口文件**：`lib/data/news_translator.dart`、`lib/data/news_localization_controller.dart`
- **对外接口**：`NewsTranslator.translate` / `close`（`news_translator.dart:6-9`）；`NewsLocalizationController.translationFor`（`news_localization_controller.dart:39`）
- **耦合点**：`F1Terminology` 术语表（`news_translator.dart:59` 起）；`lib/widgets/bilingual_text.dart`；新闻列表与详情页的中英双语展示
- **建议范围**：扩术语表 + 句式规则；为「同一句英文在不同上下文译法不同」建立评测集（当前**没有**任何译文质量的自动化断言，`test/f1_translation_test.dart` 只测调度逻辑）
- **注意**：`F1NewsTranslator` 刻意保持「不宣称人工级」（`news_translator.dart:36-40`），任何改进都应保留英文原文可见

### M4｜离线缓存层

- **入口文件**：`lib/data/cached_race_result_repository.dart`、`lib/data/sqflite_app_store.dart`、`lib/data/app_database_schema.dart`
- **对外接口**：`AppStore` 接口（`app_store.dart:281-367`）、`CachedRaceResultRepository`、`scheduleSyncFingerprint`（`main_shell.dart:239`）
- **耦合点**：**最高**。日历订阅、提醒重排、赛程同步都依赖同一份 store 与同一套指纹算法；改 schema 需要同步 `app_database_schema.dart` 的 `version`（当前 `version = 3`，`:8`）与 `migrations`（`:114`）
- **建议范围**：只加只读缓存表，不动 `session_snapshot` / `subscription` / `reminder` 的既有语义；把「赛程变更 → 重排提醒」的判定从 `main_shell.dart` 下沉到服务层

### M5｜UI 主题与无障碍

- **入口文件**：`lib/theme/apex_theme.dart`、`lib/widgets/common.dart`、`lib/widgets/data_states.dart`
- **对外接口**：`buildApexTheme()`、`AppScrollBehavior`、`DataLoadingPanel` / 空态 / 错误态组件
- **耦合点**：全页面；改动视觉会同时影响 `docs/verification/` 里已有的截图基线（评审材料需要重新出图）
- **建议范围**：补语义标签、对比度、动态字号、屏幕阅读器顺序（当前**没有**任何无障碍专项用例）

---

## 11. 模块间接口与依赖关系

> 这一节回答「改这里会影响哪里」。

### 11.1 MethodChannel（唯一跨语言边界）

| Channel 名 | 方向 | 方法 |
|---|---|---|
| `dev.apexradio.apex_radio/calendar` | Dart → Kotlin | `listCalendars`、`createEvents`、`updateEvents`、`readEvents`、`deleteEvents`、`findEventByUri` |
| `dev.apexradio.apex_radio/permissions` | Dart → Kotlin | `checkPermissions`、`canScheduleExactAlarms`、`requestCalendarPermission`、`requestNotificationPermission`、`requestExactAlarmPermission`、`openAppSettings` |
| `dev.apexradio.apex_radio/reminders` | Dart → Kotlin | `scheduleReminders`、`cancelReminders` |
| `dev.apexradio.apex_radio/reminders` | **Kotlin → Dart** | `onReminderFired`（携带 `reminderId`；Dart 侧常量 `CalendarGateway.reminderFiredMethod`，`calendar_gateway.dart:40`） |
| `dev.apexradio.apex_radio/f1db_poc` | Dart → Kotlin | `sha256`、`availableBytes`、`pssKb`、`extractF1db` |

**改动影响**：新增 / 删除任一方法，必须同时改 **Kotlin 处理分支** + **`lib/data/calendar_gateway.dart` 的调用点**；两处不一致时 Dart 侧只会得到 `MissingPluginException`，被 `_invokeMap` / `_invokeList` 包装成 `CalendarPlatformException`（`calendar_gateway.dart:270-320`）。

### 11.2 仓储抽象（新增数据源的接入点）

- `ScheduleSource`（`lib/data/schedule_source.dart`）：`verifySeason(data)` / `fetchSeason(season)` / `fetchSessions(season, round)` —— 新增一个赛程源只需实现这 3 个方法。
- `RaceRepository`（`lib/data/race_repository.dart`）、`RaceResultRepository`（`lib/data/race_result_repository.dart`）、`ArchiveRepository`（`lib/data/f1db/f1db_archive_repository.dart:12`）、`NewsRepository`（`lib/data/news_repository.dart`）、`NewsTranslator`（`lib/data/news_translator.dart:6`）、`MediaPicker`（`lib/data/media_picker.dart`）、`AppStore`（`lib/data/app_store.dart:281`）。

### 11.3 Controller 的公开 getter（页面只读这些）

- `ScheduleController`：`status`、`data`、`errorMessage`、`isLoading`、`currentVerification`、`nextSeason`、`nextVerification`、`nextSeasonStatus`、`nextSeasonError`、`isLoadingNextSessions`、`nextSessionsRead`、`isCurrentSeasonFinished`、`showsNextSeason`（`schedule_controller.dart:81-121`）
- `NewsController`、`NewsLocalizationController`、`MediaLibraryController` 同理（均为 `ChangeNotifier`，页面通过 `AnimatedBuilder` / `ListenableBuilder` 订阅）
- `MainShell` 持有的 5 个单例在 `main_shell.dart:47-51`，**注入点**在 `ApexRadioApp` 的可选构造参数（`app.dart:16-21`），这也是测试不联网跑通的原因

### 11.4 页面间传参 key / 构造参数

| 页面 | 关键入参 | 位置 |
|---|---|---|
| `SubscribeSchedulePage` | `service`、`data`、`initialSelection`、`onCompleted` | `subscribe_schedule_page.dart:13-25` |
| `SubscribeFlowView` | `service`、`data`、`initialSelection`、`onCompleted`、`asSheet` | `subscribe_flow_view.dart:57` 起 |
| `SchedulePage` | `controller`、`resultRepository`、`calendarService`、`autoSyncError` | `main_shell.dart:194-200` |
| `CalendarPage` | `service` | `calendar_page.dart:24` |
| `SubscriptionManagePage` | `service` | `subscription_manage_page.dart:15` |
| `PermissionSettingsPage` | `service` | `permission_settings_page.dart:16` |
| `ArchivePage` | `repository`（可注入，默认 `F1dbArchiveRepository`） | `archive_page.dart:26, 36` |
| `ArchiveRacePage` | `race`、`repository` | `archive_page.dart:492` |
| `HomePage` | `controller`、`newsController`、`localizationController`、`resultRepository`、`onOpenSchedule` | `main_shell.dart:186-193` |
| `MediaPage` | `controller` | `main_shell.dart:208` |

**跨页通信机制**：项目**不使用**路由传参包或状态管理框架（无 provider / riverpod / go_router 依赖，见 `pubspec.yaml`），全部靠**构造参数 + Navigator push** 与 **`ChangeNotifier` 共享单例**。

### 11.5 关键内部契约（改动时需同步）

- `internalEventId`：App 内部事件标识，写入系统日历时同时写进 `CUSTOM_APP_URI`；`findEventByUri` 用它反查（`calendar_gateway.dart:96-105`），**不按标题或时间匹配**
- `subscriptionId`：由 `_subscriptionId(...)` 确定性生成（`calendar_service.dart:1743`）；`reminderId = 'rem:$internalEventId'`（`calendar_service.dart:1762`）
- `scheduleSyncFingerprint`：只包含**能影响日历事件**的字段（`main_shell.dart:239-262`），因此改指纹算法会直接改变自动同步的触发时机
- `ReminderRebuildPolicy.requestCode(reminderId) = reminderId.hashCode()`（`ReminderRebuildPolicy.kt:86`）：Dart 与 Kotlin 必须对同一 `reminderId` 得出同一 request code，否则会排出两个闹钟
- **过期边界**：Dart 与 Kotlin 两侧统一为 `trigger <= now` 即过期（`ReminderRebuildPolicy.kt:60-61`；Dart 侧 `calendar_service.dart` 的过期分支）

---

## 12. 事实状态分级表

**分级定义**
① **已通过源码确认** —— 本次审查实际读取源码即可确证，无需运行。
② **已通过测试验证** —— 有对应的自动化测试用例，且测试结果已记录为通过。
③ **仅有设计方案尚未实现** —— 代码里只有接口 / 骨架 / 占位文字，没有可用实现。
④ **尚未验证的推测** —— 没有直接证据，属于推断或尚未有人复核过的判断。

| # | 结论 | 级别 | 依据 |
|---|---|---|---|
| 1 | 项目为 Flutter Android 应用，版本 `0.1.0+1`，Dart `^3.14.0` | ① | `pubspec.yaml:1-8` |
| 2 | Git 在 `main` @ `5e6f7087…`，无 remote，90 个未提交条目（36 M + 54 ??） | ① | `git status --porcelain` 实测 |
| 3 | `lib/` 112 个 dart 文件，`lib/pages/` 20 个文件，19 个顶层 Page 类，主 App 内 17 个 | ① | 目录枚举 + `grep "^class .*Page"` |
| 4 | Kotlin 原生层共 6 个文件，四条 MethodChannel | ① | 目录枚举 + `MainActivity.kt:17-66` |
| 5 | Dart 侧所有平台调用收敛于 `CalendarGateway` | ① | `lib/data/calendar_gateway.dart:22-40` |
| 6 | 删除日历事件只针对带 `CUSTOM_APP_PACKAGE` + `CUSTOM_APP_URI` 标记的事件 | ① | `CalendarBridge.kt:11-19`、`calendar_gateway.dart:139-142` |
| 7 | 提醒触发时刻为 UTC 绝对时刻，换时区不移动提醒 | ① | `ReminderBridge.kt:13-21` |
| 8 | 过期提醒在 Dart / Kotlin 两侧都会被拒绝排期 | ① | `ReminderRebuildPolicy.kt:60-82` |
| 9 | 赛程 / 新闻均为双源交叉；单源条目不发布或被标记 | ① | `multi_source_race_repository.dart:14-21`、`multi_source_news_repository.dart:9-21` |
| 10 | 三级进度枚举为 undated / upcoming / started / completed | ① | `lib/domain/race_progress.dart:26-40` |
| 11 | 赛道轮廓为四层（投影 / 外暗边 / 中主体 / 内亮芯） | ① | `lib/widgets/circuit_outline.dart:172-186` |
| 12 | 数据库 schema 版本 3，含 6 张业务表 | ① | `lib/data/app_database_schema.dart:8-114` |
| 13 | F1DB 数据库**不在** APK 打包资源内 | ① | `pubspec.yaml:26-28` vs `assets/f1db/` |
| 14 | `dart analyze lib` → No issues found! | ② | 上级提供的已实测事实 |
| 15 | 单测 303 例 / 48 文件全量通过 | ② | 上级提供的已实测事实（JSON reporter 复核 351 = 48 + 303） |
| 16 | 日历 / 提醒专项 11 文件 103 例通过 | ② | 上级提供的已实测事实 + 本次实测文件清点一致 |
| 17 | 集成测试 10 条用例、累计执行 12 次 | ② | 上级提供的已实测事实 + `integration_test/` 文件清点一致 |
| 18 | 全部集成执行均在模拟器，**无一条在物理真机** | ② | `DECISIONS.md` D-044 逐条设备记录 |
| 19 | `reminder_native_test.dart` 第二条补强断言后未在设备复跑 | ② | `DECISIONS.md` D-044 |
| 20 | Debug APK 254,362,802 B / SHA `0E408F1B…` / 2026-12-08 19:58:54 | ① | 本次实测 `Get-Item` + `Get-FileHash` |
| 21 | Release APK 105,771,107 B / 2026-12-07 21:35:34，早于本轮改动 | ① | 本次实测 `Get-Item` |
| 22 | 构建必须带 `-Pkotlin.incremental=false` | ② | `DECISIONS.md` 多轮构建记录（D-044 等） |
| 23 | TR 工作台的音频提取 / 离线 ASR / 离线翻译为「待接入」 | ③ | `lib/pages/media_page.dart:157-159`（UI 上直接写明） |
| 24 | 历史模块缺练习赛 / 冲刺赛历年成绩 | ③ | `lib/pages/archive_page.dart:687`（UI 文案写明「待后续接入」） |
| 25 | 新闻翻译只是通用引擎 + 术语表，非 F1 语境优化 | ③ | `lib/data/news_translator.dart:36-40` |
| 26 | Release 正式签名未执行 | ③ | `DECISIONS.md` D-044「未生成真实签名密钥」 |
| 27 | 物理真机上的日历写入 / 闹钟 / 开机重排行为**尚未验证** | ④ | 无真机记录；现有清单 `REMINDER_PHYSICAL_DEVICE_CHECKLIST.md` 只是待执行清单 |
| 28 | 2027 年历 R6 miami / R13 hungary 周末文案解析为空 | ④ | 源码可确证「正则只接受 `D - D Mon`」（`f1_official_parser.dart:184-186`）与「空文案 → null」（`:187-188`、`f1_official_race_repository.dart:117`）；但**具体是哪两个分站**来自 2026-12-08 的现场抓取记录，本次未联网复抓 |
| 29 | `official_circuit_map.dart` 对 bahrain 的特判在 2027 赛季会失效 | ④ | 特判本身是 ①（`:20-23`），但「2027 回到巴林」的赛季假设随官方赛历变化而变化，属推测 |
| 30 | 真实 Jolpica / F1 官网 / Autosport 的接口与 HTML 结构当前仍与解析器匹配 | ④ | Mock 替身不验证真实网络；本次审查未联网 |
| 31 | 单测全绿可外推到真机行为 | ④（应明确否定） | `test/support/fake_calendar_platform.dart`、`fake_services.dart` 的替身性质决定 |
| 32 | `subscribe_flow_view.dart`（36,545 B）与 `calendar_service.dart`（67,799 B）应在接手后拆分 | ④ | 文件大小与成员数量是 ①；「应当拆分」是工程判断，属推测性建议 |
| 33 | F1DB 的两个 74 MB 副本会导致仓库体积与分发问题 | ④ | 两文件存在是 ①；体积影响是推测 |
| 34 | 模拟器 `emulator-5554`（Android 16 / API 36）当前是否在运行 | ④ | 本次审查**未**执行 `adb devices`（避免触碰模拟器状态），按上级说明「可能正在运行」 |

---

## 附录 A｜本次审查执行的动作（只读）

- 读取：`pubspec.yaml`、`lib/` 全部 112 个 dart 文件的文件清单、6 个 Kotlin 文件全文、`DECISIONS.md`（D-044 段）、`lib/pages/main_shell.dart`、`lib/data/calendar_gateway.dart`、`lib/data/calendar_service.dart`（公开成员）、`lib/data/schedule_controller.dart`、`lib/data/multi_source_race_repository.dart`、`lib/data/multi_source_news_repository.dart`、`lib/data/news_translator.dart`、`lib/data/media_library_controller.dart`、`lib/data/f1db/f1db_archive_repository.dart`、`lib/data/f1db/f1db_asset_installer.dart`、`lib/data/app_database_schema.dart`、`lib/data/app_store.dart`、`lib/data/schedule_source.dart`、`lib/domain/race_progress.dart`、`lib/domain/schedule_verification.dart`、`lib/widgets/circuit_outline.dart`、`lib/pages/subscribe_flow_view.dart`（结构）、`lib/pages/subscribe_schedule_page.dart`、`lib/pages/media_page.dart`、`lib/pages/paddock_page.dart`、`lib/pages/schedule_page.dart`、`lib/pages/home_page.dart`、`lib/pages/archive_page.dart`、`lib/data/f1official/f1_official_parser.dart`、`lib/data/f1official/official_circuit_map.dart`、`lib/data/f1official/f1_official_race_repository.dart`、`test/support/` 两个替身文件。
- 测量：`git status --porcelain`（90 条）、文件清单与字节数、`Get-FileHash`（Debug APK）、`Get-Item`（两个 APK 的时间戳与大小）。
- **未执行**：任何 Git 写操作、Gradle 构建、`flutter test`、`dart analyze`、模拟器安装 / 卸载、文件写入（除本文件）。
