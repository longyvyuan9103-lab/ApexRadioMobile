# Apex Radio 项目状态

更新时间：2026-12-07

## 当前阶段与目标

阶段：F1 四栏可运行初版、品牌图标／启动页、两项 F1DB 技术 POC，以及**正式历年赛季最小模块**均已完成实现、内部自审、自动化回归、Debug 构建和 API 25 模拟器验证。

当前正式 App 底部四栏仍为“首页、赛程、排名、TR 工作台”。赛程页右上角新增“历年赛季”入口，支持用户主动准备 F1DB、赛季选择、冠军、分站列表、分站摘要和正赛成绩；没有增加第五个栏目，也没有提前执行 Gemini 视觉 redesign。

本轮完成日历与提醒模块的服务层修复：`CalendarService.syncSchedule` 现在会在赛程改期后按新赛程重算本地提醒的触发时间，并修正了「只开启提醒的订阅会被写入系统日历事件」等两处同步缺陷。最终静态分析无问题，**217／217** 自动化测试通过，其中日历与提醒专项 **75** 项（217 含 75，不重复相加）。Release 签名已与 Debug 彻底分离，提醒归属修复已落地；生产调用流程接入、物理真机、现代 Android 多版本和重要阶段独立复核仍未完成。

## 当前功能与架构

- 正式工程根目录：`<项目根目录>`；协作规则版本 V1.1.4。
- Flutter 单工程，Android Studio 打开根目录；`android/` 是同一工程的 Android／Gradle 模块。
- `BrandSplashPage` 默认展示 1500 ms，再以 300 ms 淡入 `MainShell`。
- `MainShell` 使用 `IndexedStack` 保留四个主页面状态，统一持有赛程、新闻、媒体和共享成绩仓库。
- Domain 位于 `lib/domain/`；Repository／Mapper／Controller 位于 `lib/data/`；页面位于 `lib/pages/`；通用组件位于 `lib/widgets/`。
- 外部 JSON／HTML／SQLite 行经 Repository／Mapper 转为 Domain，UI 不直接读取外部 DTO。
- 正式契约：`docs/API_CONTRACT.md`，当前 DRAFT v0.6，未冻结；没有 App 可写生产数据库 Schema 契约。
- 主要依赖：`material_ui ^1.1.0`、`file_picker ^13.3.3`、`xml ^7.1.0`、`url_launcher ^6.3.2`、`timezone ^0.11.2`、`html ^0.15.7`、`google_mlkit_translation ^1.0.3`、`cached_network_image ^4.1.1`、`sqflite 2.4.6`、`path 1.9.1`。
- 应用标识 `dev.apexradio.apex_radio` 仅为开发占位，不是最终发布包名。

## 正式历年赛季模块

- 入口：`SchedulePage` → `ArchivePage`，由 `ArchivePage` 创建并最终关闭唯一 Repository；二级分站和成绩页共享但不拥有该连接。
- 初始页面不自动下载。用户点击后复用有效本地副本；没有有效副本时才下载固定官方 ZIP。
- 固定 F1DB Release `v2026.22.0`，Commit `4e06358bab6493eec219e9479283cced5f40c8e3`。
- 数据库 74,235,904 字节，SHA-256 `1703ff219124a07b440112df211c00b2b1d86a72e5a2de181eb608c347f8fcfc`。
- sqflite 使用 `readOnly: true`、`singleInstance: true`、`PRAGMA query_only = ON`；`PRAGMA integrity_check` 必须为 `ok`。
- Domain：`ArchiveSeason`、`ArchiveRace`、`ArchiveChampion`；Mapper 和 Repository 不依赖页面。
- 赛季页展示车手／车队冠军和分站；早期赛季无车队冠军时保持未知，不伪造记录。
- 分站保留官方长度、圈数和总里程，不用长度乘圈数替换官方总里程。
- 正赛保留名次、车手、车队、总时间、头名差距、退赛原因、积分、圈数、发车位和最快圈；与前一名差距只在同圈数且绝对时间完整时计算。
- 成绩页来源、加载文案和页脚可注入；历年页明确显示 `F1DB v2026.22.0`，现有 Jolpica／OpenF1 默认不变。
- F1DB 作者、项目地址、固定 Release 和 CC BY 4.0 许可说明在正式页面可见。该许可不覆盖 Formula 1 商标、新闻或图片。
- 当前历年模块只提供正赛；练习赛、排位赛和冲刺赛尚未接入。

### 实测数据与自审修正

- 2024：24 场；Max Emilian Verstappen 437 分；McLaren Racing 666 分。
- 第 24 轮：Yas Marina Circuit，5.281 km、58 圈、306.183 km。
- 正赛前三：Lando Norris 1:26:33.291；Carlos Sainz 头名差距 +5.832；Charles Leclerc +31.928。
- 首次实测发现最快圈为空。F1DB 将其存放在独立 `FASTEST_LAP` 记录，已按 `race_id + driver_id` 左连接修复并复测。
- 最终最快圈实测：Norris 1:27.438／Lap 52；Sainz 1:27.765／Lap 55；Leclerc 1:28.018／Lap 51。
- 逐级返回到赛程页正常，最终日志未发现崩溃、数据库异常或布局溢出。
- 单次 `dumpsys meminfo`：TOTAL PSS 454,672 kB；不是连续峰值或泄漏结论。
- 完整证据：`docs/verification/f1db/ARCHIVE_2026-12-03.md` 及同目录 `archive-*` 文件；决策 D-020。

### 双语名称与固定车手列

- 新增统一展示目录与 `BilingualText`：英文主文本下显示小字中文；未核对的名称保留英文，不机器猜翻。
- 目录兼容 Jolpica 连字符和 F1DB 下划线 ID，并补充真实数据库中的现役车手别名。
- 成绩页表头 40 逻辑像素、数据行 64 逻辑像素；左侧 192 逻辑像素车手列固定，右侧名次、车队、圈速和差距独立横滑。
- 固定列只影响横向滚动，页面纵向仍共用原滚动视图；Q1／Q2／Q3、练习赛和正赛的数据排序与差距计算未改。
- Widget 实测验证窄屏横滑后车手列横坐标不变、车队列明显移动；API 25 真实 F1DB 20 条成绩截图确认固定列和逐行对齐。
- 自审发现新增中文映射覆盖了同文件原有赛道参数，已从项目备份恢复并合并，原有 23 条赛道参数测试重新通过。
- 证据：`docs/verification/f1db/ARCHIVE_UI_2026-12-03.md` 与 `archive-ui-*` 截图；决策 D-021。

## F1 当前赛季、新闻与展示

- Jolpica 提供当前赛程、车手／车队积分、正赛、冲刺和本赛季正赛累计；OpenF1 提供练习赛和排位赛，均不是 Formula 1 官方实时计时接口。
- 23 条赛道技术参数和正赛最快圈已复核 23／23 字段一致；Bahrain→Sepang 来源异常保留并登记。
- 当前车队阵容按官方 `driverId` 白名单跨完整积分快照查找，当前两人阵容与特殊参赛记录分区。
- 当前车手有中文名、号码、双角度官方图片和最多三张官方写真；排名小图、详情图与全屏图采用不同尺寸。
- 默认新闻为 Formula 1 官方 `/en/latest` 结构化列表，支持分页、去重、失败重试、懒构建和返回顶部。
- 新闻全文通过设备端 ML Kit 英中翻译，可显示／隐藏译文；英文始终保留，单段失败可重试。通用长句机翻质量仍未通过。
- 下拉刷新阈值统一为 240 个 Flutter 逻辑像素，仅累计触摸；鼠标滚轮不累计。
- 赛程、新闻、成绩和写真 URL 使用进程内缓存；图片另有内存／磁盘缓存。赛事与文章没有跨重启离线恢复保证。
- 实时“正在比赛中”、延迟开赛、红旗和真实赛道天气未接入，不能由计划时间推断。

## 品牌、TR 与技术 POC 边界

- 方格旗品牌概念已落实到 Flutter 首屏和 Android 普通／圆形图标；API 25 实测通过。
- Android 12 以上系统 SplashScreen、自适应图标和厂商 Launcher 尚未做对应版本实测。
- TR 双语时间轴仍是独立演示；真实视频播放、音频提取、Sherpa-ONNX ASR、TR 音视频离线翻译、生产数据库和持久任务状态机尚未完成。
- F1DB Asset POC 与用户主动按需下载 POC 均保留独立入口和历史证据；POC 通过不等于生产更新策略冻结。
- 正式 `pubspec.yaml` 不注册大型 F1DB Asset；正式历年模块使用用户主动准备的应用数据库副本。
- 生产自动更新、断点续传、诊断 ZIP／旧库备份清理策略仍未完成或冻结。

## 日历与提醒：赛程变更后的提醒重算

- `CalendarService.syncSchedule(SeasonData)` 在赛程差异比对之后调用新增的 `_reconcileReminders`，把本地提醒的触发时刻移到新的开赛时间。
- 触发时刻按提醒记录自身的 `rule` 与 `leadMinutes` 套用新的 `utcStartMillis`，用户选定的提前量保持不变；没有记录时用订阅自身的规则新建。
- 新触发时刻与已有记录一致时直接跳过，重复同步不会重复安排闹钟。
- 新触发时刻已经过去时取消旧闹钟并把记录标记为 `expired`，不会按旧时刻误响。
- 同一赛段只保留一个闹钟（`rem:<internalEventId>`）；多个订阅覆盖同一赛段时以已生效的记录为准，结果与数据库行序无关。
- 修正一：`syncSchedule` 之前不区分订阅是否开启日历，只开启提醒的订阅会被写入系统日历事件；现在按 `calendarEnabled` 分流。
- 修正二：单个赛段的平台异常（例：日历权限被撤回）之前会中断整轮同步，现在只标记该赛段待重试，其余赛段与提醒照常对账。
- **尚未接入生产调用流程**：服务层能力已实现并有自动化测试覆盖，但 App 运行时还没有触发 `syncSchedule` 的生产调用方；开机／时区变化后的提醒恢复是 `reschedulePendingReminders` 的另一条路径，不等于赛程变更后的重算。
- 证据：`test/calendar_schedule_resync_test.dart`（8 项新增用例），以及 `test/calendar_service_test.dart` 的「时间变更会更新已有事件并重排提醒」（原用例名声称重排提醒但从未断言触发时刻，本轮补上）。

## 最终验证与交付

- `flutter analyze`：`No issues found!`（**2026-12-08 13:5x 实跑，11.6 s**；此前 2026-12-07 第一阶段整改轮实跑为 71.4 s）。
- `flutter test`：**245／245** 通过（`00:08 +245: All tests passed!`，**2026-12-08 13:5x 实跑**；此前记录 217／217 为更早时点值），其中日历与提醒专项 **103** 项（`test/` 下文件名含 calendar 或 reminder 的 **11** 个测试文件；此前记录的 75／96 项为更早时点值）。
- **构建命令（2026-12-07 21:49 再次更正）**：旧版本写「`flutter build apk --debug` 在本机**必然失败**」，该结论已被**干净克隆**对照实测证伪——干净克隆中 `flutter build apk --debug`（exit 0，89.1 s，219,160,027 B）与 `flutter build apk --release`（exit 0，225.6 s，105,222,895 B）**都成功**，Release 产物 `apksigner verify --print-certs` 退出码 0、证书 SHA-256 `ca465bd0cbacf9117521c5470f8cfdedc6104ec44ff1c58eed0f4d78fcf07e03`，与 `docs/INSTALLATION.md` §5.4 记录值逐字符一致。真实原因是工作副本 `build/` 目录 3.75 GB 的陈旧构建状态（仅清 `build\<模块>\kotlin` 无效），不是源码缺陷，也不是 Flutter / Kotlin 2.4.20 的必然限制。绕开方式按序为：用干净工作树 → 移走整个 `build/` → 兜底 `cd android && gradlew.bat assembleDebug '-Pkotlin.incremental=false' --no-daemon`（PowerShell 5.1 必须给 `-P` 参数加引号）。详见 `docs/INSTALLATION.md` 第 3、5.3、8 节。
- API 25 x86_64：`adb install -r` 返回 `Success`，真实 F1DB 成绩固定列横滑实测通过，Flutter 日志未报告异常。
- 当前 APK（构建产物）：`build/app/outputs/flutter-apk/app-debug.apk`。
- 大小：**254,250,828 字节**（**2026-12-08 14:36 按第十三轮源码重建**，含订阅重复添加防护、订阅结果反馈与已结束赛事拦截）。
- SHA-256：**`3214F002ECD88DFDCBF093F3B0C3039FF5586FB9E4C3854AC5BA66DF6440AE02`**（此前记录的 254,227,776 字节 / `6DB8BA87…` 为 APP-01 修复轮的旧值）。
- 交付副本：`DELIVERY_2026_12_07\apk\ApexRadio-0.1.0-p0-1-debug.apk`，与构建产物**逐字节一致**（同一 SHA-256；**第十三轮已追平**，v8 归档 `ApexRadio_DELIVERY_2026_12_07_v8.zip`）。
- **2026-12-07 21:43 该构建产物已被并发会话再次重建为 219,133,643 字节**（535 个条目，只带 x86_64 `libflutter.so`，缺 `lib/arm64-v8a/libflutter.so` 与 `lib/armeabi-v7a/libflutter.so`），**在 ARM 真机上无法启动，不可对外交付**；对外交付仍以交付包内的那份为准。
- 历史 APK：`deliverables/` 目录已随交付清理，**文件不再存在于磁盘**；下列体积仅供追溯，**不得**再作为「当前 APK」引用：
  - `ApexRadio-0.1.0-archive-ui-debug.apk`：231,652,458 字节（原「当前 APK」，已废弃）。
  - `ApexRadio-0.1.0-archive-debug.apk`：231,639,081 字节。
  - `ApexRadio-0.1.0-f1db-download-poc-debug.apk`：229,145,874 字节。
  - `ApexRadio-0.1.0-f1db-poc-debug.apk`：245,754,042 字节。
  - `ApexRadio-0.1.0-debug.apk`：231,597,170 字节。
- 完整清单与逐条处置见 `docs/delivery/phase1-remediation-2026-12-07/PHASE1_BASELINE_FIX_REPORT.md`。

## 实际开发环境与端口

- Flutter 3.50.0 stable、Dart 3.14.0；SDK 位于 `.tooling/sdk/flutter`，不执行 `flutter upgrade`。
- Pub 缓存：`.tooling/pub-cache`；Gradle 缓存：`.tooling/gradle-home`。
- Gradle 9.5.0、AGP 9.3.1、Kotlin 2.4.20、NDK 28.2.13676358；Android Kotlin／Java 编译目标 JVM 17。
- 构建使用 Android Studio bundled JDK；Android SDK 为 `%LOCALAPPDATA%\Android\Sdk`。
- 验证模拟器：`ApexRadio_API_25_x64`，Android 7.1.1／API 25 x86_64。
- App 不是 Web 服务，不监听 localhost 开发端口；ADB daemon 为 `127.0.0.1:5037`，外部数据使用 HTTPS 443。
- 主工程 Maven 与项目专用 Gradle init 使用阿里云镜像；未修改用户级或系统级 Gradle 配置。

## Git 状态

- `main` 分支尚无提交；未创建提交、未推送、未重写历史。
- 正式文件和文档仍未跟踪；`.tooling/`、`.dart_tool/`、`build/`、IDE 文件、Android 本地配置和大型 POC DB 按规则忽略。
- 修改前仍须执行 `git status --short --branch`，不得覆盖其他 Agent 的未提交工作。

## 临时外部设计交接与后续任务书

- `AGENTS.md` V1.1.4 明确 Kimi Work 为唯一主工程负责人；ChatGPT 负责独立产品审查、技术核验、UI／UX 审查和开发任务规划；Codex + DeepSeek 负责授权辅助开发。
- Claude Free 为临时辅助顾问；Gemini 仅为账号方便使用时的临时外部视觉与产品设计顾问；Grok 为非正式创意顾问。Gemini／Grok 不承担必须任务、强制审批或正式验收。
- Gemini 使用外部朋友账号，不是项目方长期稳定资源。其暂时不可用不得阻塞 ChatGPT、Kimi Work 和 Codex 独立完成工作；正式设计决策必须回到 `DECISIONS.md` 等项目文档。
- `ApexRadio-Gemini-Handoff.zip` 保持不动：2,607,559 字节，SHA-256 `b1f443cb85b8b5785e897e3dc6a86593b4b2dc8a78ccc8427ed21b829665da01`。
- ZIP 是历年模块之前的历史快照，不包含本轮历年与固定列页面，也不是项目资料的唯一存储位置。职责修正记录为 D-022。
- F1 动态专业知识库任务书仍只登记为后续规划，本轮未实施其审计、知识库、监控 POC、翻译集成或测试集。

## 覆盖缺口与未验证事项

- 历年练习赛、排位赛、冲刺赛及更细赛段状态未接入；未做全库逐表关联审计或全赛季逐场 UI 验收。
- 新闻通用长句仍有明显机翻，尚未达到自然、稳定、上下文一致的阅读质量。
- 未实现真实赛道天气、实时比赛／延迟开赛／赛会状态。
- 未实现 TR 真实播放、音频提取、ASR、TR 音视频离线翻译、生产数据库及核心任务状态机。
- 未实现赛事磁盘缓存、持久导入列表或跨重启恢复。
- 日历与提醒的赛程变更同步尚未接入生产调用流程：服务层实现与测试已完成，运行时未触发。
- 未执行 Release、正式签名、物理真机、现代 Android 多版本、不同真实屏幕、iOS 或完整独立 UI 验收。
- 当前 Flutter 全局红色主题与既定 Racing Cyan／Orange 品牌方向不一致；最终视觉定稿仍待独立方案评估，但不依赖 Gemini 持续参与。
- 重要阶段独立复核尚未完成；内部自审不替代独立验收。

## 下一阶段 Flutter 开发任务（待实际推进）

1. **历年排位赛最小闭环**：先只读核对 F1DB 排位记录类型和 Q1／Q2／Q3 字段，再扩展 Mapper／Repository，复用现有分阶段成绩页；以代表赛季真实数据做单元、Widget 和 API 25 实测。不得用正赛记录伪造排位成绩。
2. **历年练习赛与冲刺赛**：在排位赛验收后按上游真实类型分别接入，保持空成绩、退赛、缺失时间和来源语义，不把不同阶段混入正赛总时间。
3. **TR 真实链路垂直切片**：随后按独立授权依次推进本地视频播放、音频提取、Sherpa-ONNX 离线 ASR 与时间轴对齐；每一步单独构建和实测，不把演示页描述为真实识别完成。

当前仅整理任务和工程状态，尚未开始上述新一阶段实现。
