# Apex Radio API、展示与本地导入契约

状态：DRAFT v0.7，未冻结  
更新日期：2026-12-07

## 1. 范围

本文件定义当前 Jolpica、OpenF1、F1DB 历年只读查询、Formula 1 新闻与远程媒体、Domain 边界、设备端新闻翻译、双时区、缓存、本地视频导入语义和本地提醒平台通道语义。它不是 App 可写数据库契约，也不覆盖实时遥测、天气、视频播放、音频提取或 Sherpa-ONNX。冻结及后续不兼容变更必须按项目契约变更流程单独授权。

## 2. 外部数据源

### 2.1 Jolpica F1

发布主体：Jolpica F1 社区服务，非 Formula 1 官方实时计时接口。

| 用途 | HTTPS 端点 | 当前请求 |
|---|---|---|
| 当前赛季赛程与赛段 | `https://api.jolpi.ca/ergast/f1/current.json` | `limit=100` |
| 当前车手／车队积分 | `current/driverstandings.json`、`current/constructorstandings.json` | `limit=100` |
| 正赛成绩 | `{season}/{round}/results.json` | `limit=100` |
| 冲刺成绩 | `{season}/{round}/sprint.json` | `limit=100` |
| 本赛季正赛表现累计 | `current/results.json` | `limit=100` |

- 请求携带 `User-Agent: ApexRadio/0.1.0` 和 `Accept: application/json`。
- 当前文档限制为每秒突发 4 次、每小时 500 次，可能变化；实现不得依赖固定额度。
- 空成绩映射为空记录并显示“成绩待发布”，不得生成模拟排名。
- 赛季表现按每条正赛结果累计：出赛为结果记录数；`Finished` 或以 `+` 开始的圈数状态计完赛，其余计未完赛；完赛且名次前三计领奖台；积分为各条结果之和。
- 车队表现按车人次统计，不称为车队分站参赛次数。

### 2.2 OpenF1 练习赛与排位赛

- `sessions?year={year}` 获取年度会话，`session_result?session_key={key}` 获取练习或排位成绩，`drivers?session_key={key}` 获取车手。
- 使用会话类型与赛历 `sessionStart` 的 UTC 绝对时间匹配，最大容差 12 小时；没有可靠匹配时返回空成绩，不能选择另一分站。
- 练习赛数值型 `duration` 映射为最佳单圈秒数；排位赛 `duration` 数组依次映射为 Q1／Q2／Q3 单圈时间；`gap_to_leader` 映射为秒差；`number_of_laps` 映射为完成圈数。不得把练习赛最佳圈或排位阶段时间写入正赛总时间。
- 年度 sessions 在 Repository 内复用，单次会话顺序获取三个端点；当前文档免费限制为 3 次/秒、30 次/分钟，可能变化。
- OpenF1 是社区项目；接入不表示官方、实时、商业授权或永久可用。

### 2.3 F1DB 历年只读数据

- 固定上游 Release `v2026.22.0`，数据库内容不修改；F1DB 作者与贡献者、项目地址和 CC BY 4.0 许可说明在正式页面保留。
- 只有用户主动点击“准备历年数据”后才检查本地副本；有效副本直接复用，无有效副本才下载固定官方 ZIP。正式 APK 不注册大型 F1DB Asset。
- sqflite 使用只读单连接并启用 `PRAGMA query_only = ON`；准备后必须通过 `PRAGMA integrity_check`。
- `F1dbArchiveRepository` 提供赛季、冠军、分站和正赛查询；当前不支持历年练习赛、排位赛或冲刺赛，调用这些类型必须明确失败，不能用正赛伪造。
- 上游 Release 版本不是 App 可写 Schema 版本。本轮没有 App 可写迁移、生产自动更新或后台同步。
- 页面和 Repository 的所有权明确：根历年页面负责最终关闭；二级页面共享连接但不拥有或释放它。

### 2.4 Formula 1 官方新闻列表与文章页

- 默认列表：`https://www.formula1.com/en/latest`，后续页使用 `?page=N`；单页响应上限 5 MiB。
- 列表解析官方页面结构化元数据，保留文章 ID、slug、标题、摘要、发布时间、图片及 `link[rel=next]` 页码。加载更多按文章 ID 和规范化链接去重；下一页失败保留已有文章并允许重试。
- 原 RSS `https://www.formula1.com/en/latest/all.xml` 解析与测试保留，但不再是默认分页来源。RSS 缺省日期或图片时不猜补。
- 文章全文只从 `formula1.com` 或其子域 HTTPS 页面获取，响应体上限 5 MiB。
- JSON-LD `NewsArticle` 提供 `headline`、`datePublished`、`publisher.name` 和图片；正文仅接受 `typography-module_body...` 的 `<p>`，过滤导航、App 宣传、版权页脚和重复段落。
- 无法识别正文时显示摘要、错误、重试和原文入口，不伪造全文。样本可访问不表示所有文章均可免费访问或获准再分发。

### 2.5 设备端新闻翻译

- 生产实现以 `F1NewsTranslator` 封装 `google_mlkit_translation 1.0.3` 的 `OnDeviceTranslator`，源语言英文、目标语言中文。
- 引擎接收完整英文，F1 术语主要在输出后恢复；不得再把大量中文术语文本插入英文引擎输入而干扰句法。稳定误译可做明确后处理，但不能据此宣称通用上下文翻译达到人工质量。
- 标题和每个正文段落分别翻译并逐段展示；英文原文始终保留。单段失败不阻断后续段落，已完成译文保留，失败段可重试。
- 正文页提供“显示中文翻译／隐藏中文翻译”按钮。显示偏好只控制译文可见性，不取消请求或清除译文；隐藏时英文原文不变。`autoTranslate=false` 时首次开启会启动翻译。段数进度行与单段翻译中占位不展示，失败说明和重试保留。
- 引擎整段返回源文本时视为失败，不冒充中文；模型按需下载。页面释放自己创建的翻译器，异步代次防止过期结果写入已销毁页面。
- 首页卡片翻译按文章身份与源文本缓存并顺序处理；分页、刷新和 dispose 不得让过期文章结果写入新状态。
- 翻译仅供理解参考。真实设备已验证模型能返回中文，但通用长句仍有明显机翻问题；这不等于质量验收通过，也不等于 TR 音视频翻译完成。

### 2.6 Formula 1 远程人物、赛车与赛道素材

- 资料入口：`https://www.formula1.com/en/drivers`、`https://www.formula1.com/en/teams` 和当前分站官方页面。
- 图片通过 `media.formula1.com` HTTPS URL 按需加载，不打包进 APK，不声称开放许可。
- 当前车手各有右向、左向两张官方肖像；详情可左右滑动、点击全屏。`DriverEditorialRepository` 从官方车手页提取最多三张 `w_3200` 写真，过滤小新闻卡及赞助商素材；同车手请求去重并做进程内 URL 缓存。
- `NetworkMedia` 使用 `cached_network_image 4.1.1` 做内存与磁盘图片缓存，并按视图和 URL 限制解码尺寸。列表使用较小服务端图片，全屏可请求更高分辨率；磁盘缓存不等同于赛事或文章离线缓存。
- 23 条赛道技术参数字段为官方 `Circuit Length`、`Number of Laps`、`Race Distance`；总里程保留官方值，不用长度乘圈数替换。官方 `Fastest lap time` 是正赛最快圈纪录，不是排位或全场历史纪录。
- 22 条映射明确的官方彩色详细赛道图可显示，失败回退本地非官方轮廓。Bahrain 的 Jolpica `sepang` 与官方页面 Kuala Lumpur 数据／图存在冲突，该图暂不展示。
- 2026 起 Straight Mode／Overtake Mode 与旧 DRS 术语不得无差别混用；图内区域以官方原图为准。

## 3. DTO 到 Domain 边界

- `JolpicaMapper` 负责当前赛季；`JolpicaRaceResultRepository.fromResponse` 负责正赛、冲刺。
- `OpenF1PracticeRepository.fromResponses` 负责练习赛和排位赛；`JolpicaSeasonPerformanceRepository.fromResponse` 负责赛季表现。
- `Formula1NewsRepository.parseNewsListingPage` 负责新闻列表；`Formula1ArticleRepository.parseArticle` 负责 HTML／JSON-LD 到 `NewsArticleContent`。
- UI 不直接读取外部 DTO；中文赛事、车手、车队和国籍属于展示映射，未知名称保留原文或明确待提供。

### 3.1 SeasonData、Race、积分与车队阵容

- `SeasonData` 包含赛季、按轮次升序的比赛、车手与车队积分、获取时间和来源名。
- `Race` 包含轮次、名称、赛道 ID／名称、地点、国家、可空经纬度、正赛开始时间、明确时间标志、状态和赛段。
- `status` 只按日期分为 `completed`、`next`、`upcoming`，不表示实时、延迟或红旗。
- `DriverStanding` 保留车手 ID、号码、国籍、车队 ID、积分与胜场，这些字段是积分快照，不自动代表当前正式阵容。
- `teamRosterFor` 按 Formula 1 官方当前阵容的 `driverId` 白名单，从整个 `data.standings` 查找正式车手，不能只按当前 `constructorId` 过滤。其余同队记录放入“赛季内其他参赛记录”，不得混入当前两人阵容。
- 红牛体系特殊换人说明必须有官方来源；其他车队没有资料时只写“赛季内曾代表该队参赛，非当前正式阵容”，不推断原因。

### 3.2 SessionResult

- 类型：`race`、`qualifying`、`sprint`、`practice1`、`practice2`、`practice3`。
- 每条记录保留位置、原始位置文本、车手 ID、号码、姓名、代码、车队、发车位、积分、圈数、状态、可空绝对总时间、头名差距、最快圈及 Q1／Q2／Q3。
- “与第一名差距”保留接口语义；“与前一名差距”只在同圈数、双方绝对总时间完整且差值非负时计算。
- 排位 UI 分为 Q1、Q2、Q3 三个独立表格；各阶段按本阶段有效时间排序和编号，Q2、Q3 只显示有对应时间的记录，空时间保持待发布。
- 练习赛显示 Pos、No、Driver、Team、Best Lap、Gap、Laps，不计算正赛“与前一名”差距。
- 正赛官式横向表保留总时间／状态、头名、前一名、最快圈、发车位、圈数和积分。
- 成绩表左侧车手列固定，只有其余数据列参与横向滚动；固定列与数据列使用相同行高，页面纵向仍共用一个滚动视图。
- 车手、车队、赛事和赛道使用英文主文本与已核对的小字中文副标题。Jolpica 连字符 ID 与 F1DB 下划线 ID 统一规范化；未知历史名称保留英文，不机器猜翻。

### 3.3 杆位与最快圈卡片

- 排位开始后才请求杆位；第一名时间取 Q3、Q2、Q1 中首个非空值，无数据时显示待发布。
- 本赛季本站正赛最快圈比较所有已发布 `FastestLap` 值，不假定分站冠军就是最快圈车手。
- 本赛季最快圈与官方历史正赛纪录分开展示。

### 3.4 历年 Archive 与正赛映射

- `ArchiveSeason` 保留年份、分站数和可空车手／车队冠军；早期赛季无车队冠军时返回 null，不生成占位冠军。
- `ArchiveRace` 保留轮次、日期、大奖赛正式名称、赛道、长度、圈数和官方总里程；总里程不得由长度乘圈数替换。
- `F1dbArchiveMapper` 将 SQLite 行映射到上述 Domain 和 `SessionResultEntry`，UI 不直接消费 SQL 行。
- 正赛查询使用 `RACE_RESULT`；最快圈按 `race_id + driver_id` 左连接独立 `FASTEST_LAP` 记录，不能假定最快圈位于正赛行内。
- 绝对总时间、头名差距、退赛原因、积分、圈数、发车位和最快圈保留上游语义；退赛不伪造成完赛时间。

## 4. 双时区与天气边界

- `race_time.dart` 使用 `timezone` 的 IANA 数据；23 条赛道有映射。
- `circuitTimeLabel` 输出赛道当地日期、时间和实际 UTC 偏移；`beijingTimeLabel` 固定为 `Asia/Shanghai`。
- 不使用固定时差，夏令时按比赛日期计算；未知赛道显示待核验。
- 天气尚未接入；未来赛道天气必须使用赛道时区，并保留预报生成时间和时效。

## 5. 加载、刷新与缓存生命周期

- `ScheduleController`、`NewsController` 使用明确加载状态、请求代次和 `dispose`；失败保留已有内容。
- `MainShell` 持有一个 `CachedRaceResultRepository(CompositeRaceResultRepository)`，练习赛和排位赛路由 OpenF1，正赛和冲刺路由 Jolpica。
- 成绩缓存 key 为 `{season}/{round}/{resultType}/{sessionStartUtc}`；非强制读取复用成功快照和同 key 进行中请求。
- `force: true` 重新联网，失败不删除旧快照；赛事缓存只在当前进程有效，不是离线或跨重启恢复。
- 历年 F1DB 查询不经过上述在线成绩缓存；本地数据库准备完成后，赛季与正赛查询不依赖实时网络。
- 首页和全部新闻页采用 `CustomScrollView` 与懒构建列表；到达底部附近按 `nextPage` 追加，不能一次性构建所有文章。长页面提供返回顶部。
- 下拉触发阈值统一为 240 个 Flutter 逻辑像素，只累计触摸；鼠标滚轮不累计。
- 列表使用钳制滚动物理，关闭 stretch／glow，保留固定可拖动滚动条；宽成绩表使用横向滑动。

## 6. 本地视频导入契约

- `MediaPicker` 是可替换边界，生产实现为 `SystemMediaPicker`／`file_picker`。
- 仅选择用户明确授权的单个视频，不申请全盘存储权限、不上传、不一次性读取完整视频到内存。
- 保存名称、扩展名、可空字节数、来源 URI、可空本地路径和导入时间。
- 取消保留列表，重复来源替换，失败不添加；当前仅内存保存。
- “已选择 · 等待音频处理”不表示播放、解码、音频提取、ASR 或翻译完成。

## 7. 本地提醒平台通道契约

平台通道名称固定，Dart 与原生两侧必须一致：

| 通道 | 方向 | 方法 |
|---|---|---|
| `dev.apexradio.apex_radio/calendar` | Dart → 原生 | `listCalendars`、`createEvents`、`updateEvents`、`deleteEvents`、`readEvents`、`findEventByUri` |
| `dev.apexradio.apex_radio/permissions` | Dart → 原生 | `checkPermissions`、`requestCalendarPermission`、`requestNotificationPermission`、`requestExactAlarmPermission`、`canScheduleExactAlarms`、`openAppSettings` |
| `dev.apexradio.apex_radio/reminders` | Dart → 原生 | `scheduleReminders`、`cancelReminders` |
| `dev.apexradio.apex_radio/reminders` | 原生 → Dart | `onReminderFired` |

本地导入通道 `dev.apexradio.apex_radio/f1db_poc` 不属于本文范围。

- `onReminderFired` 的参数为 `{"reminderId": "<提醒 id>"}`。原生侧在 `NotificationManager.notify(...)` 之后调用；通知 id 仍是 `reminderId.hashCode()`，同 id 覆盖不重复通知的既有语义不变。
- 原生侧回报是尽力而为：回报失败只写日志，不得让通知本身失败，也不得让原生侧抛出异常。
- Dart 侧由 `CalendarService.markReminderFired(reminderId)` 处理：仅当记录存在且 `state == scheduled` 时写为 `fired`，同时写入 `lastAttemptMillis`、`updatedAtMillis` 和 `lastResult`；记录不存在或已处于 `fired`／`cancelled`／`expired`／`failed` 时不产生任何写入，重复回报幂等。
- 该转换对应 `docs/delivery/phase1-remediation-2026-12-07/REMINDER_SELF_HEALING_DESIGN.md` 第 4.2 节状态机中的 `scheduled ──触发──> fired`；`fired` 记录不再被 `reschedulePendingReminders()` 当作过期项改写。
- 边界：回报依赖 Flutter 引擎存活。引擎未运行时回报被丢弃，记录保持 `scheduled`；该缺口属于自愈设计范围，本轮不实现。

## 8. 当前验证证据

- 最新静态分析无问题，**343／343** 自动化测试通过（**2026-12-09 实跑**），其中日历与提醒专项（**2026-12-09 按 `test/` 下 11 个 `calendar_*.dart` 测试文件实测**）**103 项**、订阅与权限专项（**2026-12-09 按 `test/` 下 3 个 `subscribe_*.dart` 测试文件实测**）**16 项**（两项均含在 343 之内，不重复相加；此前记录的 96／95／80 项为更早时点值）；正式 `lib/main.dart` Debug 构建成功。固定车手列的窄屏 Widget 测试验证横向滑动前后车手横坐标不变、车队列明显移动。
- 过期提醒的已排期闹钟会被主动取消：批量排期与重排两条过期分支均调用 `gateway.cancelReminders()`，并新增 7 例单测（`test/calendar_reminder_expiry_cancel_test.dart`）。
- 已知限制：平台拒绝取消时记录被写为 `expired`，取消守卫只对 `scheduled` 状态的记录生效，因此下一轮同步**不会**自动重试，闹钟可能继续留在平台上；本轮未改状态映射。
- 提醒触发回报链路有自动化证据：原生 `onReminderFired` 回报后 `reminder` 记录由 `scheduled` 变为 `fired`，同一提醒重复回报只写入一次，已触发的提醒不再被 `reschedulePendingReminders()` 标为 `expired`（`test/calendar_reminder_fired_test.dart`，5 项）。
- 该链路另有真机证据：在 Android 16（API 36，x86_64 模拟器）上运行 `integration_test/reminder_fired_native_test.dart`，由真实精确闹钟触发广播接收器，记录变为 `fired`；同一提醒再次真实触发时记录未被改写、写入次数不变（连续 4 次运行结果一致）。
- 历年模块基础证据以 `docs/verification/f1db/ARCHIVE_2026-12-03.md` 为准；本轮双语与固定列的 Android 证据以 `docs/verification/f1db/ARCHIVE_UI_2026-12-03.md` 为准。
- 其余覆盖 DTO 映射、分阶段成绩、真实官方 HTML 样本、新闻分页去重、逐段翻译及失败恢复、车队当前阵容、23 条赛道参数、图片写真、懒加载、240 阈值、窄屏、缓存和双时区。
- 真实 ML Kit 已验证输出与失败边界，但通用长句翻译质量仍未通过。历年其他赛段、全库审计、物理真机、现代 Android 多版本、Release、实时赛会状态、天气与重要阶段独立复核不得由上述测试外推。
