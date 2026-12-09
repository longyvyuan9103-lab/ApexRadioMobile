# 交接勘误补充（2026-12-09）

本文件是对已验收交接文档 `README_HANDOFF.md` 与 `GEMINI_HANDOFF_2026-12-08.md` 的**补充**，不修改那两份文档的任何正文。
凡两份文档与本文件不一致处，以本文件的实测值为准。

- 工程目录：`D:\ApexRadio`（唯一正式工程目录）
- 分支 / HEAD：`main` @ `5e6f7087d64223a23dd6fa4d074081bb26df6239`，无 remote
- 复测时间：2026-12-09 00:30–01:50（三轮修复后重新实测）

## 1. 过期值与实测真值

| # | 项目 | 文档中的值 | 实测真值（2026-12-09 最新） | 复测命令 |
|---|---|---|---|---|
| 1 | Debug APK 的 SHA-256 | `0E408F1B0F1B979577FF07E0AF81FCC9B857BFD833BD8AEA2D6DB1157E137970`（`GEMINI_HANDOFF_2026-12-08.md:345`、`:353`、`:487`）；`README_HANDOFF.md:22` 写作 `93F0F1EC…` | `B95FE9A5AD38E025957B945DE9E5A8D788D328364B7DB4D6D3649C9AF3E61943` | `Get-FileHash build\app\outputs\flutter-apk\app-debug.apk -Algorithm SHA256` |
| 2 | Debug APK 的大小 | 254,362,802 B（`:344`、`:487`） | 254,583,135 B | `Get-Item build\app\outputs\flutter-apk\app-debug.apk` |
| 3 | Debug APK 的构建时间 | 2026-12-08 19:58:54（`:346`、`:353`、`:487`） | 2026-12-09 01:45:26 | `(Get-Item …).LastWriteTime` |
| 4 | 工作区未提交条目数 | 90 条（36 M + 54 ??）（`:303`、`:467`、`:506`） | 115 行（47 M + 68 ??） | `git status --porcelain` |
| 5 | 自动化测试通过数 | 322 项（`PPT_FINAL_SPEECH_FINAL_V2.md:187` 同口径） | **340 项**（`flutter test` → `00:12 +340: All tests passed!`） | `flutter test` |
| 6 | lib/pages 顶层公开 Page 类数量 | 19 个（`:85`、`:92`、`:468`） | **19 个，该口径仍成立，本项并未过期。** `lib/pages/` 目录下 dart 文件为 20 个（`subscribe_flow_view.dart` 不含公开 Page 类）；把 `lib/widgets/media_viewer.dart` 的 `MediaViewerPage` 与 `lib/widgets/news_cards.dart` 的 `NewsArticlePage` 一并计入时才是 21 个 | `Select-String -Path lib\pages\*.dart -Pattern '^class [A-Za-z][A-Za-z0-9_]*Page\b'` |
| 7 | DECISIONS.md 最后一条决策 | D-044（`:73`） | **D-045**「补齐巴林赛道轮廓资产与 2027 赛季巴林站点位映射」（2026-12-08 21:55-22:40） | `Select-String -Path DECISIONS.md -Pattern '^### D-'` |
| 8 | lib/ 的 dart 文件数 | 112（`:468`） | 115（第一轮修复新增 3 个；第二、三轮未新增 lib 文件） | `Get-ChildItem lib -Filter *.dart -Recurse -File` |
| 9 | lib/data 的 dart 文件数 | 56（`:91`） | 52（新增 `circuit_coordinates.dart` 1 个；修复前为 51） | 同上，限定 `lib\data` |
| 10 | lib/widgets 的 dart 文件数 | 24（`:93`） | 24（新增 `countdown_clock.dart`、`race_countdown_card.dart` 2 个；修复前为 22） | 同上，限定 `lib\widgets` |
| 11 | test/ 的 dart 文件数 | 文档未登记 | 58（第一轮新增 `next_season_test.dart`，第二轮新增 `cross_check_notice_test.dart`，第三轮新增 `season_aware_official_url_test.dart`） | `Get-ChildItem test -Filter *.dart -Recurse -File` |

> 第 6 项此前被误列为过期值，属口径混淆：两份文档说的就是 `lib/pages/` 口径的 19 个公开 Page 类，实测仍是 19 个，此处一并更正。
> 第 5 项在 PPT 讲稿中以「322 项」出现；PPT 已冻结、本轮未重导，该数字在 PPT 侧仍是旧值，仅在此处记录当前真值。

## 2. 关于 Debug APK 体积变化的说明（重算，当前产物 vs 上一版产物）

当前产物 `B95FE9A5…`（254,583,135 B）与上一版产物 `430A3B5B…`（254,581,624 B）**条目集合完全等价**，体积差只是本轮代码差异：

- 条目数：两者均为 **542** 条；条目名差集为空（双向为空）。
- 内容差异：仅 `assets/flutter_assets/kernel_blob.bin` 一个条目不同（未压缩 -3,192 B），即第三轮「官方链接按赛季取」修复带来的 Dart 代码差异。
- 压缩后条目字节合计：当前 219,161,871 B，上一版 219,160,360 B（差 1,511 B，与上条一致）。
- 未压缩合计：当前 314,390,970 B，上一版 314,387,778 B。

与第一轮产物 `C1C09F1A…`（219,322,984 B）相比，**34,930,000 B 级体积差的真实来源**是打包器在相邻条目之间留下的一段 **空档区**（首尾为零填充，区内残留 539 个不被中央目录引用的旧本地文件头，`<elen>` 均为 65,445 B）。该空档区不属于任何条目，是打包器写入时的残留填充；删掉它，体积最大的两版即与 `C1C09F1A…` 等价。四版实测空档区长度：`B95FE9A5…` 与 `430A3B5B…` 各 35,257,944 B，修复前的 `E04DB1E7…` 为 35,072,942 B（分散在 6 处），而 `C1C09F1A…` 为 **0**（该版由 `flutter build apk` 打包，路径不同，故没有这段填充）。

- 校验：三个 APK 的中央目录解析与 CRC 校验均全部通过（`zipfile.testzip()` 返回 None）。
- 原生库 16 KB 页兼容（真机 Android 15+ 要求）：三个包内全部 **stored（未压缩）`*.so` 条目的数据偏移均为 16 KB 对齐，错位数为 0**；`arm64-v8a` / `armeabi-v7a` / `x86_64` 三 ABI 齐全。

> 结论：交付时只需交付一个 APK 即可，不必按体积大小推断内容是否缺失。

## 3. 三轮修复与上述条目的关系

### 3.1 第一轮（2026-12-08 22:40 – 2026-12-09 00:26）：6 条实机缺陷

根因收敛在 `lib/data/f1official/official_circuit_map.dart`：映射表以**内部赛道 id** 为键（`silverstone`/`jeddah`…），而调用方传入的是**官方 slug**（`great-britain`/`saudi-arabia`…），查找落空导致 `circuitId` 为空，进而使背景图、赛道轮廓、官方参数、最快圈、经纬度同时消失——这一处根因解释了首页赛程卡无照片、2027 无轮廓/背景图、2027 详情页缺经纬度与最快圈三项。

改动范围：新增 `lib/data/circuit_coordinates.dart`、`lib/widgets/countdown_clock.dart`、`lib/widgets/race_countdown_card.dart`；修改 `lib/data/circuit_catalog.dart`、`circuit_records.dart`、`circuit_images.dart`、`race_header_images.dart`、`lib/data/f1official/f1_official_race_repository.dart`、`lib/pages/schedule_page.dart`、`lib/pages/home_page.dart` 等 9 个 lib 文件；新增资产 `assets/circuits/{jeddah,portimao,istanbul}.json` 与更新 `assets/circuits/sources.json`（27 条登记）；新增 `test/next_season_test.dart`，修改 `test/official_circuit_map_test.dart`、`test/f1_features_test.dart`、`test/schedule_season_pages_test.dart`、`test/app_test.dart`。

### 3.2 第二轮（2026-12-09 00:30 – 00:53）：赛程小卡片字号 + 交叉验证提示改造

- 小卡片字号：`lib/widgets/race_summary_card.dart` 赛事名 `titleSmall` → `titleMedium`，时间行固定 13 px；卡片高度仍为 100（既有测试「赛程卡压缩高度」断言 ≤100 未破）。
- 交叉验证提示：`lib/data/schedule_controller.dart` 增加 `shouldShowCrossCheckNotice` / `markCrossCheckNoticeShown()`；`lib/pages/schedule_page.dart` 将原占上半页的 `_buildVerificationBanners` 改为紧凑的 `_CrossCheckSummary`（赛季标题下一行，可点开）+ 首次进入的 `AlertDialog`（标题「赛程交叉验证说明」，「确认」按钮关闭）；`lib/pages/main_shell.dart` 传入 `isActive: _index == 1`（`MainShell` 用 `IndexedStack` 预构建四页，不判可见性会导致弹窗在启动时压到首页上）。
- 测试：新增 `test/cross_check_notice_test.dart`（首次弹窗、再次进入不弹、页面不可见时不弹、字号 ≥16）。

### 3.3 第三轮（2026-12-09 01:15 – 01:45）：官方链接与照片评分按赛季取

- 根因：`lib/data/formula1/formula1_weekend_repository.dart` 取官方页 URL 时调用 `circuitFactsFor(circuitId)` 不带赛季，`circuit_catalog.dart` 的基础记录官方页全是 2026 年页面，而 2027 赛季的分站需要 2027 年页面；照片评分里 `if (url.contains('/2026/')) score += 4;` 也把年份写死，2027 请求的照片被系统性降权。`lib/pages/archive_page.dart` 同样不带赛季，历史赛季页取到的是当前赛季页面。
- 改动：`WeekendScheduleRepository.fetchForCircuit` 增加可选命名参数 `String season = ''` 并透传给 `circuitFactsFor(..., season: season)`；新增静态 `Formula1WeekendRepository.officialUrlFor(circuitId, season)` 供取数与测试共用；`parseOfficialWeekend` 增加 `season` 形参，`_photoScore(url, season)` 改为按请求赛季加分（未给赛季时回退到从页面地址读赛季）；`lib/widgets/weekend_live_section.dart`、`lib/widgets/weekend_track_snapshot.dart` 传入 `widget.race.season`；`lib/pages/archive_page.dart` 的 `circuitFactsFor` 与 `officialDetailedCircuitImage` 均传入 `season: '${race.year}'`。
- 未改动：`lib/data/circuit_catalog.dart`（`circuitFactsFor(circuitId, {String season})` 与 `_officialUrlsBySeason['2027']` 已就位）。
- 测试：新增 `test/season_aware_official_url_test.dart`（8 项：2027 分站取 2027 页、2026 分站仍取 2026 页、未登记赛季回退基础页、未知赛道无官方页、历年详情页按年份取、请求 2027 时 2027 照片排在前面、请求 2026 时 2026 照片排在前面）；既有替身 `test/weekend_schedule_test.dart`、`test/weekend_track_snapshot_test.dart` 同步新签名。

### 3.4 与上表条目的对应

- 第 1–3 项：三轮修复后各重建一次 Debug APK，当前基线是第三轮产物（01:45:26），重建命令见第 4 节。
- 第 4、8–11 项：工作区累计新增 3 个 lib 文件、3 个测试文件、4 个赛道轮廓资产（含 bahrain.json），修改 lib/android/assets 下多个文件。
- 第 5 项：测试数由 322 升至 340。
- 第 7 项：三轮修复均未写入 `DECISIONS.md`，D-045 之后没有新增决策条目；是否把三轮修复登记为 D-046 由用户另行决定，本文件不代为登记。

## 4. 重建 Debug APK 的唯一有效命令

```
cd D:\ApexRadio\android
gradlew.bat assembleDebug '-Pkotlin.incremental=false' --no-daemon
```

`flutter build apk --debug` 在本机必然失败，失败点为 Kotlin 2.4.20 增量编译缓存 `Could not close incremental caches`（`build\android_file_picker\kotlin\…`），与 D-024 的记录一致。2026-12-09 实测：仅清理 `build\<模块>\kotlin`、`flutter clean`、结束全部 java 进程均**无效**；带上上述参数一次成功（第一轮 BUILD SUCCESSFUL 1 m 30 s，第二轮 49 s，第三轮 39 s）。

## 5. 产物留存

| 文件 | 大小 | SHA-256 | 说明 |
|---|---|---|---|
| `build\app\outputs\flutter-apk\app-debug.apk` | 254,583,135 B | `B95FE9A5…` | **当前基线**，与本文件第 1 项一致 |
| `D:\ApexRadio-Deliveries\ApexRadio-0.1.0-debug_B95FE9A5.apk` | 254,583,135 B | `B95FE9A5…` | 与当前基线逐字节一致，供手机安装 |
| `D:\ApexRadio-Deliveries\ApexRadio-0.1.0-debug_430A3B5B.apk` | 254,581,624 B | `430A3B5B…` | 第二轮修复产物，仅供追溯 |
| `D:\ApexRadio-Deliveries\ApexRadio-0.1.0-debug_C1C09F1A.apk` | 219,322,984 B | `C1C09F1A…` | 第一轮修复产物，仅供追溯 |
| `D:\ApexRadio-Deliveries\ApexRadio-0.1.0-debug_E04DB1E7.apk` | 254,372,305 B | `E04DB1E7…` | 三轮修复前的产物，仅供追溯 |

## 6. 实机验收记录

环境：Android 模拟器 `emulator-5554`（Android 16 / x86_64 / 1080×2424），非真机；安装 `adb install -r -d` 成功。

### 6.1 第二轮（截图 `D:\ApexRadio\build\shots2\`：01_home、02_dialog、03_after_confirm、04_reenter、05_confirmed、06_after_confirm，含缩略版）

- 首页：倒计时「距 巴林大奖赛 还有 93 天 07 小时」+ 背景照片 + 赛道轮廓 ✓
- 赛程页：默认落在「下赛季 2027」✓
- 首次进入弹出「赛程交叉验证说明 / 本季赛程尚未交叉验证 / 确认」✓；点「确认」后弹窗关闭、页面保留紧凑警示框 ✓；切走再进入不再弹 ✓
- 2027 详情页：5.412 km / 57 圈 / 308.238 km / 最快圈 Pedro de la Rosa · 1:31.447 · 2005 年 / 经纬度 26.03250°, 50.51060° / 「圈数与正赛距离取自 2025 赛季官方页公布值，2027 赛季官方页尚未公布。」✓

> 「首次进入」的粒度是**本次 App 运行内一次**（标记在 `ScheduleController` 的内存态），不是跨启动永久只提示一次。若需要跨启动语义，需要引入持久化存储，当前工程无该依赖。

### 6.2 第三轮

- 新包安装后冷启动成功：`adb shell am start` 后 `topResumedActivity=dev.apexradio.apex_radio/.MainActivity`，logcat 无 Flutter 异常（仅有 Impeller 渲染后端与 Dart VM service 两行 INFO）。
- 首页截图复核：倒计时「距 巴林大奖赛 还有 93 天 06 小时」+ 背景照片 + 巴林赛道轮廓 + 未开始状态标 ✓（`D:\ApexRadio\build\shots3_home.png`）。
- 赛季感知取数由 `test/season_aware_official_url_test.dart` 断言覆盖（见第 3.3 节），实测解析结果：`bahrain@2027 → /racing/2027/bahrain`、`jeddah@2027 → /racing/2027/saudi-arabia`、`silverstone@2027 → /racing/2027/great-britain`、`silverstone@2026 → /racing/2026/great-britain`、`albert_park@2019 → /racing/2026/australia`（未登记赛季回退基础页）、未知赛道返回 null。

> ⚠️ 交付提示：本次交付的 APK（`B95FE9A5…`，构建于 2026-12-09 01:45:26）**早于**工作区在 02:07 之后出现的另一次改动（`lib/pages/home_page.dart`、`lib/widgets/race_countdown_card.dart`、`lib/widgets/race_summary_card.dart`、`test/weekend_schedule_test.dart`）。当前源码状态下 `dart analyze lib test` 为 No issues found!、`flutter test` 为 356 项全通过；这四个文件的改动尚未进入任何 APK，若要交付「含该改动」的包，需按第 4 节命令重建。

## 7. 边界

- 本文件不含任何密钥、口令或个人凭据。
- 三轮修复均未执行任何 Git 写操作；`main` 分支与 HEAD 未变，全部改动停留在工作区（115 行变更）。
- 三轮修复**确实改动**了 `lib/`、`android/`、`assets/` 下的源码与配置（详见第 3 节）；**未改动**的只有 `README_HANDOFF.md` 与 `GEMINI_HANDOFF_2026-12-08.md` 的正文与时间戳、未改动数据库结构、未触碰 `android/key.properties`。
- 本文件本身是对已验收交接文档的补充件，不修改那两份文档。

---

## 8. 第四轮补充勘误（2026-12-09 12:00–12:40，联网翻译 / 断网提示 / 页面精简 / 代码重构）

本节同样只补充事实，不修改 `README_HANDOFF.md` 与 `GEMINI_HANDOFF_2026-12-08.md` 的正文。

### 8.1 过时值与实测真值（覆盖第 1 节第 4、5、6、8、10、11 项）

| # | 项目 | 文档/前文中的值 | 实测真值（2026-12-09 12:30） | 复测命令 |
|---|---|---|---|---|
| 12 | 自动化测试通过数 | 322 项（第 1 节第 5 项）；340 项（第 1 节第 5 项） | **356 项**（`flutter test` → `00:16 +356: All tests passed!`） | `flutter test` |
| 13 | 静态检查 | 沿用「No issues found!」 | 仍成立（`dart analyze lib test`） | `dart analyze lib test` |
| 14 | lib/ 的 dart 文件数 | 115（第 1 节第 8 项） | **126**（本轮新增 `lib/theme/apex_spacing.dart`、`lib/core/time_format.dart`、`lib/data/api_client.dart`；`lib/poc/` 归拢 4 个文件；`lib/widgets/common.dart` 改名为 `ui_primitives.dart`） | `Get-ChildItem lib -Filter *.dart -Recurse -File` |
| 15 | lib/pages 的 dart 文件数 | 20（第 1 节第 6 项） | **18**（两个 F1DB POC 页面迁至 `lib/poc/`） | `Get-ChildItem lib\pages -Filter *.dart` |
| 16 | lib/widgets 的 dart 文件数 | 24（第 1 节第 10 项） | **24**（`common.dart` 改名为 `ui_primitives.dart`，文件总数不变） | `Get-ChildItem lib\widgets -Filter *.dart` |
| 17 | test/ 的 dart 文件数 | 58（第 1 节第 11 项） | **63** | `Get-ChildItem test -Filter *.dart -Recurse -File` |
| 18 | 用户可见 Page 类数量 | 19 个（第 1 节第 6 项） | **20 个**。口径变化：`lib/` 内共 **22** 个 Page 类 = `lib/pages/` 18 + `lib/widgets/` 2（`MediaViewerPage`、`NewsArticlePage`）+ `lib/poc/` 2（F1DB 调试页），扣除 2 个调试页 = 20 | `Select-String -Path lib\**\*.dart -Pattern '^class [A-Za-z][A-Za-z0-9_]*Page\b'` |
| 19 | Release APK | 文档记录的是 Debug APK（`B95FE9A5…`） | Release APK 已重建：106,604,696 B，SHA-256 `EBB7B2DEFD0E0B93AA3865E9134E45390BA641C236E6B39BAFFD2E7176CE79D1` | `Get-FileHash build\app\outputs\flutter-apk\app-release.apk -Algorithm SHA256` |

### 8.2 第四轮的文件路径变更（接手时请按新路径找）

| 旧路径 | 新路径 | 说明 |
|---|---|---|
| `lib/widgets/common.dart` | `lib/widgets/ui_primitives.dart` | 重命名。`DemoBadge` / `SectionHeader` / `ContentSurface` / `StatusPill` 四个类名与行为均未变 |
| `lib/f1db_poc_main.dart` | `lib/poc/f1db_poc_main.dart` | F1DB 独立调试入口归拢 |
| `lib/f1db_download_poc_main.dart` | `lib/poc/f1db_download_poc_main.dart` | F1DB 下载独立调试入口归拢 |
| `lib/pages/f1db_poc_page.dart` | `lib/poc/f1db_poc_page.dart` | F1DB 调试页迁出 `pages/` |
| `lib/pages/f1db_download_poc_page.dart` | `lib/poc/f1db_download_poc_page.dart` | F1DB 下载调试页迁出 `pages/` |

> 对应 `GEMINI_HANDOFF_2026-12-08.md:81`、`:82`、`:85`、`:92`、`:250`、`:395`、`:468` 提到的上述路径，均以本表新路径为准。
> `tool/package_project.py` 的 `REQUIRED_ENTRIES` 已同步为新路径（已回验 44/44 存在）。

### 8.3 第四轮新增的三个共享层文件

| 文件 | 职责 |
|---|---|
| `lib/data/api_client.dart` | `createApiClient()` 工厂：统一 `HttpClient` 的 userAgent 与 10s 连接超时，11 个数据仓库共用（`f1db` 下载器因 30s 超时语义不同保持原样） |
| `lib/core/time_format.dart` | `formatClockTime` / `formatIsoDate` / `formatTwoDigits`，收敛 9 处重复的时间格式化写法 |
| `lib/theme/apex_spacing.dart` | `ApexSpacing` 间距刻度（0–32）+ `ApexInsets` 页面留白预设，收敛 32 个文件里的间距字面量 |

### 8.4 第四轮的界面行为变更（接手时按新行为理解）

1. **赛程页交叉验证提示已从弹窗改为小标签**：首次进入的「赛程交叉验证说明」弹窗与可点击汇总条均已删除，
   状态改为标题下方的小标签（未交叉验证 / 已交叉验证 / N 站有差异 / N 站未通过），长解释保留在 Tooltip。
   `ScheduleController.shouldShowCrossCheckNotice` 与 `markCrossCheckNoticeShown` 一并删除。
2. **新闻页同样精简**：汇总条、首次弹窗、折叠区已删除，卡片只保留小标签。
3. **断网提示覆盖全部页面**：红色断网通栏在 `app.dart` 的 `MaterialApp.builder` 一处注入，赛程页、排名页等不再各自处理。
4. **新闻翻译改为联网优先**：优先走公共免密翻译接口，可在设置页填入自有 Key，失败自动回落设备端离线机翻。

> 第 6.2 节末尾那条「交付提示」已过期：当时的 `B95FE9A5…` Debug APK 早已不是最新产物。
> 当前最新产物是第 8.1 节第 19 项的 Release APK，已包含上述全部四轮改动，并已在模拟器（AVD `Pixel_10`，Android 16 / API 36）实机复核。

### 8.5 文档口径订正（2026-12-09，经用户授权）

| 文件 | 订正内容 | 状态 |
|---|---|---|
| `docs/项目解析.md` | 测试数 343 → **356**；`lib/` 115 → **126** 个 Dart 文件；`test/` 54 → **63** 个测试文件（另 4 处 343 → 356） | 已改 |
| `docs/INSTALLATION.md` | `flutter test` **343／343** → **356／356**（`00:14 +356: All tests passed!`），专项口径同步为「含在 356 之内」 | 已改 |
| `docs/AI_COLLABORATION_PROMPTS.md` | 「当前证据为 343 项自动化测试全部通过」→ **356** 项 | 已改 |
| `docs/API_CONTRACT.md` | 第 8 节仍记 343／343 —— **冻结契约，本轮不改**（由 Kimi Work 维护） | 未改 |

> 订正依据：`flutter test` → `00:14 +356: All tests passed!`（2026-12-09 实跑）、`dart analyze lib test` → `No issues found!`（同日实跑）、
> `Get-ChildItem lib -Filter *.dart -Recurse -File` → 126、`Get-ChildItem test -Filter *.dart -Recurse -File` → 63。
> `assets/circuits/` 29 份赛道资源与 Android 原生 6 个 Kotlin 文件经复核仍准确，未改动。
### 8.6 真机复核后的三处界面修正（2026-12-09）

| # | 真机现象 | 根因 | 处理 |
|---|---|---|---|
| 1 | 新闻详情页只有英文原文，没有中文 | `NewsArticlePage` 默认用 `F1NewsTranslator()`（纯设备端 ML Kit）且从不调用 `prepare()`，真机未下载语言模型时逐段翻译全部失败；列表页用的却是 `OnlineFirstNewsTranslator`（联网优先→设备端回落） | 详情页改为复用列表同一套引擎（`NewsLocalizationController.translator` 经 `openNewsArticle` 传入），提示文案按实际通道显示「联网翻译」或「设备端离线机翻」；页面仍然只释放自己创建的翻译器 |
| 2 | 所有页面下拉刷新没有反馈也不刷新 | `AppRefreshIndicator` 是手写手势，要求累计 240 逻辑像素才触发，提示胶囊要超过 24 像素才出现 | 改用平台手势（`RefreshIndicator.noSpinner`，触发线为视口 25%）＋自绘 36px 圆圈指示器。`material_ui` 1.12.0 的 `RefreshProgressIndicator` 会把指示器画进非正方形盒子并断言失败，所以指示器由本工程自己绘制 |
| 3 | 页头空白过大，滚动时不收起 | `lib/app.dart` 为断网红色通栏在每页顶部固定预留「状态栏高度 + 28」像素，而通栏只在断网时可见；AppBar 工具栏又是默认 56dp | 通栏占位改为「只在断网出现时预留」，AppBar 工具栏 56→48dp。页头仍是固定页头、不随滚动收起（本轮用户明确先不做框架级改动） |

> 第 1 项修掉了一处**代码与讲稿口径不符**：讲稿里「新闻翻译联网优先、失败回落设备端离线机翻」此前只在列表页成立，详情页接入后才真正成立。
> `docs/API_CONTRACT.md` 第 132 行仍记「下拉触发阈值统一为 240 个 Flutter 逻辑像素」——冻结契约，本轮不改，与新实现已不一致，接手方以本节为准。
> 自动化测试仍为 **356 项**（`flutter test` → `00:15 +356: All tests passed!`），`dart analyze lib test` 为 No issues found!。

### 8.7 翻译失败提示的误导性修正（2026-12-09）

| # | 真机现象 | 根因 | 处理 |
|---|---|---|---|
| 1 | 新闻页提示「翻译模型未下载完成，请联网后重试。」，但手机网络明明是连接的 | `OnlineFirstNewsTranslator` 的 `prepare()` / `translate()` **只记录 `networkUnavailable`**，服务类失败（`serviceError` / `engineError`：翻译域名不可达、返回码非 200、额度用尽）被整个丢弃；随后设备端 ML Kit 抛出的 `modelUnavailable` 覆盖了真相 | 在线失败原因**全部留痕**（新增 `serviceFailure` getter）；两条路都失败时抛**合并原因**，一次告知「联网翻译不可用（原因）；设备端离线翻译同样不可用（原因）」 |
| 2 | 失败提示把读者引向「去查网络」 | `MlKitNewsTranslator` 的 `modelUnavailable` 文案写死为「翻译模型未下载完成，请联网后重试。」，但很多手机根本没有 Google 翻译服务，模型永远拿不到 | 文案抽成 `NewsTranslationMessages.modelUnavailable`＝「设备缺少翻译服务，或离线模型尚未下载完成。」；`engineError` 一并收进常量类 |
| 3 | 翻译失败后没有出口 | 翻译设置入口只在围场新闻页 AppBar 右上角调节图标，失败发生时读者看不到 | 卡片失败区与详情页错误区各加「翻译设置」按钮；服务类失败新增独立弹窗 `news-translation-service-dialog`（区别于网络超时弹窗），带「翻译设置」出口 |

> 联网侧文案同步收敛：服务侧失败原因改为「服务返回 403。」「服务暂时不可用，请稍后重试。」「连接翻译服务超时。」等，不再自称「网络连接超时」——
> 真机上「网络是通的、只有翻译域名不通」正是原提示误导读者的根因。弹窗标题由「网络连接超时」改为「联网翻译不可用」。
> 真机复测：用户开启 VPN 后翻译恢复，证实该手机到 `api.mymemory.translated.net` 的链路本身不通，与代码逻辑无关；
> 本节修的是「原因被吞掉之后给出的错误药方」，不是翻译能力本身。
> 自动化测试仍为 **356 项**（本轮只扩展既有用例，未新增用例），`dart analyze lib test` 为 No issues found!。

### 8.8 自带翻译通道的实测结论与密钥缓存修正（2026-12-09）

| # | 事项 | 结论 |
|---|---|---|
| 1 | 「自带服务地址」通道此前是否真的生效 | **已实锤生效**。在模拟器上清空应用数据（`pm clear`）→ 装新 APK → 「翻译设置 → 自带服务地址」填入 `https://api.mymemory.translated.net` 与演示密钥并保存 → 重启 App → 新闻页弹出「联网翻译不可用 / 联网翻译服务未正常应答：**服务返回 404。**」，卡片显示「联网翻译不可用（服务返回 404）；设备端离线翻译同样不可用（设备缺少翻译服务，或离线模型尚未下载完成）」。该地址在公共通道下只会返回 200，**能出现 404 即证明请求走的是自定义地址**。切回「公共免密接口」后同一入口返回的是 **429**（公共接口匿名额度用尽），两个通道的返回码不同，进一步印证通道切换真实生效。**该结论已在最终发布包（SHA-256 `48A2A6B1…`）上复测**：同一台设备、同一网络下，自带通道返回 404、公共通道返回 429（08:36 公共通道额度尚可用时曾成功译出中文，08:38 与 08:52 额度用尽后返回 429，故 429 属额度相关的间歇状态，不是固定行为） |
| 2 | 此前「自定义通道未生效」的判断 | **属误判，已作废**。原对比基准取的是用户真机截图（用户手机开着 VPN）的译文，不是模拟器产物；且 `NewsLocalizationController` 按文章身份缓存译文，改设置不会重译已译条目。本轮改用「干净数据 + 新装 APK + 指向必然 404 的地址 + 重启后重新翻译」重新取证 |
| 3 | 更换密钥不生效（新发现的真实缺陷） | `OnlineFirstNewsTranslator._resolveClient()` 的客户端缓存键只比较「有没有密钥」（`hasCredentials` 布尔量），把密钥换掉后缓存键不变，**旧密钥会继续被使用**，必须重启 App 才生效。已改为逐字段比较（通道 / 地址 / 密钥 / 模型），换密钥后下一条新闻即用新密钥 |

> 第 3 项由本轮实机取证时顺带发现并已修复，覆盖写在既有用例 `test/online_translation_test.dart`（「联网通道可用时直接使用联网译文」）内，**未新增用例**。
> 修复后自动化测试仍为 **356 项**（`flutter test` → `00:13 +356: All tests passed!`），`dart analyze lib test` 为 No issues found!。
> 本轮 Release APK（最终交付版）：`build/app/outputs/flutter-apk/app-release.apk`，106,653,784 字节，SHA-256 `FBAF4EE300E86A9F85BFEF715D099CB1383803BFC7766E3198AF99C435AF6AE4`。

### 8.9 终检时发现并修正的三处遗留（2026-12-09）

| # | 现象 | 根因 | 处理 |
|---|---|---|---|
| 1 | 翻译服务不可达时，**所有页面**都出现红色「网络连接失败」通栏，而设备其实能上网 | `OnlineFirstNewsTranslator` 在捕获到 `networkUnavailable` 时调用 `networkStatus.reportOffline()`，把**一台还能上网的设备**整体标成离线。翻译域名不可达与整机断网是两件事 | 不再由翻译失败直接断言整机离线，改为调用 `NetworkStatusService.check()` 由网络探测自行判定；翻译超时只影响翻译通道本身。实测：自带通道指向不可达地址 `https://192.0.2.1` 时，弹窗显示「连接翻译服务超时」且页面顶部**不再出现**红色断网通栏 |
| 2 | 设备端引擎抛出普通异常时，读者只看到笼统失败，联网侧原因被吞掉 | `F1NewsTranslator` 抛出的是普通 `StateError`，而 `OnlineFirstNewsTranslator` 的合并原因逻辑只捕获 `NewsTranslationException`，普通异常直接穿过 | 合并原因逻辑增加 `on Object` 分支，把这类异常归为「翻译引擎未能完成翻译」并与联网原因一并告知 |
| 3 | 网络超时弹窗只有「检查网络」，对「网络通、翻译服务不通」的手机是错误引导 | 超时弹窗沿用旧结构，未提供翻译设置出口 | 超时弹窗同样提供「翻译设置」，与卡片失败区、详情页错误区、服务失败弹窗一致 |

> 自动化测试仍为 **356 项**（三处覆盖均扩展既有用例，未新增用例），`dart analyze lib test` 为 No issues found!。
> 交付包已按最终 APK 重出：`build/delivery/ApexRadio-0.1.0-release-2026-12-09/`（源码快照 269 个条目，补齐了此前缺失的 `assets/branding/` 与 18 个 PNG 资源），
> 外层包 `build/delivery/ApexRadio-0.1.0-release-2026-12-09.zip`，53,526,300 字节，SHA-256 `F813F01EA6B084D1DE57596BECD0A5DF965FF3CC2A769B853CFD8EC1AECCBF25`。

### 8.10 复测中发现并修复的三处新问题（2026-12-09 收尾）

| # | 现象 | 根因 | 处理 |
|---|---|---|---|
| 1 | 读者填了服务地址与密钥，App 却说「自带服务地址未填写完整」 | 设置页的「保存」按钮读的是文本框内容，而**通道选项**（公共 / 自带）保存时读的是持久化里的旧值：先点通道再保存，文本框里新填的内容就被丢掉，页面却照样提示「设置已保存，下一条新闻开始使用新的通道」 | 通道选项与保存按钮统一走同一个取值口（`_withFields`），文本框内容一并写入；覆盖扩展既有用例「联网翻译失败时弹出提示并提供检查网络与翻译设置」 |
| 2 | 公共接口失败时，**服务端的英文错误串被当成中文译文显示** | 公共免密接口失败时 `responseStatus` 返回的是**字符串** `'403'`，而代码只判断 `status is int`，于是错误串绕过检查，被当作译文返回（实测响应体 `responseData.translatedText` = `QUERY LENGTH LIMIT EXCEEDED. MAX ALLOWED QUERY : 500 CHARS`） | `PublicMemoryNewsTranslator.statusOf` 兼容字符串与数字；`translatedOf` 在服务把错误串原样塞进译文时拒绝返回，改为中文说明（「这段文字太长，公共翻译服务单次最多 500 字符。」）。实测官方正文段落最长 **516 字符**，确会触发该上限 |
| 3 | 只填服务地址、不填密钥时，App 静默改用公共通道 | `hasCustomService` 要求地址与密钥都非空，但 `_defaultClient` 在条件不满足时直接回落到 `PublicMemoryNewsTranslator`，**没有任何提示**；读者看到的是另一个服务的报错（如 429），还被指引回「翻译设置」去指定自己的服务——而那正是他们已经填过的地方 | 新增 `IncompleteCustomServiceTranslator`：通道选了自带但没填完时直接报「自带服务地址未填写完整，缺少服务地址或密钥，请在「翻译设置」中补全。」；设置页同步标红提示缺哪一项，保存后也不再谎报「下一条新闻开始使用新的通道」 |

> 三处覆盖均扩展既有用例（`test/online_translation_test.dart` 的「联网通道失败时改用设备端翻译并记下原因」与「联网翻译失败时弹出提示并提供检查网络与翻译设置」），**未新增用例**，自动化测试仍为 **356 项**，`dart analyze lib test` 为 No issues found!。
> 最终 Release APK：`build/app/outputs/flutter-apk/app-release.apk`，106,653,784 字节，SHA-256 `FBAF4EE300E86A9F85BFEF715D099CB1383803BFC7766E3198AF99C435AF6AE4`；
> 交付包 `build/delivery/ApexRadio-0.1.0-release-2026-12-09/`（源码快照 269 个条目，SHA256SUMS.txt 9/9 自校验通过，源码快照与交付 zip 的 `zipfile.testzip()` 均为 None，密钥扫描 0 命中）；
> 外层包 `build/delivery/ApexRadio-0.1.0-release-2026-12-09.zip`，53,526,300 字节，SHA-256 `F813F01EA6B084D1DE57596BECD0A5DF965FF3CC2A769B853CFD8EC1AECCBF25`。
> 最终包上的实机复测（模拟器 AVD `Pixel_10`）：自带通道（填全地址与密钥）→ 弹窗「联网翻译服务未正常应答：服务返回 404。」；自带通道（只填地址）→ 弹窗「自带服务地址未填写完整，缺少服务地址或密钥，请在「翻译设置」中补全。」；自带通道指向不可达地址 → 弹窗「连接翻译服务超时。」且**页面顶部无红色断网通栏**；交付包 5 张截图均由该最终包实拍。

### 8.11 订阅赛程流程的六类缺陷修正（2026-12-09 第二轮，18:00–18:40）

读者实测提出的六类缺陷与根因、处理：

| # | 现象 | 根因 | 处理 |
|---|---|---|---|
| 1 | 点「订阅 2027 赛季」后落到的页面仍要订阅 2026 | 赛程页铃铛一律以**当前赛季**打开流程，页面停在「下赛季」标签时也如此；且切换失败时流程**照样**把步骤推进到旧赛季的范围页 | 铃铛按**屏幕上的赛季**打开流程；切换失败时流程停在原页并说明「下一赛季赛程暂不可用」，不再推进到旧赛季范围页；读取过程有「正在读取 X 赛季赛程…」提示 |
| 2 | 点「订阅 2026 全部赛季」没反应 | 本季赛程已全部完结时 `_pickSeasonScope` 直接弹一句错误并 return | 该分支改为给出「改订下一赛季」的可执行选项；下一赛季未公布时说明何时能看到可订阅范围 |
| 3 | 选「订阅部分赛程」后弹出「2026 已完成无法订阅」 | 分站选择器把**已结束的分站也列出来**，选中后由服务抛 `SubscriptionScopeFinishedException` | 选择器只列仍有赛事环节可订阅的分站，已结束的不显示并给出「已结束 N 站未显示」，已开始的环节标记「已开始」；赛程页分站卡片的「订阅本站」入口改用时钟判断 |
| 4 | 两张范围卡片点击没有反馈、一直高亮「订阅全赛季」 | 「选择某一站」卡片的"已订阅"判定错用了 `races.first`，首站已订阅时整张卡片被锁死（`onTap: null`），点了毫无反应 | 顶部新增常驻「当前选择：…（赛季 · 赛事环节数）」；两张卡片互斥、高亮跟随选择；已订阅的范围点下去说明去哪改 |
| 5 | 「选择目标日历」页看不懂每个选项 | 该页只渲染 `displayName` + `accountName` | 每个选项补上「所属账号 / 将写入 N 个赛事环节 / 提醒方式」，并说明更换日历与取消订阅要去「日历与提醒」页；另修一处：系统日历权限在系统设置里被授予后会**重新读取日历列表**（此前列表一直是空的，页面误报「暂无可写日历」） |
| 6 | 订阅成功后铃铛仍可点、会再进订阅页 | 铃铛图标从不读取订阅状态 | 铃铛读取当前赛季的活动订阅，已订阅时图标用主题色高亮且 `onPressed` 为 null，tooltip 指向「日历与提醒」页的订阅管理 |

> 覆盖全部扩展既有用例（`test/subscribe_scope_picker_test.dart`、`test/subscribe_season_switch_test.dart`、`test/subscribe_permission_status_test.dart`、`test/schedule_season_pages_test.dart`），**未新增用例**，自动化测试仍为 **356 项**，`dart analyze lib test` 为 No issues found!。
> 模拟器 AVD `Pixel_10` 实测：铃铛在「下赛季」标签下直接以 2027 打开流程；范围页显示「当前选择：第 1 轮 · Bahrain Grand Prix / 2027 赛季 · 5 个赛事环节」；确认页「赛季 2027」；订阅结果「本地提醒：安排 5 个」；返回赛程页铃铛变为主题色实心铃且不可点击；已完结的 2026 赛季分站卡片不再出现「订阅本站」。
> 最终 Release APK：`build/app/outputs/flutter-apk/app-release.apk`，**106,670,308 字节**，SHA-256 `F61FA1EA94652E60DD3A321E37AC99ED224505808FDD40E13BB44B89A5DF4023`（签名证书不变，SHA-256 `ca465bd0cbacf9117521c5470f8cfdedc6104ec44ff1c58eed0f4d78fcf07e03`）。
> 交付包 `build/delivery/ApexRadio-0.1.0-release-2026-12-09/`：源码快照 269 个条目，`SHA256SUMS.txt` **11/11 自校验通过**（截图增至 7 张），源码快照与交付 zip 的 `zipfile.testzip()` 均为 None，密钥扫描 0 命中。
> 外层包 `build/delivery/ApexRadio-0.1.0-release-2026-12-09.zip`，**55,412,973 字节**，SHA-256 `F10BC6873D2CF30D3446BB769FDB056F86A4CD1E83071B0DDAABF65595FA6E7C`。

### 8.12 已开赛赛事的倒计时不再显示归零数字行（2026-12-09 第三轮）

| 现象 | 根因 | 处理 |
|---|---|---|
| 首页大奖赛周末卡片与周末面板在比赛开赛后仍显示 `00天/00小时/00分钟/00秒`，与同一屏的「比赛已开始」文案自相矛盾 | `RaceCountdownCard` 的 Semantics 标签在剩余时间为负时已改成「比赛已开始」，但其下的数字行仍按 `CountdownParts.from(...)` 渲染（负值被归零）；`weekend_live_section.dart` 的面板同理（`remainingAt` 把负值夹成 0） | 剩余时间为负（或未知）时不再渲染数字行，只保留状态文案；剩余时间为正时倒计时渲染与既有断言不变 |

> 覆盖扩展既有用例（`test/weekend_schedule_test.dart` 的「阶段进行中时首页卡片改为进行中并实时显示倒计时」，在同一用例内追加「已开赛的分站卡片」与「已结束的周末面板」两段场景），**未新增用例**，自动化测试仍为 **356 项**，`dart analyze lib test` 为 No issues found!。
> 模拟器 AVD `Pixel_10` 实测：首页当前展示 2027 揭幕战，倒计时正常显示「2221:01:07」（92 天 13 小时 01 分钟 07 秒），未回归。
> 最终 Release APK：`build/app/outputs/flutter-apk/app-release.apk`，**106,686,692 字节**，SHA-256 `9EB271A2DFA5A9D9CF4C9A16B46F5ACC6B8DF7B7B8D07DBC7BEE6F43B2C98CA3`（签名证书 SHA-256 `ca465bd0cbacf9117521c5470f8cfdedc6104ec44ff1c58eed0f4d78fcf07e03` 不变）。