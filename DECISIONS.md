# Apex Radio 决策记录

## D-001：采用 V1.1.3 协作规则

日期：2026-12-02

- 背景：需要主动上下文管理、Kimi Work 第一轮自审和普通任务持续推进机制。
- 结论：安装 V1.1.3 根 `AGENTS.md` 和十个 Skills，保留 V1.1.1、V1.1.2。
- 理由：减少过度前置审查，同时保留重要阶段独立复核。
- 影响：正式共享文件与状态文件由 Kimi Work 维护，Git 操作继续分项授权。
- 验证：候选静态校验 217/217；安装文件逐字节比对一致；自动注册尚未验证。

## D-002：采用主动上下文持久化协议

日期：2026-12-02

- 背景：不能依赖聊天记忆或平台自动压缩。
- 结论：维护 `PROJECT_STATE.md`、`DECISIONS.md`、`SESSION_HANDOFF.md`；可靠读数存在时使用 40/55/65/75 项目管理阈值，否则使用事件信号。
- 理由：保证长任务、阶段切换和跨会话恢复具有工程证据。
- 限制：阈值不是平台官方限制，不得伪造上下文百分比。

## D-003：普通开发与重要阶段复核分离

日期：2026-12-02

- 背景：逐任务等待独立审查阻碍可运行产品推进。
- 结论：Kimi Work 对每个板块完整自审，ChatGPT 复核整体架构、核心链路、安全隐私、重要集成和发布前状态。
- 理由：保持开发效率与重要风险独立审查的平衡。
- 限制：自审和独立审查均不能替代客观测试。

## D-004：使用项目本地 Flutter SDK 和用户级 Path

日期：2026-12-02

- 背景：本机最初未找到可用 Flutter SDK；用户随后授权下载安装必要工具，并允许在避免环境冲突的前提下配置 `Path`。
- 结论：将 Flutter 3.50.0 stable 下载并解压到 `<项目根目录>\.tooling\sdk\flutter`，`.tooling/` 加入 Git 忽略；仅向当前用户 `Path` 追加一次 `<项目根目录>\.tooling\sdk\flutter\bin`，不修改机器级 `Path`，不执行 `flutter upgrade`。
- 理由：SDK 与工程共同管理且不纳入版本控制；用户级 `Path` 让新终端可直接使用 Flutter/Dart，同时保留所有旧条目并避免系统级冲突。
- 影响：已经运行的旧进程可能仍继承旧环境，脚本需要显式刷新进程 `Path`；Pub 和 Gradle 缓存继续放在 `.tooling/`。
- 验证：官方 ZIP 为 1,868,535,132 字节，SHA-256 为 `35fb843409c80a1c69b64bbae1756bba437222f909622d83540e266e1759aab8`，ZIP 完整性检查通过；实际运行确认 Flutter 3.50.0、Dart 3.14.0、DevTools 2.61.0。刷新环境后的 `where.exe flutter`、`where.exe dart`、`flutter --version` 和 `dart --version` 均成功，用户 `Path` 中目标条目数量为 1。


## D-005：采用最小 Android Flutter 验证基线

日期：2026-12-02

- 背景：需要先得到可分析、可测试、可构建和可运行的最小产品框架，避免在架构方向未确认前引入业务依赖。
- 结论：使用 `flutter create --empty --project-name apex_radio --org dev.apexradio --platforms=android .` 创建工程；保留生成的 Gradle 9.5.0、Android Gradle Plugin 9.3.1 和 Kotlin 2.4.20，使用 JDK 21，不执行依赖升级。代码只拆分为 `lib/main.dart`、`lib/app.dart`、`lib/pages/home_page.dart`，显式启用 Material 3，并添加两个 Widget 测试。
- 应用标识：`dev.apexradio.apex_radio` 仅为开发占位，不是最终发布包名。
- 理由：减少变量，先验证工具链和基础 UI；暂不引入 Riverpod、网络、音视频、ASR 或翻译依赖。
- 缓存：Pub 与 Gradle 分别使用 `.tooling/pub-cache` 和 `.tooling/gradle-home`。Gradle 发行包通过镜像续传，但必须以官方 SHA-256 和 ZIP 完整性检查验证后才可载入 Wrapper 缓存。
- 验证：Flutter 静态分析与两个 Widget 测试通过；Gradle 9.5.0 已实际运行在 JVM 21.0.6。NDK 28.2.13676358 安装后 Debug APK 构建成功，ADB 安装和 `MainActivity` 启动成功，首页截图已检查；详细产物哈希、日志和覆盖缺口见 `PROJECT_STATE.md` 与 `docs/verification/flutter-framework/`。

## D-006：为当前 Flutter 使用 x86_64 验证 AVD

日期：2026-12-02

- 背景：原 `Week8_API_26` 使用 32 位 x86，当前 Flutter SDK 将该 CPU 架构映射为不支持的目标平台。
- 结论：保留原 AVD 不变，利用本机已有的 `system-images;android-25;google_apis;x86_64` 新建 `ApexRadio_API_25_x64`，验证时只运行一个模拟器。
- 理由：避免额外系统镜像下载，同时满足当前 Flutter 的最低 Android API 24 和受支持 CPU 架构要求。
- 影响：该 AVD 仅用于基础框架验证；较低 Android 版本上的启动成功不代表已完成现代 Android 全版本兼容验收。


## D-007：建立官方来源优先的按需技术研究与证据归档机制

日期：2026-12-02

- 背景：技术结论需要可追溯的版本、日期、许可证和原始依据，不能依赖聊天记忆，也不能把网页访问、资料查阅、POC、实现和测试混为同一完成状态。
- 选项：一是继续按聊天记录临时传递结论；二是在业务开发前一次性补齐所有主题资料；三是建立统一来源登记，以官方资料优先并按业务需要开展研究。
- 结论：采用第三种机制。`docs/research/SOURCE_REGISTER.md` 统一登记实际查阅来源；Flutter、F1 数据、数据库、音视频、ASR、离线翻译和平台安全分别维护主题文档。其他主题按需研究，不为了填满资料库阻塞工程。
- 理由：官方文档、官方 Release、包注册表和模型发布方资料更适合核验版本与约束；按需研究减少无效前置工作；统一登记使采纳、拒绝、冲突和未验证事项可追溯。
- 状态规则：分别使用 `RESEARCH_PENDING`、`RESEARCHED`、`FACTS_VERIFIED`、`POC_PENDING`、`POC_PASSED`、`IMPLEMENTED`、`TESTED`，按具体结论标记，禁止以资料查阅代替 POC 或以代码存在代替测试。
- 冲突处理：来源不一致时并列保留原文、查阅日期和采用依据，不静默覆盖。当前明确保留 Flutter Windows Release JSON 与 3.50.0 实际基线的不一致，以及 Dart 3.14.0 标签 Changelog 的 `Unreleased` 与官方发布页的不一致；两处原因均未确认。
- 影响：新研究先登记来源再形成结论；版本、许可证和 Commit 必须有原始依据；重大技术选型继续记录正式决策，冻结契约继续执行变更控制。
- 本轮验证：实际检索并读取 Flutter/Dart 官方文档、GitHub Release、Android Developers、pub.dev、Hugging Face 模型卡和 SDK 许可证原文；AGP 9.3 系列官方兼容性矩阵已补齐，与项目 AGP 9.3.1、Gradle 9.5.0、Build Tools 36.0.0、默认 NDK 28.2.13676358 一致。
- 未解决问题：其余六个主题尚未形成技术选型；`material_ui` 页面版本与许可证、Kotlin 精确兼容矩阵、Riverpod、Release、真机与现代 Android 多版本适配仍待按需核验。本轮只建立研究文档，没有新增业务 POC。


## D-008：优先交付可展示的初版页面框架与本地演示

日期：2026-12-02

- 背景：基础工具链已可用，用户要求以效率为主，先完成 App 初版，再进行细节打磨。
- 结论：优先实现首页、赛事日程和 TR 工作台三个主页面，提供本地演示赛事、积分榜和双语无线电消息，以及可操作的 TR 时间轴；不在本阶段接入真实赛事 API、数据库、文件选择、视频播放、音频提取、ASR 或翻译。
- 理由：先验证整体产品结构和核心交互，避免大型依赖和前置研究继续阻塞可运行产品。
- 边界：所有示例均标识为本地演示，不得把样例数据、时间轴交互或代码存在描述为真实数据接入、视频播放、ASR 或离线翻译完成。
- 验证：`flutter analyze` 无问题；6 个 Widget 测试通过；Debug APK 构建成功。APK 已通过 ADB 推送后安装，`MainActivity` 启动成功并获得窗口焦点；首页模拟器截图已实际查看，原始证据位于 `docs/verification/app-shell/`。
- 覆盖边界：仅首页完成模拟器截图复核；赛程和 TR 页面目前只有 Widget 测试证据。Release、真机、现代 Android 多版本、完整 UI 独立验收及真实业务链路均未验证。

## D-009：接入 Jolpica 只读赛事数据与系统本地视频选择

日期：2026-12-02

- 背景：可展示初版已完成，用户要求继续实现真实 API 和资料导入，优先推进业务而非继续打磨演示。
- 结论：当前赛季赛程与车手积分榜接入 Jolpica F1；通过独立 Mapper 转换为 Domain，首页和赛程页不再使用演示赛事。本地视频使用 `file_picker` 系统选择器，保存当前会话内的文件引用与元数据。
- 数据边界：API 使用自定义 User-Agent、超时、大小限制、明确异常和手动刷新；不静默回退演示数据。当前无磁盘缓存、自动轮询或离线持久化。
- 文件边界：只读取用户明确选择的视频，不申请全盘存储权限、不上传、不一次性读入内存；导入成功不代表播放、解码、音频提取、ASR 或翻译完成。
- 构建环境：新增插件的 AGP 8.5.2 构件因 Google Maven 直连超时下载失败。主工程及项目专用 `.tooling/gradle-home/init.d/apex-mirrors.gradle` 增加阿里云镜像，限定主构建的插件 buildscript 后构建成功；未修改用户级或系统级 Gradle 配置，未升级既有依赖。
- 验证：静态分析无问题，20 项自动化测试通过，Debug APK 构建和安装成功。模拟器实际显示 2026 赛季 23 场比赛、最新积分榜和系统文件选择器，并完成 72 B 元数据样本导入；证据位于 `docs/verification/real-data/`。
- 未解决问题：真实可播放视频、持久文件访问、重启恢复、音频提取、ASR、翻译、Release、真机和现代 Android 多版本仍未验证。


## D-010：F1 展示采用双时区、明确刷新阈值和共享进程内成绩缓存

日期：2026-12-03

- 背景：用户要求同时查看赛道当地时间和北京时间，降低鼠标／触摸操作造成的刷新误触，并减少页面切换时重复加载。
- 结论：使用 `timezone` 的 IANA 数据库和 23 条赛道映射，同时展示赛道当地时间与 `Asia/Shanghai` 北京时间；下拉阈值设为 160 个 Flutter 逻辑像素且只累计触摸；由 `MainShell` 共享 `CachedRaceResultRepository`，普通复开读取成功快照，强制刷新重新联网。
- 理由：固定时差无法正确处理夏令时；明确输入和阈值能区分滚动与刷新；共享仓库比每个页面各建 HTTP 客户端更能保持一致并集中释放资源。
- 边界：缓存不是磁盘或离线缓存；强制刷新失败保留旧快照供后续读取，但当前请求仍显示错误。未来天气必须使用同一赛道时区。实时比赛、延迟开赛和赛会状态仍不得由计划时间推断。
- 验证：双时区、夏令时、未知赛道、阈值、缓存复用、强制刷新和失败保留均有测试；第 22 轮真实成绩复开与短下拉已保存模拟器 XML。

## D-011：默认新闻切换到 Formula 1 官方 RSS

日期：2026-12-03

- 背景：Autosport 新闻在模拟器和主机直接请求中均返回 HTTP 405，原首页没有真实新闻可显示。
- 结论：默认新闻源改为 `https://www.formula1.com/en/latest/all.xml`；保留原 Autosport 实现和解析测试，但不绕过服务端验证、不用演示文章掩盖错误。
- 依据：Formula 1 官方 RSS 于 2026-12-03 实测 HTTP 200 且 XML 结构可解析，模拟器最终显示真实标题和摘要。
- 边界：当前 RSS 样本没有文章发布时间和图片字段，界面显示“发布时间未知”，不猜补。RSS 可访问与素材使用权分开处理。
- 验证：新增官方来源与缺省字段测试，自动化总数变为 39；官方新闻截图与 XML 已检查。

## D-012：完善分阶段成绩、官方新闻全文与移动体验

日期：2026-12-03

- 背景：练习赛缺少真实成绩，Jolpica 卡塔尔排位返回 22 条排名但第一名 Q1／Q2／Q3 全为空；用户同时要求官方风格分阶段表、赛道纪录、新闻全文与逐段翻译，并继续降低刷新误触。
- 结论：练习赛和排位赛按需使用 OpenF1，正赛、冲刺、赛程、积分与赛季正赛累计继续使用 Jolpica。OpenF1 练习赛数值型 `duration` 映射最佳圈，排位数组依次映射 Q1／Q2／Q3；各阶段按本阶段有效时间排序并生成阶段名次，不能把最终排位名次冒充 Q1／Q2 名次。
- 新闻：默认保留 Formula 1 官方 RSS，全文从官方文章页提取 JSON-LD 元数据和正文段落，英文标题与各段正文通过设备端 ML Kit 英中模型翻译；原文始终保留，失败显示错误和重试，不填造中文。
- 展示：接入官方彩色赛道图、官方正赛最快圈纪录、本赛季本站最快圈、杆位卡、车手双图和本赛季正赛表现表；远程素材不打包，不宣称开放许可。
- 刷新：D-010 的 160 逻辑像素阈值由本决策调整为 240；继续只累计触摸，鼠标滚轮不累计。首页改为新闻优先，赛程和排名保留独立栏目。
- 验证：最终静态分析无问题，48 项自动化测试通过；API 25 模拟器实际显示 FP1、Q1／Q2／Q3、正赛、杆位时间、官方新闻全文和设备端中文翻译。精确证据与最终 APK 哈希见 `docs/verification/real-data/VERIFICATION_2026-12-03.md`。
- 边界：上述验证不扩展为物理真机、现代 Android 多版本、Release、正式签名、实时赛会状态、天气、历年资料库或重要阶段独立复核通过。


## D-013：新闻分页与媒体缓存、当前阵容筛选及翻译质量边界

日期：2026-12-03

- 背景：用户实测发现首页需要顶部赛程卡与持续新闻分页，长列表和全屏图片内存过高，排名图片反复加载，车手写真不足；红牛体系旧积分快照混入非当前车手；新闻出现未翻译段和明显机翻；赛道技术数据需要重新审计。
- 新闻与滚动：首页顶部保留赛道赛程卡，下方为 Formula 1 官方列表新闻。默认列表改用官方 `/en/latest?page=N` 结构化元数据与下一页游标，RSS 解析保留但不再承担默认分页。首页和全部新闻页使用懒构建列表、底部分页与返回顶部，240 逻辑像素刷新阈值不变。
- 媒体：引入 `cached_network_image 4.1.1`，按视图限制内存解码和磁盘缓存尺寸；排名小图、详情图与全屏图使用不同宽度。新增官方车手页写真提取，最多三张，过滤小新闻卡和赞助商素材。该决策是新增明确依赖，不是执行全量依赖升级。
- 当前阵容：按官方车队页的 `driverId` 白名单跨全部积分记录查找当前两人阵容，旧车队字段只用于特殊参赛记录。红牛当前为 Max Verstappen／Isack Hadjar，Racing Bulls 当前为 Liam Lawson／Arvid Lindblad；Lawson 与 Tsunoda 的临时代打说明分别保留官方依据。
- 翻译：真实设备证明“翻译前把中文术语直接插入英文”会导致 ML Kit 丢名和重复词，改为完整英文输入、输出后恢复术语。单段失败隔离和重试保留，源文本原样返回视为失败。零星稳定误译可以修正，但不得将术语表或后处理描述为通用上下文翻译质量已解决。
- 赛道：复核脚本同时抓取官方长度、圈数、总里程和正赛最快圈，仅更新验证 JSON，不自动改写 Dart。2026-12-03 的 23／23 技术参数和 23／23 正赛最快圈与本地目录一致；Bahrain→Sepang 的来源异常保留，不凭旧赛历常识更改。
- 验证：最终静态分析、68 项自动化测试、Debug 构建和 API 25 实测以最新验证记录为准。设备实测首页第二页、返回顶部、第二张定妆照、新增写真、两队阵容和内存；真实正文 10／10 段返回中文，但仍有不通顺机翻，质量项保持未解决。
- 边界：不表示物理真机、现代 Android 多版本、Release、正式签名、历年资料库或重要阶段独立复核通过。作出本决策时 F1DB 研究附件路径不可读，未审查、未采纳、未接入；后续重新下载和桌面 POC 见 D-015。


## D-014：新闻译文可见性与翻译进度展示分离

日期：2026-12-03

- 背景：用户要求删除新闻页“正在翻译第几段”的提示，并能主动选择是否查看中文翻译，后续源码将交由 GPT 做页面美观优化。
- 结论：正文加载后提供“显示中文翻译／隐藏中文翻译”按钮。可见性只控制标题和段落译文，不取消正在进行的模型请求，不删除已完成译文，也始终保留英文原文。若页面以 `autoTranslate=false` 创建，首次开启时启动翻译。
- 展示：删除段数状态行和单段“翻译中”占位，完成译文按原逻辑出现；翻译失败说明与重试入口保留。重试按钮在翻译进行中禁用，避免重复请求。
- 验证：Widget 测试覆盖隐藏、恢复、英文保留、无段数提示和失败恢复；最终全量测试、构建和模拟器结果以最新验证记录为准。
- 边界：这是新闻阅读偏好的会话内 UI 状态，尚未做跨页面或跨重启持久化；与翻译质量、首页卡片翻译开关和 GPT 后续视觉调整无关。Claude 审查附件本轮不可读，未据此声明任何审查问题已修复。

## D-015：F1DB 固定版本先隔离验证，再决定移动端接入

日期：2026-12-03

- 背景：上一轮 F1DB 数据级研究没有留下持久附件，旧临时路径不可复用。用户要求从固定官方地址重新下载，先完成隔离 POC，不把 ZIP 当数据库，也不直接接入 Flutter。
- 结论：固定 `v2026.22.0`，把 ZIP、官方校验文件和单独解压的 `f1db.db` 保存在 `poc/f1db/`。先验证官方 SHA-256、ZIP 唯一成员、数据库大小、桌面 SQLite 只读完整性和少量真实 schema 查询，再决定是否进行 Flutter／Android POC。
- 验证：ZIP SHA-256 为 `63baf8bf3c21743f940b8640e14aecc80fe3f4227e9f47b4343571b249e77bf7`，与官方校验一致；数据库 74,235,904 字节，SHA-256 为 `1703ff219124a07b440112df211c00b2b1d86a72e5a2de181eb608c347f8fcfc`。`mode=ro`、`query_only=ON` 下完整性为 `ok`，31 张表可查询，覆盖 1950–2026 共 77 个赛季。查询前后数据库哈希未变化。
- 数据发现：2024 McLaren 的 `season_entrant_driver` 包含两名 `test_driver=1` 记录和两名正式车手。最初“按车队查询应只有两条”的验证假设被实际数据否定，已修正检查；后续映射必须处理测试车手、轮次和代打，不能把查询条数强行写成两人。
- 影响：详细 SQL 和证据在 `docs/verification/f1db/`；大型 ZIP／DB 不进入 Assets 或源码 ZIP。D-013 中“F1DB 附件不可读、未审查”的描述仅表示当时状态，由本决策补充更新。
- 边界：本决策只批准并记录隔离桌面 POC，不代表正式采纳、许可证审查、全库准确性、Flutter Asset、Android SQLite、Repository、历年 UI 或真机测试通过；也未决定完整打包还是生成子集。Claude 审查附件仍不可读，是独立阻塞。

## D-016：F1DB 技术 POC 与正式分发分阶段决策

日期：2026-12-03

- 背景：桌面 POC 通过后，需要明确许可证、上游更新、完整体积和 Android 复制／只读打开路径，避免直接把 74 MB 数据库塞进正式 Assets 或同时开发历年 UI。
- 已核验：固定标签 LICENSE 为 CC BY 4.0；Release 使用赛季轮次和补丁编号，当前说明对应 JSON Schema v6.5.0。标签 Commit 为 `4e06358bab6493eec219e9479283cced5f40c8e3`，GitHub API 标示标签未签名。sqflite Android 使用系统 SQLite，官方 Asset 文档要求 Android 通常先复制再打开。
- 结论：最小完整库 Android POC 可使用临时 Asset，仅验证复制、只读完整性、代表查询、二次启动和故障路径；这不等于选择 Asset 为正式分发。正式分发优先候选为用户主动按需下载官方完整 ZIP，裁剪子集暂缓，自建后端本轮不采用。
- 依赖边界：`sqflite 2.4.6` 和 `path 1.9.1` 已在锁文件中间接存在；若 POC 采用，只转为直接依赖，不执行全量升级。间接存在不代表项目 API 已验证。
- 合规边界：正式分发必须保留 F1DB 署名、CC BY 4.0／免责声明链接、固定版本和修改说明。该许可不覆盖 Formula 1 图片、新闻、商标或其他素材。
- 影响：方案、体积估算、文件边界和验收清单写入 `docs/research/F1DB_MOBILE_POC.md`，数据库研究同步更新。正式分发方案尚未冻结，实施 POC 仍需按清单控制范围。
- 当前验证：本轮只完成资料核验和文档，没有添加依赖、复制 Asset、修改 Flutter 业务源码、构建 APK 或执行 Android POC；状态保持 `POC_PENDING`。


## D-017：品牌概念图同时落实到 Flutter 首屏与 Android 原生图标／启动资源

日期：2026-12-03

- 背景：用户提供并确认 Apex Radio 多色流光方格旗概念图，要求落实应用图标和开机进入页面。品牌任务优先于尚未开始的 F1DB 移动 POC；不改变既有全局 UI 主题。
- 来源边界：实际读取并复制概念图到 `docs/reference/design/apex-radio-icon-concept.png`，原图不变。单独设计说明文本不可读，因此实现依据为实际看到的图片；`#020D13` 是本轮实现选择，不冒充缺失文本中的官方色值。
- 结论：以 `tool/generate_branding_assets.py` 派生可重复生成的资源。Flutter `BrandSplashPage` 展示完整方格旗与字标，约 1500 ms 后以 300 ms 淡入 MainShell，并正确释放 Timer；既有测试通过 `showBrandSplash: false` 保持直接主页。
- Android：旧版启动背景使用深色品牌图；API 26 以上使用自适应图标，API 31 以上增加系统 SplashScreen 配置；Manifest 同时声明普通和圆形图标。五密度普通与圆形 PNG 均由脚本生成。
- 实测修正：首次 API 25 应用列表显示默认绿色 Android 图标。定位为 `roundIcon` 只有 v26 XML、缺少旧版 PNG；补齐五密度 `ic_launcher_round.png` 后重新构建安装，最终应用列表显示真实品牌图标。
- 验证：静态分析无问题，71 项自动化测试通过，Debug APK 构建和 API 25 安装成功；冷启动品牌页、进入首页和应用列表图标均已截图并实际查看。最终 APK 为 231,597,170 字节，SHA-256 为 `3ce9a17d7b4e3869e8e16c8525e0a62771353655f34eb81ee2e0575d3d5c395d`。
- 工具边界：共享构建环境检查不能解析 Flutter 动态 SDK 配置，保持 pending；实际 Gradle 构建成功。`apk-verify.py` 在安装、启动和截图后出现 API 25 `bad pid '-A'` 兼容错误，后续使用 ADB 对同一 APK 完成验证，不将工具错误当成 App 通过或失败证据。
- 影响：品牌资源进入正式工程与源码包；F1DB 大型 ZIP／DB 仍不进入 Assets 或源码包。详细证据见 `docs/verification/branding/VERIFICATION_2026-12-03.md`。
- 边界：仅实测 API 25 x86_64 模拟器；Android 12 以上系统 SplashScreen、自适应图标、现代真机、厂商 Launcher、Release 和正式签名尚未验收。本决策不表示重要阶段独立复核通过。


## D-018：F1DB 完整库 Android POC 通过，但正式分发仍不冻结为 Asset 方案

日期：2026-12-03

- 背景：D-016 要求先以固定完整库验证 Android 复制、只读打开、代表查询、二次启动和故障路径，再决定正式历年数据接入；本轮获得明确实施授权。
- 实施：新增独立 `f1db_poc_main.dart` 技术入口，不修改正式首页或历年 UI。`sync_f1db_asset.py` 验证固定上游 ZIP／DB 后同步临时 Asset；安装器执行空间检查、唯一临时文件、长度与原生流式 SHA-256、原子重命名和无效旧库备份。sqflite 使用只读单连接，Repository 管理重复打开和关闭。
- 依赖边界：只把锁文件中已有的 `sqflite 2.4.6` 与 `path 1.9.1` 转为精确版本直接依赖，没有版本升级。大型 DB 不进入源码 ZIP，Asset manifest 和同步脚本保留可复现路径。
- 实测：API 25 x86_64 首次复制 2,434 ms，完整性 1,056 ms，代表查询 71 ms；二次启动不复制，验证 1,214 ms，完整性 1,039 ms，查询 21 ms。所有指定赛季、冠军、赛道、前三和 McLaren 正式阵容一致；写入被拒绝、业务表为 0、查询后哈希不变。
- 包体：POC APK 245,754,042 字节，相对品牌基线增加 14,156,872 字节，低于预设 80,000,000 字节阈值；APK SHA-256 为 `ca149de0aab1fc8c3467c4dca2032e697584ee3d1826b44e74cb29555418b414`。
- 内存：首次复制 PSS 采样 238,843 → 328,843 → 400,850 kB，增量 162,007 kB；查询后 dumpsys 总 PSS 268,651 kB。二次启动复用后总 PSS 264,831 kB。PSS 为离散采样，不声称连续峰值监控。
- 验证：静态分析无问题，81 项自动化测试通过，Debug 构建与 API 25 安装成功；详细日志、截图、meminfo 和机器可读结果位于 `docs/verification/f1db/ANDROID_POC_2026-12-03.md` 与同名 JSON。
- 结论：本轮最小技术 POC 通过。`rootBundle` 复制有明显但本轮可接受的采样内存开销，且 Asset 与设备副本并存；因此 POC 通过不等于正式选择完整 Asset 分发。正式分发仍优先评估用户按需下载固定官方 ZIP，另行授权实现。
- 边界：故障注入使用小型主机夹具；未做物理真机、现代 Android 多版本、Release、生产下载／更新、迁移、Domain 映射、历年 UI、全库准确性或发布许可验收。


## D-019：F1DB 按需下载技术 POC 通过，生产更新与历年 UI 仍分开实施

日期：2026-12-03

- 背景：D-018 的完整 Asset POC 通过，但完整 Asset 与设备副本并存，且 `rootBundle` 复制有实际采样内存成本；因此继续验证用户主动下载固定官方 ZIP，而不把 Asset 方案冻结为正式分发。
- 实施：新增独立 `f1db_download_poc_main.dart` 技术入口。Dart 流式下载固定 ZIP，Android `ZipFile` 流式解压唯一 `f1db.db` 并同步计算 SHA-256；ZIP／DB 长度和哈希、空间、唯一临时文件、原子重命名和旧库备份均受控。更新前关闭旧 SQLite 连接，更新后复用只读完整性与代表查询验证器。
- 自审修正：统一原生解压结果为 `F1dbExtractionResult`；替换后复核失败时保留 `.failed-<suffix>` 错误现场并恢复可用旧库；下载期间页面销毁后不再重新打开验证器。
- 包体边界：当前下载 POC 不再注册大型 F1DB Asset，APK 条目检查未发现 F1DB DB。最终 APK 为 229,145,874 字节，较 Asset POC 小 16,608,168 字节；SHA-256 为 `0e3f495297c71ddad72584ea2615bc6fbdc44ebb0c93420fd43f191f1fa3c8ad`。
- 验证：静态分析无问题，95 项自动化测试通过。API 25 x86_64 本地复用不下载，复用检查 688 ms。最终 APK 一次强制下载因 30 秒无流事件中止，10,600,253 字节分片保留且旧库未替换；根据用户“继续”指示非连续重试后，下载 11,307 ms，解压 933 ms，总更新 12,832 ms。成功采样 PSS 268,933 → 最高 275,647 kB，增量 6,714 kB。旧库备份保留，完整性为 `ok`，代表查询 29 ms，写入被拒绝且查询后哈希不变。
- 结论：固定 Release 的用户主动按需下载、流式解压、固定哈希、原子替换、旧库保护和只读复核技术 POC 通过。详细证据见 `docs/verification/f1db/DOWNLOAD_POC_2026-12-03.md` 与同名 JSON。
- 边界：技术 POC 不等于正式历年 UI、生产自动更新或发布验收。诊断 ZIP 与旧库备份当前保留，生产清理策略、断点续传、Domain 映射、迁移、全库审计、真机／现代 Android／Release 和重要阶段独立复核仍未完成。


## D-020：正式历年模块采用赛程入口、主动准备和只读 F1DB

日期：2026-12-03

- 背景：固定完整库的 Asset 与按需下载两项技术 POC 已通过，但正式 App 仍不能按赛季查询冠军、分站和正赛；需要把 POC 能力转为最小正式业务闭环，同时不增加底部第五栏、不提前进行视觉 redesign。
- 结论：在赛程页提供“历年赛季”入口。`ArchivePage` 持有并释放 `F1dbArchiveRepository`；只有用户点击后才检查本地副本，无有效副本才下载固定官方 ZIP。数据库以只读单连接打开，启用 `query_only` 并执行完整性检查。
- Domain 与 UI：新增 `ArchiveSeason`、`ArchiveRace`、`ArchiveChampion` 和独立 Mapper／Repository；赛季选择展示冠军、分站列表和分站摘要，正赛复用 `SessionResultPage`。该页增加可空来源、加载和说明参数，不改变现有 Jolpica／OpenF1 默认行为。
- 数据边界：保留上游官方总里程、绝对总时间、头名差距、退赛原因、积分、圈数、发车位和最快圈；退赛不伪造成完赛时间，早期赛季没有车队冠军时保持未知。上游 Release 不视为 App 可写 Schema 版本，本轮没有数据库迁移。
- 自审修正：首次 Android 实测发现最快圈为空；只读复核确认其位于独立 `FASTEST_LAP` 记录。改为按 `race_id + driver_id` 左连接，最终 20 条正赛记录保留且最快圈与圈次真实显示。
- 验证：静态分析无问题，106 项自动化测试通过，正式 `lib/main.dart` Debug 构建和 API 25 x86_64 安装成功。2024 年 24 场、Max 437 分、McLaren 666 分、Yas Marina 5.281 km／58 圈／306.183 km、前三时间差距和最快圈均实测；逐级返回正常。详细证据见 `docs/verification/f1db/ARCHIVE_2026-12-03.md`。
- 交付：`deliverables/ApexRadio-0.1.0-archive-debug.apk`，231,639,081 字节，SHA-256 `661d88ca15f621f277671dc2ae3dcc85e6191be2009eb4f861482727282e2727`。
- 边界：当前历年模块仅含正赛；练习、排位、冲刺后续接入。生产自动更新、断点续传、诊断文件清理、全库审计、真机／现代 Android／Release／iOS 和重要阶段独立复核仍未完成；本决策不冻结生产更新与清理终局。


## D-021：成绩页采用已核对双语副标题与固定车手列

日期：2026-12-03

- 背景：用户要求车手、比赛和赛道英文名称下显示小字中文，成绩表更紧凑，并在横向滑动时始终看清每行对应的车手。
- 结论：新增统一的车手、车队、赛道中文展示目录和 `BilingualText`。英文保留为主文本，中文为辅助副标题；没有已核对译名的历史条目保留英文，不使用机器猜翻。Jolpica 连字符与 F1DB 下划线 ID 在同一入口规范化，真实数据库中的现役别名单独登记。
- 表格：固定左侧 192 逻辑像素车手列，右侧名次、号码、车队、时间、差距等列独立横向滚动。表头统一 40、数据行统一 64 逻辑像素，避免左右行错位；页面纵向滚动仍保持单一视图。现有 Q1／Q2／Q3、练习赛、正赛排序和差距计算不变。
- 自审修正：新增赛道中文映射时覆盖了 `circuit_catalog.dart` 原有赛道参数，静态分析及时发现。已从项目备份恢复原 `CircuitFacts` 和 23 条赛道参数，与中文映射合并后重新通过全部分析和测试。Android 复核又补充 `kimi-antonelli`、`carlos-sainz-jr` 等真实 F1DB 别名。
- 验证：静态分析无问题，110 项自动化测试通过。窄屏 Widget 测试证明横滑后固定车手列横坐标不变、车队列明显移动；API 25 x86_64 使用 2024 阿布扎比真实 20 条成绩确认双语、紧凑布局和固定列。证据见 `docs/verification/f1db/ARCHIVE_UI_2026-12-03.md`。
- 边界：中文目录不是全历史车手／车队翻译库，未登记名称继续显示英文。本决策不改变外部数据契约、数据库只读策略或生产更新策略，也不表示物理真机、现代 Android 多版本、Release 或重要阶段独立验收通过。


## D-022：Gemini 调整为非必需临时外部顾问，正式决策回归项目文档

日期：2026-12-03

- 背景：Gemini 使用外部朋友提供的账号，不属于项目方长期稳定掌控的资源，不能成为持续工程依赖或强制审批环节。
- 核心职责：Kimi Work 仍是唯一主工程负责人；ChatGPT 负责独立产品审查、技术核验、UI／UX 审查和开发任务规划；Codex + DeepSeek 负责授权范围内的辅助开发；Claude Free 为临时辅助顾问。
- 临时顾问：Gemini 仅在账号方便使用时提供独立视觉与产品设计意见，不列为正式协作成员，不承担必须完成的任务，不参与强制审批，不作为项目资料的唯一存储位置。Grok 保持非正式创意顾问定位，同样不承担持续工程任务或正式验收。
- 连续性：Gemini 暂时无法使用时，ChatGPT、Kimi Work 和 Codex 继续推进能够独立完成的工作，不得因此阻塞项目。ChatGPT 暂时无法参与时仍按既有规则保留重要阶段“待独立复核”，不省略客观测试。
- 文档与资料：正式采纳的设计决策必须写入 Apex Radio 自身 `DECISIONS.md`、`PROJECT_STATE.md` 等文件，不得只存在于外部会话或交接包。既有 Gemini ZIP 保留为历史快照，不随本次职责修订重打包。
- 数据保护：所有外部账号只接收完成具体任务所需的最小化、脱敏资料，不上传 API Key、Token、密码、私钥、无关源码或无关个人数据；不对第三方服务的数据保存或训练策略作无证据断言。
- 实施边界：本次只对 `AGENTS.md`、Gemini 工作边界和正式状态文件做最小必要修订，没有重建规则体系、修改历史候选包或开始下一阶段 Flutter 功能实现。
## D-023：赛程变更后按新赛程重算提醒触发时间，并同步 PPT 与项目口径

日期：2026-12-07

- 背景：`CalendarService.syncSchedule` 已有赛程差异比对与系统日历事件更新逻辑，但一直没有生产调用方；`reschedulePendingReminders` 复用库中已存的触发时刻，只服务开机与时区变化路径，同样不按新赛程重算。赛程改期后，本地提醒仍按旧时刻触发。
- 决策：在 `syncSchedule` 末尾新增 `_reconcileReminders`，按新赛程重算本地提醒触发时刻。触发时刻使用提醒记录自身的 `rule`／`leadMinutes` 套用新的 `utcStartMillis`，用户选定的提前量保持不变；没有记录时用订阅自身的规则新建；同一赛段只保留一个闹钟，多个订阅覆盖时以已生效的记录为准。
- 幂等与边界：新触发时刻与已有记录一致时直接跳过，重复同步不重复安排闹钟；新触发时刻已过去时取消旧闹钟并标记 `expired`；单个赛段的平台异常只标记该赛段待重试，不中断整轮同步。
- 附带修正：`syncSchedule` 之前不区分订阅是否开启日历，只开启提醒的订阅会被写入系统日历事件，现按 `calendarEnabled` 分流；日历事件被用户手动修改并选择保留时仍不覆盖。
- 事实边界：服务层实现与自动化测试已完成，但 App 运行时仍没有触发 `syncSchedule` 的生产调用方，因此「赛程变更同步」不得描述为已上线能力。开机后的提醒恢复是 `reschedulePendingReminders` 的另一条路径，不得等同于赛程变更后的重算。
- 展示口径：课程展示 PPT 第 5 页补充 Flutter 与 Android Kotlin 的调用链和三个原生模块的职责，第 6 页架构改为四层职责边界；影响判断见交付目录 `PPT_IMPACT_CHECK.md`。
- 验证：`flutter analyze` 无问题；`flutter test` 213／213 通过，其中日历与提醒专项 71 项。新增 `test/calendar_schedule_resync_test.dart` 8 项用例，并为原有「时间变更会更新已有事件并重排提醒」补上触发时刻断言（该用例此前从未断言提醒触发时刻）。
- 边界：未执行 Release 签名、物理真机验证和重要阶段独立复核；未提交、推送或重写 Git 历史。

## D-024：交付基线以当前实际产物为准，废弃指向已删除 APK 的引用

日期：2026-12-07

- 背景：独立复核发现 `PROJECT_STATE.md`、`SESSION_HANDOFF.md`、`README.md` 仍把已随交付清理的 `deliverables/ApexRadio-0.1.0-archive-ui-debug.apk`（231,652,458 字节）当作「当前 APK」，并称 `flutter build apk --debug` 成功；本轮实跑证明该命令在本机必然失败。
- 决策：交付基线统一为**当前实际产物**：`build/app/outputs/flutter-apk/app-debug.apk`，254,227,021 字节，SHA-256 `3246A472568C28A6FF3ADF9FD802C74CD4DF1D4EC9AD788F4A259CB1E9E016D6`；交付副本 `DELIVERY_2026_12_07/apk/ApexRadio-0.1.0-p0-1-debug.apk` 与之逐字节一致。历史 APK 的体积记录保留在原处并标注「文件已不在磁盘，仅供追溯」，不再充当当前基线。
- 构建命令：唯一有效的构建方式是 `cd android && gradlew.bat assembleDebug '-Pkotlin.incremental=false' --no-daemon`；失败原因是 Kotlin 2.4.20 增量编译缓存 `Could not close incremental caches`，已用对照实验证明与 Flutter、Gradle daemon 均无关，`-Pkotlin.incremental.useClasspathSnapshot=false` 无效。
- 处置原则：当前状态文档（`PROJECT_STATE.md`、`SESSION_HANDOFF.md`、`README.md`、`docs/INSTALLATION.md`）直接更正；历史记录（`DECISIONS.md` 既往条目、`docs/verification/**`、`docs/ai-handoff/**`）**保持原文不改写**，逐条登记在 `docs/delivery/phase1-remediation-2026-12-07/PHASE1_BASELINE_FIX_REPORT.md` 的引用清单中，避免篡改历史。
- 边界：未修改原始 PPT 交付版本，未重新打包既有 ZIP，未执行任何 Git 操作。

## D-025：Release 签名与 Debug 彻底分离

日期：2026-12-07
- 背景：`android/app/build.gradle.kts` 此前让 Release 复用 Debug 签名，产物无法分发，也无法与已安装的 debug 包区分。
- 决策：新增 `signingConfigs.create("release")`，全部取值来自仓库外的 `android/key.properties`；仓库只保留占位模板 `android/key.properties.example`；`key.properties`、`*.jks`、`*.keystore` 已被 Git 忽略。**Release 不回退到调试签名**：`key.properties` 缺失时构建任务在图就绪阶段显式失败并给出指引。Debug 签名配置未改动。
- 边界：本轮未构建正式发布包，也未把任何真实密钥写入仓库、交付包、文档或日志。密钥生成步骤与校验命令写在 `docs/INSTALLATION.md` 第 5 节。

## D-026：本地闹钟的归属按「其它开启提醒的订阅」判定

日期：2026-12-07
- 背景：取消订阅时只判断「是否还有别的订阅覆盖该赛段」，不判断那个订阅是否真的开启了提醒，导致只开日历的订阅能让孤儿闹钟存活。
- 决策：新增 `_anotherSubscriptionKeepsReminder(internalEventId, subscriptionId)`，只有当**没有任何其它 `reminderEnabled` 且未取消**的订阅覆盖该赛段时才取消闹钟；`cancelSubscription` 与 `_cancelRemindersOf` 两条路径统一使用它。
- 验证：新增 `test/calendar_reminder_ownership_test.dart`（4 项）；2026-12-07 实跑 `flutter analyze` 无问题、`flutter test` 217／217 通过，其中日历与提醒专项 75 项。
- 边界：本决策只解决「取消后不留孤儿闹钟」；多订阅之间的**规则归属**（谁决定提前量）仍按 D-027 的设计结论留待下一批实施。

## D-027：多订阅提醒规则与闹钟自愈机制的设计结论

日期：2026-12-07
- 背景：独立复核指出多订阅同赛段时按 `subscriptionId` 字典序取首个订阅的规则，属于不可解释的静默覆盖；同时数据库、SharedPreferences 影子副本与系统闹钟三者之间没有一致性校验与自愈。
- 设计结论（**本轮只完成设计，未实施**）：
  1. 提醒规则采用「赛段级合并 + 显式优先的归属选举 + 单一闹钟 + 来源可解释」：候选为所有 `reminderEnabled` 且未取消的订阅，按「用户显式设置 > 订阅粒度更细 > 最近设置 > subscriptionId 兜底」排序，胜者决定触发时刻；
  2. 数据库是唯一事实来源，SharedPreferences 影子副本降级为缓存；自愈改为「按数据库期望态无条件重建 + 取消墓碑集合」，因为 `AlarmManager` 没有枚举已排期闹钟的公开接口；
  3. 需要的结构调整：schema v4（`subscription` 增显式标记与设置时间、`reminder` 增归属与来源、新增 `reminder_tombstone` 表）。
- 事实边界：`syncSchedule` 仍**没有生产调用方**；生产接入方案见 `docs/delivery/phase1-remediation-2026-12-07/PRODUCTION_WIRING_PLAN.md`，本轮未修改 `lib/pages/**`。
- 文档：`REMINDER_PRODUCT_RULES.md`、`REMINDER_SELF_HEALING_DESIGN.md`、`ORPHAN_ALARM_FIX_PLAN.md`、`REMINDER_TEST_PLAN.md`。


## D-028：APP-01 修复轮后的交付基线更新

日期：2026-12-07
- 背景：D-026 实施 APP-01 后，Debug APK 已按修复后的源码重建，产物哈希随之变化；D-024 记录的基线（254,227,021 字节 / `3246A472…`）是 APP-01 **修复前**的产物。
- 决策：当前交付基线更新为 **254,227,776 字节，SHA-256 `6DB8BA870CB0C5D0ED1CF3E187D80EE110E7CEE59F4BE83F375A07978426DBDE`**；
  `PROJECT_STATE.md`、`SESSION_HANDOFF.md`、`README.md`、`docs/API_CONTRACT.md` 四份**当前状态文档**同步更新；
  D-024 及既往条目按既有原则**保持原文不改写**。
- 产物证据：交付副本 `DELIVERY_2026_12_07/apk/ApexRadio-0.1.0-p0-1-debug.apk` 与构建产物逐字节一致；
  APK 的 `kernel_blob.bin` 内含 `_anotherSubscriptionKeepsReminder`，可证修复已进入产物；
  模拟器安装返回 `Success`、`topResumedActivity=dev.apexradio.apex_radio/.MainActivity`、logcat 无 `FATAL EXCEPTION` 与 `E/flutter`。
- 清单：交付包的有效清单为 `SHA256SUMS_revised_2026-12-07.txt`；`SHA256SUMS.txt` 仍为第一阶段交付时点的历史清单，按原样保留、不改写。
- 归档：`ApexRadio_DELIVERY_2026_12_07.zip` 为不可变 v1 归档（APP-01 修复前状态），**未覆盖、未改写**；
  另行生成 `ApexRadio_DELIVERY_2026_12_07_v2.zip`（APP-01 修复后状态）。
- 边界：**未改动课程展示 PPT** —— PPT 第 7 页数据卡仍为 213 / 71，与 APP 侧 217 / 75 存在口径差异，
  需在下一版 PPT 统一，本轮不擅自改图。未执行任何 Git 操作，未生成任何真实签名密钥。

## D-029：PPT 第 7 页测试计数与 APP 侧口径统一，发布 v3 交付归档

日期：2026-12-07

- 背景：D-028 记录了 APP-01 修复轮后的基线，并明确记录了口径差异 —— APP 侧全量测试 217／日历专项 75，
  而 PPT 第 7 页数据卡仍为 213／71。本轮用户授权把该差异转尽。
- 决策：PPT 第 7 页数据卡由 **213／71** 更新为 **217／75**（完整口径：217 项全量测试全部通过，
  其中 75 项是日历与提醒专项，包含在 217 项之内）；第 7 页演讲备注同步修正。
- 变更范围：**仅第 7 页数据卡与第 7 页备注**；P01–P06、P08 的 PNG 与上一版逐字节相同（SHA-256 比对 7/7 一致）。
- 产物：PPTX 13,096,806 字节 / `0A77C39D110AAE033447B1E19E6D587BAA4FC641D4319EB5367E7C6AF52E7473`；
  PDF 4,485,491 字节 / `53373BE68EBC72A4CFAE1CDF76A86B2B113CBCE6FCEE30AB995DCAB824E37EE8`；
  8 页 PNG 与逐页对比图已刷新。
- 验证：`flutter test` 217／217、日历与提醒专项 75／75 通过；`_geocheck.py` → `TOTAL ISSUES: 0`；
  PPTX 内 `ppt/slides/slide7.xml` 文本层含「217」「75」且全篇无「213」残留；PDF 文本层提取同样含「217」「75」且无「213」。
- 清单与归档：历史清单 `SHA256SUMS.txt` 按原样保留、不改写；当前有效清单仍为 `SHA256SUMS_revised_2026-12-07.txt`。
  `ApexRadio_DELIVERY_2026_12_07.zip`（v1）与 `ApexRadio_DELIVERY_2026_12_07_v2.zip`（v2）保持原样、未被覆盖；
  另行生成 `ApexRadio_DELIVERY_2026_12_07_v3.zip`。
- 边界：V2.1 基线目录与原始 PPT 交付版本未改动；未执行任何 Git 操作，未生成任何真实签名密钥。
## D-030：v2 交付归档被并发会话重新打包的事实记录与口径修正

日期：2026-12-07

- 背景：D-029 记录第三轮 PPT 口径统一并声明「v1、v2 归档保持原样、未被覆盖」。本轮末段核验时发现该声明已不成立：
  `ApexRadio_DELIVERY_2026_12_07_v2.zip` 的修改时间为 **2026-12-07 21:23:58**，与 D-029 记录的原始值不符。
- 观测到的实际状态：
  - v1 `ApexRadio_DELIVERY_2026_12_07.zip`：112,971,164 字节 / `3FA2281928115014F23F89DAB8298BBDF39C995BA302ED4F7A9714F9C48CBF0C`，修改时间 18:08:33 —— **未变**。
  - v2 `ApexRadio_DELIVERY_2026_12_07_v2.zip`：**已被重新打包**，现为 112,991,843 字节 / `9208EF61D18D6BB52C8200A92A9BBE187CAA106DFE195E52B77F93DFB91681DE`，23 条目，
    包内清单自校验 22/22 通过，`testzip()` 通过；包内含第三轮文档与 D-029，但**不含** `ppt/` 目录。
  - D-029 记录的 v2 原始值（112,988,423 字节 / `7429B5E5FCEA47D737FA7931B27B6C1D3D40B74DC213F2F5ADF7FFFEFA269C9F`）
    **字节已不可恢复**：已在 `ApexRadio_PPT_Project`、`<项目根目录>`、`<用户桌面>`、`%USERPROFILE%\Downloads`
    四棵目录树内按哈希全盘检索，未找到任何副本。
- 定性：本次重新打包由**并发会话**在本轮末段完成，不是本轮 PPT 更新的组成部分；本轮**未**主动重打包 v2，
  也**未**删除任何文件以促成该结果。本轮对其采取的处置是：**不再改动 v2**（不重新打包、不删除），
  并把事实如实写进交付包与复核目录的文档。
- 口径修正：D-029 中「v1、v2 归档保持原样、未被覆盖」一句**按本条修正为**——v1 未变；v2 已被并发会话重新打包，
  其当前哈希为 `9208EF61…`，原始哈希 `7429B5E5…` 的字节不可恢复。**D-029 条目本身按既有原则不改写**，以本条追加修正。
- 当前有效归档：**v3** `ApexRadio_DELIVERY_2026_12_07_v3.zip`（含 `ppt/` 目录的 PPT 交付件、当前文档与当前清单）。
- 边界：未执行任何 Git 操作，未生成真实签名密钥，未改动原始 V2.1 PPT 基准。
## D-031：交付包 source/ 快照的时点约定——与 D 盘工作副本的后续分叉

日期：2026-12-07

- 背景：本轮第三轮（PPT 计数统一 + v3 打包）进行期间，**并发会话**在 `<项目根目录>` 上继续推进了
  Release 独立签名与「提醒已触发回报」功能。本轮末段核对时，D 盘工作副本已与本交付包的 `source/` 快照分叉。
- 分叉事实（实测哈希）：

  | 文件 | 交付包 `source/`（= 已交付 APK 的对应源码） | D 盘工作副本（并发会话推进后） |
  |---|---|---|
  | `lib/data/calendar_service.dart` | 58,152 B / `2BE8ADD992FDF90E9EF0DE4DA6DE185D2B55D5C4C03B0A2485620170502A27DD` | 59,228 B / `25350070004AD7437B02…`（新增 `markReminderFired` 与 `onReminderFired` 回调） |
  | `docs/API_CONTRACT.md` | 14,475 B / `E1983CFCF15C983A…`（DRAFT v0.6） | 16,717 B / `5130D412C945…`（DRAFT v0.7，新增第 7 节「本地提醒平台通道契约」） |
  | `docs/INSTALLATION.md` | 7,994 B / `4AA7A2AFD14A1B9A…` | 11,033 B / `B3397F8797EBB980…`（新增 release 两步打包与证书指纹实测记录） |
  | `DECISIONS.md` | 46,937 B / `E1EE93B2807E2FCF…` | 同左（D-030 追加后一致） |
  | 其余 6 个文件 | — | 与 D 盘逐字节一致 |

  D 盘另有**新增**文件 `test/calendar_reminder_fired_test.dart`（5 项用例，21:30:27 新建），
  `<项目根目录>\build\app\outputs\flutter-apk\app-debug.apk` 已由并发会话重建（观测时点 21:26:50 为 254,227,776 B / `3CD32E7FD5838243...`，
  其后又于 21:33 重建为 254,229,966 B / `315893A5458CA61A...`，与并发会话的
  `REVIEW_2026_12_07\REMINDER_FIRED_CARD_2026_12_07.md` 记录一致），与本包交付的
  `6DB8BA870CB0C5D0ED1CF3E187D80EE110E7CEE59F4BE83F375A07978426DBDE` **不同**。
  按 `test/` 目录静态统计，D 盘现有 222 项测试声明、其中 `calendar_*` 8 个文件合计 80 项；
  也就是说**并发会话推进后的 D 盘测试数已不再是 217／75**。
- 决策：**交付包 `source/` 保持在「已交付 APK + 217／75 口径」对应的状态，不追同步发会话的进行中改动。**
  理由：
  1. 交付包的 APK、`source/`、清单、PPT 第 7 页数据卡（217 / 75）与测试报告必须**互相自洽**；
     若把尚未构建进本包 APK、且把测试数推到 222／80 的进行中改动并入 `source/`，
     交付包会自相矛盾（源码 ≠ APK、文档 217/75 ≠ 源码 222/80），比「快照滞后」更糟。
  2. 并发会话的改动**尚未完成验收**：新 APK 未在本轮做安装启动冒烟，新增的
     `calendar_reminder_fired_test.dart` 未在本轮实跑汇总计数。
  3. 本轮任务范围是 PPT 计数统一与 v3 发布；**不擅自修改当前交付版本**的约定在此同样适用。
- 分叉的处置方式：**显式记录，不掩盖**。见交付包 `05-版本信息与校验.md` 第 6 节
  「本包快照与 D 盘工作副本的分叉说明」与本条。上层约定「`source/` 与 D 盘逐字节一致」
  在此**按本条修正为**：`source/` 与「已交付 APK 所对应的 D 盘源码状态」逐字节一致；
  D 盘其后续的改动不自动并入本包。
- 边界：未修改 D 盘任何源码；未重新构建本包的 APK；未把并发会话的进行中改动写入交付包；
  未执行任何 Git 操作，未生成真实签名密钥。

## D-032：Release 签名在干净克隆中复现成功，并更正「flutter build apk 必然失败」的旧口径

日期：2026-12-07

- 背景：D-024 记录「`flutter build apk --debug` 在本机必然失败（Kotlin 2.4.20 增量编译缓存 `Could not close incremental caches`）」，D-025 完成 Release 与 Debug 签名分离。2026-12-07 21:43–21:49 在**干净克隆**（git clone + 应用工作区 diff + 复制未跟踪文件 + 逐字节覆盖，649/649 源文件 SHA-256 逐字节一致）中对照实测：`flutter build apk --debug`（exit 0，89.1 s）与 `flutter build apk --release`（exit 0，225.6 s）**均成功**，D-024 的「必然失败」结论被证伪。真实原因是工作副本 `build/` 目录 3.75 GB 的陈旧构建状态（仅清 `build\<模块>\kotlin` 无效，实测复发），不是源码缺陷，也不是 Flutter 或 Kotlin 2.4.20 的必然限制。
- 决策：按 D-024 的处置原则（当前状态文档直接更正、历史条目不改写），更正 `docs/INSTALLATION.md`（§2、§3、§4、§5.3、§5.4、§5.6、§7，并新增 §8 干净克隆复现记录）、`PROJECT_STATE.md`、`SESSION_HANDOFF.md` 中的同一措辞；D-024 及其既往条目**保持原文不改写**。新的构建口径为：干净工作树 → 移走整个 `build/` → 兜底 `-Pkotlin.incremental=false`。
- 新增交付风险登记：工作副本 21:43 重建的 `build/app/outputs/flutter-apk/app-debug.apk`（219,133,643 B，535 个条目）只带 x86_64 `libflutter.so`，缺 `lib/arm64-v8a/libflutter.so` 与 `lib/armeabi-v7a/libflutter.so`，**在 ARM 真机上无法启动，不可对外交付**；交付包内 `apk/ApexRadio-0.1.0-p0-1-debug.apk`（254,227,776 B / `6DB8BA870CB0C5D0ED1CF3E187D80EE110E7CEE59F4BE83F375A07978426DBDE`，538 个条目、三 ABI 齐全）不受影响。
- 验证：干净克隆 `flutter pub get` → `Got dependencies!`；`flutter build apk --release` 产物 105,222,895 B，SHA-256 `06E0C87FAC9F458A6353029F51E86158DA5CA89CC15D1B9FAD5AF42C18DC202B`；`apksigner verify --print-certs` **退出码 0**，证书 `CN=Apex Radio`，SHA-256 `ca465bd0cbacf9117521c5470f8cfdedc6104ec44ff1c58eed0f4d78fcf07e03`，与 `docs/INSTALLATION.md` §5.4 记录值**逐字符一致**；干净克隆 `apk/release` 路线与工作副本 `apk/release` 路线的指纹同为 `ca465bd0…`；干净克隆 `git status` 仅 `?? android/key.properties.example`，`android/key.properties` 命中 `android/.gitignore:12`；release keystore 生成在仓库之外，口令只写入被忽略的 `android/key.properties`。
- 凭证卫生（2026-12-07 22:10）：复现完成后已把干净克隆内的 `android/key.properties` 副本（含明文口令）用可恢复删除移入回收站，克隆目录不再保留明文口令。全量复查结果：APP 仓库工作副本中仅 `android/key.properties` 本体含明文口令；Git 全历史／全对象、PPT 工作区（含交付目录、审查包与 `03_Work` 暂存区，2,181 个文件）、三个交付 ZIP 的全部条目（19／23／43）命中均为 **0**；交付目录与三个 ZIP 内均无 `key.properties`、`*.jks`、`*.keystore`。
- 边界：Release APK 仍未做真机安装与运行验证；`android/gradlew`、`android/gradlew.bat`、`android/gradle/wrapper/gradle-wrapper.jar` 与 `android/local.properties` **未被 Git 跟踪**，裸 `git clone` 不能直接构建（是否纳入版本管理待定）；未执行 `git add` / `commit` / `push` / `reset` 等任何 Git 操作；未改动交付包与 PPT。


## D-033：PPT 第 6 页演讲备注的层数口径修正（三层 → 四层）与 v4 交付归档

日期：2026-12-07

- 背景：第二轮起 PPT 第 6 页已改为**四层职责架构**（界面与业务层 / 通信层 / 原生层 / 系统能力层），
  但 `Static_Version_V2_1\PPT_FINAL_SPEECH.md` 的第 6 页演讲备注仍沿用 V2.1 基线的「整体分三层」，
  讲稿与页面自相矛盾：照备注讲会把已改成的四层说成三层。复核轮 `PPT_REVIEW.md` 亦把
  「演讲稿与页面口径不一致」列为待处理项。
- 决策：在 `03_Work\ro1\build_ro.py` 的 `NOTES_FIX` 字典中对第 6 页做**定点替换**
  （口播首句 + 讲解提示第 1 条），**不改写 V2.1 基线演讲稿**。
  理由：基线目录按约定不得改写；备注修正随交付分发、随构建脚本可追溯。
- 证据：PPTX 13,096,862 B / `2BABCB764AE79751C835EEC36AD6230A999E34F10E7A8295B987BC2B8A6E38AA`；
  PDF 4,521,122 B / `48515B4EA8EFE7F78F5494FC33E83EB3C766CA093FC2E5C947871569B30870D1`。
  两份 PPTX 的 91 个 OOXML 条目中 **90 个逐字节一致**，唯一差异 `ppt/notesSlides/notesSlide6.xml`；
  **8/8 张幻灯片 XML 逐字节一致**；重导出后 **P01–P08 共 8 页 PNG 与第三版逐字节完全相同**
  （预览图 9 张、逐页对比图 9 张同样未变）—— 备注不参与页面渲染，页面未变是预期结果而非巧合。
  备注文本层含「四层」且**无「三层」残留**，其余 7 页备注未变；第 7 页的 217 / 75 保持不变；
  `_geocheck.py` 输出 `TOTAL ISSUES: 0`；`_review_audit.py` 的 8 页 min_pt（均 13.0）、<14 pt 字符数（均 7）、
  图文面积比与字体分布与第三轮完全一致；PDF 文本层含「217」「75」且无「213」。
- 归档：按「不覆盖既有归档」的约定**另存 v4** `ApexRadio_DELIVERY_2026_12_07_v4.zip`；
  v1（112,971,164 B / `3FA22819…`，18:08:33）、v2（112,991,843 B / `9208EF61…`，
  21:23:58 被并发会话重新打包）、v3（181,715,607 B / `AA1784F8…`，22:04:21 快照，
  **内含第三轮 PPT 副本** PPTX `0A77C39D…` / PDF `53373BE6…`）**均未被覆盖**。
- 处置说明：本条目同时追加到 D 盘 `DECISIONS.md` 与交付包 `source/DECISIONS.md`（沿用 D-029～D-031 的做法）。
  D 盘另有并发会话追加的 D-032（Release 签名在干净克隆中的复现），**未回灌**到本包 `source/DECISIONS.md`：
  其描述的干净克隆与 phase1 交付文档不在本包内，按 D-031 的快照口径，`source/` 只保留与已交付 APK
  对应的决策链条，故本副本由 D-031 直接接续至 D-033，编号跳号在此显式说明。
- 边界：未改动任何页面内容；未改写 `Static_Version_V2_1\` 基线；未修改 D 盘任何源码；
  未重新构建本包 APK；未执行任何 Git 操作；未生成真实签名密钥。


## D-034：PPT 第 6、7 页演讲备注与页面口径对齐，发布 v5 交付归档

日期：2026-12-07

- 背景：复核轮独立核验发现两处「备注与页面口径不一致」：
  1. 第 6 页备注的工程边界句写「赛程差异比对和日历事件更新已有实现和测试，但还没接入生产流程，
     **提醒触发时间也不会随赛程变更重算**」，而第 6 页页面工程边界通栏写「赛程差异比对、日历更新与
     **提醒触发时间重算已有实现和测试**，但尚未接入生产流程」——两者对「提醒触发时间重算是否已实现」
     的表述相反（复核报告 PPT-09）。核对 `<项目根目录>\lib\data\calendar_service.dart` 的
     `syncSchedule()` → `_reconcileReminders()`：重算**确实已实现**，并有 8 项测试覆盖
     （`test/calendar_schedule_resync_test.dart`）；**页面表述正确，备注是 V2.1 基线的过时说法**。
  2. 第 7 页备注说「当前限制有**两条**要说明原因」，而第 7 页页面有**三张**「当前限制」卡，
     第三张「赛程变更后的自动提醒：服务层已实现差异比对、日历更新与提醒触发时间重算，但未接入生产流程」
     在备注里完全没有讲。
- 决策：经用户确认「两处都改」，在 `03_Work\ro1\build_ro.py` 的 `NOTES_FIX` 中做**定点替换**，
  **不改写 V2.1 基线演讲稿**。共五处：
  - P6 口播工程边界句 → 「工程边界：赛程差异比对、日历更新与**提醒触发时间重算已有实现和测试**，
    但尚未接入生产流程；开机恢复是另一条路径。」
  - P6 讲解提示 → 补注「提醒触发时间重算**已有实现和测试**，只是还没接入生产流程，别说成完全没做」；
  - P7 口播「当前限制有两条」→「当前限制有**三条**」；
  - P7 口播末段 → 补讲第三条限制（赛程变更后的自动提醒）；
  - P7 讲解提示 → 「优先保留 TR、新闻翻译与赛程变更后自动提醒三条」并补一条「第三条限制要讲准」。
- 证据：PPTX 13,097,046 B / `65C4268FAE656F20588D705C070522C7E2BF969F3D3D1FE0D3DABBE9D707B478`；
  PDF 4,484,314 B / `4201816D72AAEB41BD82F0583A990766E90389BDDC361E9E65EBFAF081FDC2D5`。
  两份 PPTX 的 91 个 OOXML 条目中 **89 个逐字节一致**，唯一差异为 `ppt/notesSlides/notesSlide6.xml` 与
  `ppt/notesSlides/notesSlide7.xml`；**8/8 张 `slideN.xml` 逐字节一致**。
  重导出后 **P01–P08 共 8 页 PNG 与第四版逐字节完全相同**（预览图 9 张、逐页对比图 9 张同样未变）——
  备注不参与页面渲染，页面未变是预期结果而非巧合。
  `_geocheck.py` → `TOTAL ISSUES: 0`；PDF 逐页文本层（UTF-16BE 解码后）与第四轮**逐页完全相同**，
  含「217」「75」且无「213」，8 页、`/MediaBox [0 0 960 540]`。
- PDF 体积变化说明（如实记录）：第五轮 PDF 比第四轮小 36,808 B，**不是内容变化**——逐页 PNG 8/8 逐字节相同、
  PDF 逐页内容流（8 页）的可见文字与坐标逐字符相同（差异仅为 PDF 内部对象编号偏移）、字体子集集合与 Producer 一致；差异来自 PowerPoint 导出时对相同可见内容的
  对象流编码与文档元数据（`/CreationDate`、`/ModDate`、`/ID`）。
- 归档：按「不覆盖既有归档」的约定**另存 v5** `ApexRadio_DELIVERY_2026_12_07_v5.zip`；
  v1（`3FA22819…`，18:08:33）、v2（`9208EF61…`，21:23:58 被并发会话重新打包）、
  v3（`AA1784F8…`，22:04:21，内含第三轮 PPT 副本）、v4（`A0A7796E…`，含第四轮 PPT 副本）**均未被覆盖**。
- 边界：未改动任何页面元素；未改写 `Static_Version_V2_1\` 基线；未修改 D 盘任何源码；
  未重新构建本包 APK；未执行任何 Git 操作；未生成真实签名密钥。

### D-035 第六轮：交付偏差修正与 v6 归档（2026-12-07 23:3x）

- 背景：交付终审核出三处「牵动已发布归档」的偏差——
  (1) `_build_delivery.py` 默认只重建当前有效清单、**不**重打归档，重跑后目录与已发布归档**静默失配**
      且退出码仍为 0、无任何告警；
  (2) `PDF_REEXPORT_AUDIT.md` 第 3 节表格中 `ApexRadio_DELIVERY_2026_12_07_v4.zip` **键名重复**（拆行残留）；
  (3) `05-版本信息与校验.md` 第 3 节 PPTX／PDF 表格**仍列第三轮哈希**，缺第五轮当前值。
- 决策：经用户拍板「重打 v6 修偏差」，处置方式如下——
  (1) `_build_delivery.py` 新增 `--rebuild-archive TAG`（**在清单重建之后**同步重打归档、已存在归档**拒绝覆盖**、
      打包后逐条目回验必须零差异），并新增**默认的归档一致性检测**（重建清单后立即与已发布归档逐条目比对，
      失配即显式列出差异并提示同步重打），以此消除「重建清单却不重打归档」的顺序耦合；
  (2) 删除 `PDF_REEXPORT_AUDIT.md` 第 3 节的 v4 重复行，并补入 v6 归档行；
  (3) `05-版本信息与校验.md` 第 3 节表格改为**第五轮当前值**（PPTX 13,097,046 B / `65C4268F…`、
      PDF 4,484,314 B / `4201816D…`），第三／四轮值改以历史说明保留；交付包 `README.md` 登记 v6 为当前有效归档。
- 归档：按「不覆盖既有归档」的约定**另存 v6** `ApexRadio_DELIVERY_2026_12_07_v6.zip`；
  v1（`3FA22819…`）、v2（`9208EF61…`）、v3（`AA1784F8…`）、v4（`A0A7796E…`）、v5（`BF5550E5…`）**均未被覆盖**。
- 边界：本轮**未改动** `ppt/`（PPTX `65C4268F…`、PDF `4201816D…`）与 `apk/`（`6DB8BA87…`），
  **未修改 D 盘任何 APP 源码**，未重新构建 APK，未执行任何 Git 操作，未生成真实签名密钥。

### D-036 Kotlin 过期闹钟重登记缺陷修复（2026-12-08 08:5x）

- 背景：`ReminderBridge.rescheduleAll()`（原第 45–64 行）在重建闹钟时只判断 `trigger <= 0`，**不与当前时间比较**。
  影子副本中触发时刻已过的条目会被重新登记；Android 对触发时刻已过的闹钟会**立即触发**，于是设备重启或时钟／时区变更后，
  用户会收到一条**已经过期**的提醒。Dart 侧 `calendar_service.dart` 的两条同步路径（`scheduleReminders` 与 `_reconcileReminders`）
  都已用 `trigger <= now` 把过期项标记为 `expired` 且不排期，Kotlin 侧缺少同口径判断，两侧不一致。
- 决策：
  (1) 新增 `android/app/src/main/kotlin/dev/apexradio/apex_radio/ReminderRebuildPolicy.kt`：**不含任何 Android 类型**的纯决策层，
      负责「已过期／仍需排期／保持不动」的判定与 requestCode 计算，使该逻辑可被纯 JVM 单测覆盖；
  (2) `ReminderBridge.rescheduleAll()` 改为按该策略分流：未过期 → 重新排期；**已过期 → 取消该 PendingIntent 并从影子副本移除**
      （不再重登记）；参数无效（无 id 或 `trigger <= 0`）→ 保持不动且不排期；
  (3) `buildPendingIntent()` 的 requestCode 改由 `ReminderRebuildPolicy.requestCode()` 给出，与 `ApexNotificationReceiver` 使用的
      `reminderId.hashCode()` 保持同一取值，同一 id 始终覆盖同一闹钟，不产生第二个闹钟。
- 测试：**新增** `android/app/src/test/kotlin/dev/apexradio/apex_radio/ReminderRebuildPolicyTest.kt`（10 个纯 JVM 用例，覆盖未来／已过期／
  恰在当前时刻／无 id／无 trigger／负 trigger／分组计划／requestCode 稳定性）；`android/app/build.gradle.kts` 新增
  `testImplementation("junit:junit:4.12")`。实测 `:app:testDebugUnitTest` → **10 tests / 0 skipped / 0 failures / 0 errors**
  （证据：`build/app/test-results/testDebugUnitTest/TEST-dev.apexradio.apex_radio.ReminderRebuildPolicyTest.xml`）。
- 边界：**未修改** `lib/pages/**`、未改核心日历与提醒业务逻辑、未改数据库表结构、未重建 APK、未执行任何 Git 操作、未生成真实签名密钥；
  **交付包 `DELIVERY_2026_12_07/` 内文件未改动**（含 `source/DECISIONS.md` 快照仍止于 D-035），故 v6 归档 `EE2F91C5…` 与四份清单保持不变。
- 遗留：影子副本读写与「降级为非精确闹钟」分支**仍未**被单测覆盖（需 Robolectric 或设备级验证，本机 Gradle 缓存无 Robolectric）；
  `rescheduleAll()` 仍只读影子副本、不读数据库的三级自愈改造（批次 C）未实施。

### D-037：`syncSchedule` 接入生产调用流程，闭合 APP-08（2026-12-08 09:0x）

- 背景：服务层 `CalendarService.syncSchedule()` 与 `_reconcileReminders()` 早已实现并被日历专项测试覆盖，
  但 `lib/pages/**` 内没有任何生产调用方 —— 赛程改期后系统日历事件与本地闹钟不会自动跟随。
  第一阶段整改轮因会话级权限拒绝规则 `edit(<项目根目录>\lib\pages/**)` 未能落地，方案记于
  `patches/pending_calendar_page_production_wiring.md`。
- 授权与前置：2026-12-08 08:52—08:53，经用户明确授权，备份会话级权限文件
  `~/.minimax/sessions/mvs_247cd541310f49b0b95bd5ef18c1dc00/permission.json`
  （备份 `permission.json.bak-2026-12-08-0852`，与原文件逐字节一致）后，
  **只**移除针对 `<项目根目录>\lib\pages/**` 的那一条 deny 规则；
  全局 `~/.minimax/permission.json` 未改动（其 `deny` 本就为空，`allow` 已覆盖 `<项目根目录>\**`）。
  解除后立即做写入探针验证通过。该操作推翻了任务书第八节第 4 条「不解除现有文件权限限制」，
  由用户当场授权取代。
- 实施前对原方案补正六处（详见补丁文档「与 2026-12-07 原方案的差异」）：
  (1) 补 `import '../domain/calendar.dart';`（`sessionFingerprint`/`contentHash` 的真实位置，原方案按样实施会编译失败）；
  (2) 指纹改用真实 `utcEndMillis`/`hasExplicitEnd`（原方案写死 null/false，结束时间变化不会触发同步）；
  (3) 指纹只在同步成功后提交（失败不再永久跳过，等下一次赛程变化重试）；
  (4) 同步进行中到达的新赛程以 `_syncPending` 标记，在本次结束后按当前赛程补跑（不再丢更新）；
  (5) 空 catch 改为 `on Object catch (_)`（原写法触发 `empty_catches`）；
  (6) 自动同步失败原因经 `autoSyncError` 透传到日历页展示（不再静默）。
- 实施内容：
  - `lib/pages/main_shell.dart`：按需创建共享 `CalendarService`（壳层拥有唯一 store/gateway）、
    赛程加载完成监听、内容指纹判重、同步编排与失败原因透传、`dispose` 注销监听并关闭 store；
    另新增顶层可测函数 `scheduleSyncFingerprint()`、`syncScheduleForProduction()` 与 `ScheduleSyncOutcome`。
  - `lib/pages/schedule_page.dart`：新增 `calendarService`/`autoSyncError` 参数并透传给日历页；
    并发会话此前加入的「日历与提醒」入口按钮原样保留，未覆盖其改动。
  - `lib/pages/calendar_page.dart`：新增「检查赛程变更」按钮（key `calendar-check-schedule`）、
    `_checkScheduleChanges()`、`_describeSync()`（含 failedReminders/retried/conflicts/disappeared），
    以及自动同步失败的「自动同步未完成」横幅。
  - `test/calendar_production_wiring_test.dart`（**新增 9 项**）：指纹三项、生产同步入口三项、日历页手动同步三项。
- 验证：`flutter analyze` → **No issues found**（0 问题）；`flutter test` → **231/231 全绿**
  （实施前基线 222，新增 9）。
- 边界与遗留：
  - **未**修改 `lib/data/**` 业务逻辑、数据库表结构与 Kotlin 提醒实现；未重建 APK；
    未执行任何 Git 操作；未生成真实签名密钥；
  - **未**改动 D 盘并发会话的既有改动（`lib/domain/race.dart`、日历入口按钮等），仅在其基础上追加；
  - PPT 第 6 页工程边界与第 7 页限制卡**仍保持「尚未接入生产流程」**，
    直到 APK 重建、交付包刷新与 PPT 重新导出完成并验证后才可改口径；
  - 交付包 `DELIVERY_2026_12_07/` 内文件未改动，故当前有效归档 v6 与四份清单保持不变。


### D-038 Kotlin 排期入口拒绝过期触发时刻（2026-12-08 09:0x）

- 背景：`ReminderBridge.scheduleReminders()` 的入参校验只有 `reminderId.isEmpty() || trigger <= 0L`，**不与当前时间比较**。
  直接经平台通道传入已过去的触发时刻时，会被写入影子副本并向 `AlarmManager` 注册；
  Android 对触发时刻已过的闹钟会**立即触发**，于是调用方会收到一条**已经过期**的提醒。
  D-036 已修复同类的重建路径（`rescheduleAll()`），但排期入口是另一条独立路径，缺口仍在。
- 决策：
  (1) 在纯决策层 `ReminderRebuildPolicy` 中新增 `ScheduleAction{INVALID, EXPIRED, SCHEDULE}` 与
      `scheduleAction(reminderId, trigger, now)`，**复用已有的 `isExpired`**，边界与 Dart 侧一致（`trigger <= now` 即过期），
      不引入任何 Android 类型；
  (2) `ReminderBridge.scheduleReminders()` 改为按该策略分流：过期 → 返回 `success=false / exact=false /
      scheduleId=null / error="触发时间已过，未安排提醒。"`，**不注册闹钟、不写影子副本**；
      参数无效 → 维持原「提醒参数无效。」语义；有效 → 走原有排期路径；
  (3) 整批请求**共用同一个 `now`**（与 `rescheduleAll()` 一致），避免同一批内判定不一致；
  (4) **平台层不主动取消同 id 的既有闹钟**：Dart 侧 `_reconcileWithIncoming()` 的过期分支已有
      `gateway.cancelReminders()` 覆盖该语义，平台层再取消会误删仍然有效的未来闹钟。
- 测试：`ReminderRebuildPolicyTest.kt` 新增 6 个纯 JVM 用例（未来→SCHEDULE／已过期→EXPIRED／恰在当前时刻→EXPIRED／
  无 id→INVALID／无 trigger→INVALID／**排期入口与重建入口共用同一边界的交叉校验**），用例总数 10 → 16。
  实测 `:app:testDebugUnitTest --rerun` → **16 tests / 0 skipped / 0 failures / 0 errors**
  （证据：`build/app/test-results/testDebugUnitTest/TEST-dev.apexradio.apex_radio.ReminderRebuildPolicyTest.xml`，2026-12-08 09:08:10）。
  另修改 `integration_test/reminder_native_test.dart`：第二个用例原先**只有 print、没有任何 expect**，
  名义上验证的「被拒绝」与「不影响其他提醒」两件事实际都未被断言；现改为同一批次内同时提交一个过期请求与一个未来请求，
  并断言过期项 `success=false / scheduleId=null / error 非空`、未来项 `success=true / scheduleId` 为自身 id。
  **该集成测试需真机或模拟器，本机未执行，仅完成代码修改。**
- Dart 侧基线复跑：`flutter analyze` → **No issues found!**（41.0s）；`flutter test` → **+231 All tests passed!**
- 边界：**未修改** `lib/**` 任何 Dart 代码（`lib/data` 属核心日历与提醒业务逻辑，本轮禁改）；
  **未修改** `lib/pages/**`；未改数据库表结构；未重建 APK；未执行任何 Git 操作；未生成真实签名密钥；
  **交付包 `DELIVERY_2026_12_07/` 内文件未改动**，故 v6 归档 `EE2F91C5…` 与四份清单保持不变。
- 如实披露的遗留：
  (1) Dart 批量路径 `scheduleReminders()` 与 `_reconcileReminders()` 的过期分支**只更新数据库记录、不调用
      `gateway.cancelReminders()`**（仅 `_reconcileWithIncoming()` 调用），因此**此前已排期**的同 id 闹钟在这些路径上
      不会被主动取消；该缺口位于 `lib/data`，属核心业务逻辑，本轮禁改，**仅登记不实施**；
  (2) 若触发时刻恰好在 Dart 计算 `now` 之后、平台调用之前越过，平台层会拒绝该请求，而 Dart 侧把
      `success=false` 映射为 `ReminderState.failed`（而非 `expired`），`lastResult` 会记下「触发时间已过，未安排提醒。」；
      该语义差异需改 `lib/data` 映射才能对齐，本轮未改；
  (3) 影子副本读写与「降级为非精确闹钟」分支**仍未**被单测覆盖（需 Robolectric 或设备级验证，本机 Gradle 缓存无 Robolectric）；
  (4) `rescheduleAll()` 仍只读影子副本、不读数据库的三级自愈改造（批次 C）未实施；
  (5) **交付包内 APK 仍是修复前的构建产物**（`6DB8BA87…`），未重建。

### D-039：APP-08 的 APK 重建与设备端到端验证（2026-12-08 09:2x）

- 背景：D-037 落地了 `syncSchedule` 的生产接入，但当时明确「未重建 APK、未做设备验证」。本条补齐这两项，
  并把验证口径固定下来。
- APK 重建：`android\gradlew.bat assembleDebug '-Pkotlin.incremental=false' --no-daemon` → **BUILD SUCCESSFUL**；
  产物 `<项目根目录>\build\app\outputs\flutter-apk\app-debug.apk`（与 `outputs\apk\debug\app-debug.apk` 逐字节一致）
  **254,241,556 B / `8D766BB0B6481C397FEE2B5E0F01B01DA0D4C5CA726501E000F377E6E902D79E`**（2026-12-08 09:21:49）。
  该产物包含本会话的 `lib/pages/**` 生产接入改动。
  **交付包内 APK 仍是旧件**（254,227,776 B / `6DB8BA87…`），按 **D-031** 的快照约定未追平，
  与 D-038 遗留项 (5) 的表述一致：交付包要等重新发布归档时才会刷新。
- 设备端到端：**新增** `integration_test/calendar_production_wiring_e2e_test.dart`，在 **Android 16（API 36.1）x86_64**
  模拟器上跑真实生产路径：真实 `ApexRadioApp` → 真实 `MainShell` → 用户在赛程页刷新 → 壳层内容指纹判重 →
  `syncScheduleForProduction` → 真实 `CalendarService` → 真实 MethodChannel → 真实 AlarmManager。
  赛程源用可切换的假仓库注入「上游改期 2 小时」，其余全部是设备真机行为。
  实测输出：`E2E_REMINDER_STATE=ReminderState.scheduled`、`E2E_REMINDER_TRIGGER=1799291314955`、
  `E2E_SYNC_NOTE=新增 0，变更 3，待核实 0，提醒重排 3`；**测试通过（1/1）**。
  第一次运行失败并暴露了一个真实细节：赛程写在 2026-03（早于设备时钟 2026-12）时，服务正确地把提醒判为
  「触发时间已过」并标记 expired —— 把测试赛程改成相对设备时钟的将来时刻后通过。
- 冒烟：生产 APK 安装并启动于同一模拟器，`topResumedActivity=dev.apexradio.apex_radio/.MainActivity`，
  logcat 无 `FATAL EXCEPTION` / `E/flutter`；界面实测渲染出真实赛程（2026 赛季 第 23 站 阿布扎比大奖赛）。
- 静态检查：`flutter analyze` → **No issues found**（0 问题）；`flutter test` → **231/231**（集成测试目录不在单测范围内）。
- 边界：本条**未**改动 `lib/data/**`、未改 Kotlin、未做 Git 操作、未生成真实签名密钥；
  **未**改动交付包 `DELIVERY_2026_12_07/` 内任何文件（v6 归档 `EE2F91C5…` 与四份清单保持不变）；
  模拟器已关闭，截图证据留在 `03_Work/`。
- 遗留：本机模拟器**没有可写的系统日历账户**，因此「赛程改期 → 系统日历事件被重写」这一段仍未在设备上验证
  （`integration_test/calendar_lifecycle_native_test.dart` 这类原生用例在本机会因「设备上没有可写的系统日历」而 fail）；
  PPT 第 6、7 页口径仍保持「尚未接入生产流程」。


### D-040 「赛段」→「赛事环节」口径统一、APK 重建与并发审查（2026-12-08 09:3x）

- 授权（问卷四项拍板）：(a) **仅重建 APK，交付包与归档不动**；(b) 真实 keystore **保留在本机**；
  (c) 口径统一**纳入本轮**、全部改动；(d) 多订阅规则三条**照此执行**（批次 B 前置条件已满足）。
- 口径统一（D 盘，36 处）：`lib/` **22 处**（`lib/pages/**` 20 处、`lib/domain/calendar.dart` 1 处、
  `lib/data/demo_data.dart` 1 处）、`test/` **13 处**（均为测试标题）、`integration_test/` **1 处**，
  全部改为「赛事环节」；复扫 `lib/` `test/` `integration_test/` 剩余「赛段」= **0**。
  - **一处按语义处理**：`lib/data/demo_data.dart` 的无线电示例译文「赛车在最后一个赛段滑动得很厉害。」
    对应英文 “The car is sliding a lot in the final sector.”（**赛道分段**），故改为「赛车在最后一个分段滑动得很厉害。」，
    **不**改为「赛事环节」，以免与赛事语义混淆。
  - **PPT 侧无需改动**：`ApexRadio_Readability_Optimized_V1.pptx` 内部 slide XML 实测「赛段」**0 处**、
    「赛事环节」**6 处**，PPT 早已是「赛事环节」；本轮改完 APP 后，**APP 与 PPT 口径已一致**。
- APK 重建（按拍板「仅重建 APK」执行）：`gradlew :app:assembleDebug "-Pkotlin.incremental=false" --no-daemon --offline`
  → **BUILD SUCCESSFUL**；产物 `<项目根目录>\build\app\outputs\flutter-apk\app-debug.apk`
  （与 `outputs\apk\debug\app-debug.apk` 逐字节一致）
  **254,242,200 B / `8EB4D1E70E88119615B32FF9A1B92C32AEBA09806EE359772989A402C4CA8EDC`**（09:28:55）。
  该产物同时包含：D-036／D-038 的两轮 Kotlin 修复、本轮口径统一的 Dart 改动、以及并发会话 D-037 的 `lib/pages` 生产接入改动。
- **并发审查**（对侧边栏会话 D-037／D-039 的逐项核对结论）：
  1. **无冲突**：D-037 的关键符号在本轮批量替换后**全部健在** —— `main_shell.dart` 的 `scheduleSyncFingerprint`／
     `syncScheduleForProduction`／`ScheduleSyncOutcome`，`calendar_page.dart` 的 `_checkScheduleChanges`／
     `calendar-check-schedule`／`autoSyncError`／`_describeSync`，`schedule_page.dart` 的 `calendarService` 透传，
     `test/calendar_production_wiring_test.dart` 与 `integration_test/calendar_production_wiring_e2e_test.dart` 亦在。
     本轮批量替换**只用精确字符串定点替换**，未覆盖其任何改动。
  2. **一处哈希失配（已如实登记，不改写历史）**：D-039 记录的 APK `254,241,556 B / 8D766BB0…`（09:21:49）
     **已被本轮 09:28 的重建取代**，磁盘现值为 `254,242,200 B / 8EB4D1E7…`。
     D-039 条目按「历史不改写」原则原样保留，**以本条为准**。
  3. **复核包副本过期（已修）**：侧边栏 09:26:23 更新了 `patches/pending_calendar_page_production_wiring.md`，
     而 `REVIEW_2026_12_07_PHASE1/` 内的副本仍是 09:00:49 的旧版；已用 `_rebuild_phase1_v6.py` 重新同步
     （该复核包本就按 D 盘文档重建，与交付包 `source/` 的快照语义不同）。
  4. **侧边栏的设备级证据（D-039）**：新增 `integration_test/calendar_production_wiring_e2e_test.dart`，
     在 Android 16（API 36.1）x86_64 模拟器上跑真实生产路径（真实 `ApexRadioApp` → 真实 `MainShell` →
     用户在赛程页刷新 → 内容指纹判重 → `syncScheduleForProduction` → 真实 `CalendarService` → 真实 MethodChannel → 真实 AlarmManager），
     实测 **1/1 通过**，`E2E_SYNC_NOTE=新增 0，变更 3，待核实 0，提醒重排 3`；该文件在本轮磁盘上存在且未被本轮改动。
     **本会话未复跑该设备测试**，此为侧边栏会话的实测记录。
  5. **交付包内 APK 仍是旧件**（`254,227,776 B / 6DB8BA87…`）：按拍板「交付包与归档不动」+ D-031 快照语义未追平，
     故 v6 归档 `EE2F91C5…` 与四份清单保持不变；交付包 `source/test/*.dart` 快照内仍含「赛段」（9 处），属打包时点快照，非缺陷。
- 边界：未修改 `lib/data` 的**业务逻辑**与数据库表结构（`lib/data/demo_data.dart` 仅改示例译文措辞）；
  未改 Kotlin（除已授权的 D-036／D-038）；未覆盖任何既有 ZIP／PPTX／PDF；未执行 Git 写操作；未生成真实签名密钥；
  keystore 按拍板保留在本机（仓库外、已 Git ignore）。

### D-041：Dart 侧过期分支取消已排期闹钟（2026-12-08 09:57–10:04）

- 授权：用户本轮末项授权「修 Dart 侧过期分支不取消已排期闹钟的缺口」，范围限定为**只做 cancel 语义补齐**，
  **不改 Dart 的 failed/expired 状态映射**。
- **实测修正了先前登记的定位（按事实登记，不改写历史条目）**：D-038 / D-040 的遗留项称缺口在
  「批量路径 `scheduleReminders()` 与 `_reconcileReminders()` 的过期分支只更新数据库记录、不调用
  `gateway.cancelReminders()`（仅 `_reconcileWithIncoming()` 调用）」。实读 `<项目根目录>\lib\data\calendar_service.dart`
  （1642 行）后确认两点：
  1. **代码中不存在 `_reconcileWithIncoming()` 这一方法**（该名称出自遗留项描述，不是真实符号）；
  2. **`_reconcileReminders()`（L1192 起）原本就有** `gateway.cancelReminders([reminderId])`（L1244，
     带 `CalendarPlatformException` 捕获）——它**不是**缺口。
  **真正缺 cancel 的是另外两条路径**：批量路径 `scheduleReminders()`（L1007-1023）与
  `reschedulePendingReminders()`（L1116-1125）。其中 `reschedulePendingReminders()` 风险最高：
  它取的是 `store.reminders(state: scheduled)`，每条记录在平台上都有一个**已武装**的闹钟，
  触发时刻已过时若不取消，平台会立即补发一条过期提醒。
- **修复内容**（`lib/data/calendar_service.dart`，1 个新增方法 + 3 处调用）：
  1. 新增 `CalendarService._cancelExpiredAlarm(String reminderId, {ReminderRecord? record})`：
     只在该 id 确有待取消的**已排期**提醒时（`record != null && record.state == ReminderState.scheduled`）
     才调用 `gateway.cancelReminders([reminderId])`；平台拒绝时捕获 `CalendarPlatformException`，
     记录仍报 expired，下次同步重试（沿用 `_reconcileReminders()` 的既有语义）。
  2. 批量 `scheduleReminders()` 过期分支：**先读旧记录、再取消、最后 upsert**——upsert 会把状态改成
     expired，之后再读就看不到 scheduled，守卫会误判为「无需取消」，故顺序不可颠倒。
  3. `reschedulePendingReminders()` 过期分支：传入已知的 record 直接取消（该路径的记录按定义即 scheduled）。
  4. `_reconcileReminders()` 过期分支：改为调用同一共用方法，**语义不变**（原本已有 cancel，仅做去重）。
- **更正（2026-12-08 11:27–11:38，见 D-042／§9.15）**：上句「平台拒绝时捕获 `CalendarPlatformException`，记录仍报 expired，下次同步重试」**与实现不符**——平台拒绝后记录被写为 `expired`，而取消守卫只对 `scheduled` 状态的记录生效，故下一轮同步**不会自动重试**，闹钟可能继续留在平台上。原文按历史不改写原则保留，**以 D-042 为准**。
- **未改动（如实说明）**：**Dart 的 failed/expired 状态映射未改**——若触发时刻恰好在 Dart 计算 `now` 之后、
  平台调用之前越过，平台层会拒绝该请求，而 Dart 侧仍把 `success=false` 映射为 `ReminderState.failed`
  （而非 `expired`）。这属于用户明确划在本轮之外的语义差异，**仍登记为遗留**。另 `reschedulePendingReminders()` 的过期分支沿用 `record.copyWith(...)`，会保留旧 `scheduleId`，而另两条过期分支写 `scheduleId: null`——本轮按授权只补 cancel 语义，未改该映射；
- **测试（已实际测试）**：
  - **新增** `test/calendar_reminder_expiry_cancel_test.dart`（**6 例**）：批量路径已排期→过期会取消；
    无已排期记录时**不**请求取消；已 failed／已 expired 的记录**不**重复取消；平台拒绝取消时记录仍标记 expired；
    重排路径过期会取消；未来时间的提醒不被取消而是被重新安排。
  - **修改** `test/support/fake_calendar_platform.dart`：新增 `failCancelReminders` 失败注入
    （既有替身只会成功，无法断言异常分支）。
  - `flutter analyze` → **No issues found!**（22.1s）；`flutter test` → **+237: All tests passed!**
    （231 → 237，本轮净增 6）。
  - 日历与提醒专项（文件名含 calendar 或 reminder 的 **10** 个测试文件）实测 **95 例**通过。
  - Kotlin 单测复跑（本轮未改 Kotlin）：`:app:testDebugUnitTest --rerun` → **16 tests / 0 skipped / 0 failures / 0 errors**
    （证据 `build/app/test-results/testDebugUnitTest/TEST-dev.apexradio.apex_radio.ReminderRebuildPolicyTest.xml`，10:04:12）。
- **APK 重建**：`gradlew :app:assembleDebug "-Pkotlin.incremental=false" --no-daemon --offline` → **BUILD SUCCESSFUL**（30s）；
  产物 `<项目根目录>\build\app\outputs\flutter-apk\app-debug.apk`（与 `outputs\apk\debug\app-debug.apk` 逐字节一致）
  **254,239,684 B / `D01753C2371C03D5E61B58FE28D693788E7E4816DF8C3B56B7FAE9074F86E779`**（10:02:16）。
  该产物包含：D-036／D-038 的两轮 Kotlin 修复、D-040 的口径统一、D-037 的 `lib/pages` 生产接入、
  以及本轮 Dart 过期分支 cancel 补齐。
  **D-040 记录的 `8EB4D1E7…` 已被本轮取代**（10:02:16）；D-040 条目按「历史不改写」原则原样保留，**以本条为准**。
- **边界**：未改数据库表结构；未改 Kotlin；未改 `lib/pages/**`；未覆盖任何既有 ZIP／PPTX／PDF；
  未执行 Git 写操作；未生成真实签名密钥；keystore 按拍板保留在本机；
  **交付包 `DELIVERY_2026_12_07/` 与 v6 归档未改动**（交付包内 APK 仍是 `6DB8BA87…` 旧件；
  `source/` 快照按 D-031 语义不追平 D 盘）。
  实测交付包 `source/` 快照与 D 盘的分叉为 **9 个文件**（`DECISIONS.md`、`PROJECT_STATE.md`、`SESSION_HANDOFF.md`、
  `docs/API_CONTRACT.md`、`docs/INSTALLATION.md`、`lib/data/calendar_service.dart`、
  `test/calendar_reminder_ownership_test.dart`、`test/calendar_schedule_resync_test.dart`、`test/calendar_service_test.dart`），
  其中 3 个 test 文件的差异**仅为**「赛段」→「赛事环节」的测试标题改动。

### D-042：过期分支 cancel 语义复核修正（2026-12-08 11:27–11:38）

- 起因：上一轮（D-041／阶段报告 §9.14／终审报告 §8.9）交付后复核，发现三处需要更正的问题。本条为**更正登记**，**不改写 D-041 原文**，只在其后追加更正说明。
- **更正一（表述与实现不符，最重要）**：D-041 与 §9.14／§8.9 均写「平台拒绝时捕获 `CalendarPlatformException`，记录仍报 expired，下次同步重试」。实读代码确认该表述**不成立**：
  1. 平台拒绝后，记录仍被 upsert 为 `expired`；
  2. 三条过期路径的取消守卫都只对 `state == scheduled` 的记录发起取消（`_cancelExpiredAlarm` 首行即判 `state != scheduled` 直接返回），`expired` 记录在下一轮同步**不会**再进入取消分支；
  3. 因此正确结论是：**平台拒绝后不会自动重试，闹钟可能继续留在平台上**（Android 对过去时刻的闹钟会立即补发一条过期提醒）。
  已把 `lib/data/calendar_service.dart` 的注释改为如实表述，并**新增第 7 例单测**把该行为钉住（`test/calendar_reminder_expiry_cancel_test.dart`：「平台拒绝取消后后续同步不会再次尝试取消」）。
  边界说明：**失败的仍然是 cancel 语义，不是状态映射**——状态映射（平台拒绝 → Dart 记 `failed` 而非 `expired`）本轮按授权未改；「拒绝后自动重试」需要改状态映射或引入单独的待取消标记，属另议事项，本轮**未**实施，已在验收标准与终审报告登记为已知限制。
- **更正二（错别字）**：`PHASE1_ACCEPTANCE_CRITERIA.md`、`docs/API_CONTRACT.md`、终审报告 §8.5 共 4 处「闹钣」改为「闹钟」。
- **更正三（占位时间）**：D-041／§9.14／§8.9 标题与验收标准中的「10:0x」占位时间改为实测时刻（第十轮工作区间 2026-12-08 09:57–10:04）。
- **本轮实测（已实际测试）**：
  - `flutter analyze` → **No issues found! (ran in 12.1s)**（11:35:22–11:35:38）；
  - `flutter test` → **00:09 +238: All tests passed!**（11:35:38–11:35:57；第十轮为 237，本轮因新增第 7 例净增 1）；
  - 日历与提醒专项（`test/` 下文件名含 calendar 或 reminder 的 **10** 个测试文件）实测 **96 例**通过（第十轮为 95）；
  - Kotlin 纯 JVM 单测复跑：**16 tests / 0 skipped / 0 failures / 0 errors**（11:31:38；证据 `build/app/test-results/testDebugUnitTest/TEST-dev.apexradio.apex_radio.ReminderRebuildPolicyTest.xml`）。
- **APK 重建**：`gradlew :app:assembleDebug "-Pkotlin.incremental=false" --no-daemon --offline` → BUILD SUCCESSFUL；产物 `build/app/outputs/flutter-apk/app-debug.apk`（与 `outputs/apk/debug/app-debug.apk` 逐字节一致）**254,239,359 B / `C0161FE3141EE24364487C9E1C91790327504D0D7C24DD389A7B82091EBE3FDF`**（11:37:42）。**D-041 记录的 `D01753C2…` 已被本轮取代**（注释改动使产物哈希变化），D-041 条目按历史不改写原则原样保留，**以本条为准**。
- **本轮实际修改的文件**：`lib/data/calendar_service.dart`（**仅注释**，60,465 → 60,619 B / `EA4BE26F87473606BF5479E65902E959D55D8F927840225ADC24C0E20EF7F5FE`）、`test/calendar_reminder_expiry_cancel_test.dart`（新增第 7 例，6,966 B / `697D2639C1753EF999E327636ED116843340DB377DB4C8B860274747F9863714`）、本决策日志与四份文档。
- **边界**：未改业务逻辑与状态映射；未改数据库表结构；未改 Kotlin；未改 `lib/pages/**`；未覆盖任何既有 ZIP／PPTX／PDF；未执行 Git 写操作；未生成真实签名密钥；**交付包 `DELIVERY_2026_12_07/` 与 v6 归档仍未改动**（交付包内 APK 仍为 `6DB8BA87…` 旧件；`source/` 快照按 D-031 语义不追平 D 盘）。
### D-043：PPT 侧口径同步（赛程变更后的提醒重排已接入生产流程）与 v7 归档（2026-12-08）

- 起因：用户核查 PPT 后指出「ppt 呢，内容形式是否更新修复了」。实测确认 **PPT 形式早已修好**（`_geocheck.py` → `TOTAL ISSUES: 0`；8 页共 250 个可编辑文本框 / 120 形状 / 23 图片对象，1920×1080，PPTX 完全可编辑；PDF 逐页 PNG 与交付副本 8/8 哈希相同），但**内容仍是 2026-12-07 22:31 的第五轮状态**，存在 3 处被 D-037／D-039 推翻的实质失准。
- **用户拍板（ask_user）**：① PPT 本轮**只修口径并重导出 PDF／PNG**，数字保持 **217／75**，顺带把 P6「Kotlin 原生模块文件（5 个）」改为 6 个；② 交付包与归档**一并刷新并另存 v7 归档**，v6 原样保留。
- **改动落在生成脚本上**（未直接编辑 PPTX，保证可复现）：
  - `Readability_Optimized_V1/build_scripts/pages_r3.py`：P6「Kotlin 原生模块文件（5 个）」→（6 个），`files` 列表新增 `ReminderRebuildPolicy.kt`（D-036 的纯决策层，目录现有 6 个 .kt）；P6 工程边界通栏改为「赛程差异比对、日历更新与提醒触发时间重算已接入赛程页与启动流程，模拟器端到端验证通过；开机恢复是独立路径。」
  - `Readability_Optimized_V1/build_scripts/pages_r4.py`：P7「当前限制」第三张卡正文改为「已接入赛程页与启动流程并通过端到端验证；取消被平台拒绝时闹钟可能残留」
  - `Readability_Optimized_V1/build_scripts/build_ro.py`：`NOTES_FIX[6]`／`NOTES_FIX[7]` 共 6 处备注定点替换。
- **一处如实登记（重要）**：上一版 `NOTES_FIX[6]` 中「- 「赛程变更后的提醒重排尚未接入生产流程」要主动说，不要等老师问。」这条替换串**漏了基线里的粗体标记 `**`**（基线原文为 `- **「赛程变更后的提醒重排尚未接入生产流程」要主动说**，不要等老师问。`），导致 `str.replace` **静默失效**、备注一直保留着被推翻的说法且**无任何报错**。本轮改为可命中的串，并补做**替换命中断言**：逐条检查 `NOTES_FIX` 的 old 串是否真在 `PPT_FINAL_SPEECH.md` 中出现（实测 6 处告警全部是链式替换的前序产物，其余全部命中）。
- **本轮实测（已实际测试）**：
  - 重建 PPTX → **13,097,182 B / `48F128328EB121706515DF70748ACAC9CE42F0D5C23C68A27F117AA46DA28327`**（251 个文本对象，较上一版 +1）。
  - PowerPoint COM 重导出 PDF → **4,483,359 B / `A5AB71097B069FCE9F97261576805E9ADBE817A11B55CCAECD1CD52EE4B9404C`**；8 页 PNG 1920×1080；`_geocheck.py` → **TOTAL ISSUES: 0**；预览图 9 张、对比图 9 张已重新生成。
  - **逐页等价性**：8 页 PNG 中仅 **P06／P07** 变化，其余 6 页（P01–P05、P08）与上一版**逐字节完全相同**（SHA-256 比对 6/6 一致）。
  - 回读新 PPTX 的 `slide6/7.xml` 与 `notesSlide6/7.xml` 文本层：3 处页面改动 + 6 处备注改动**全部到位**；P7 数据卡保持 217／75。
  - 交付包有效清单 **42 条 / PPT 目录有效清单 77 条**，各 **0 不一致、0 孤儿文件**；**v7 归档 43 条目、`testzip()` 通过、包内清单 42/42 自校验、与交付目录逐文件零差异**；**v6 哈希未变**（`EE2F91C5…`）。
- **P7 第三张卡的残余限制如实写明**：正文含「取消被平台拒绝时闹钟可能残留」，对应 D-042 更正后的已知限制（平台拒绝取消后记录被写为 `expired`，取消守卫只对 `scheduled` 生效，故不会自动重试）。该子句是在原授权「改为已接入口径」范围内为避免与「当前限制」小节自相矛盾而补充，登记在此以便复核。
- **边界**：未改 D 盘任何 Dart／Kotlin 代码；未重建 APK；未改交付包 `source/` 与 `apk/`（按 D-031 快照语义，P7 数据卡保持 217／75，交付包内部仍自洽）；未覆盖 v1～v6 任一归档；未改写 `Static_Version_V2_1/` 备注基线；未执行 Git 写操作；未生成真实签名密钥。
- **决策日志**：本条。

### D-044：订阅重复添加防护、订阅结果反馈与已结束赛事拦截（2026-12-08 13:40-14:40）

- **起因（用户原话）**：「用户在把整个赛季加入日历后要做一下预防，现在的app及时全部赛季加入日历了仍然可以重复多次去添加而且添加没有任何反馈和提示，根本不知道是否真的加入了日历，而且大奖赛都结束还要加入日历干啥」。拆成三个缺陷：① 同一范围可重复添加、无防护；② 添加后没有任何反馈，不知道是否真的写入；③ 已结束的赛事仍可加入日历。
- **授权**：本轮会话中 `<项目根目录>\lib\pages/**` 的 deny 规则已被解除（用户批准），并明确授权修改核心日历业务逻辑 `lib/data/calendar_service.dart`。用户同时拍板本轮四项：P7 残余子句保留、交付包**现在追平** source/ 与 APK、出真机验证清单、`build_ro.py` **现在加**命中断言。
- **改动一：服务层（`lib/data/calendar_service.dart`）**
  - `SubscriptionOutcome` 新增 4 个字段：`wasExisting`、`skippedPastTitles`、`failedCalendarTitles`、`failedReminderTitles`。
  - 新增异常 `SubscriptionScopeFinishedException`（含 `scopeLabel` / `skippedTitles`），toString 为「所选范围的赛事环节都已开始或已结束，无需订阅。」
  - `subscribe()`：**在 `upsertSubscription` 之前**构建 snapshots 并按 `_now()` 过滤已开始的环节；全空则抛 `SubscriptionScopeFinishedException`，**不留空订阅记录**。
  - `_scopeSnapshots()` 改为返回 record `({List<SessionSnapshot> kept, List<SessionSnapshot> skipped})`。
  - `_outcomeMessage()` 改为用户口径，并**补上 `calendar.failed` / `reminders.failed` 的计数与赛事环节名**（原实现完全没有汇报 failed，全失败时看起来像成功）。
  - 新增公开 API：`activeSubscriptionIds({required String season})`、`subscriptionIdFor({scope, season, race, session})`、静态 `_scopeLabel(scope, race, session)`。
  - `wasExisting` 语义：`existing != null && existing.cancelledAtMillis == null`（**已取消的不算已有订阅**）。
- **改动二：页面层（`lib/pages/calendar_subscribe_sheet.dart`、`lib/pages/calendar_page.dart`）**
  - 订阅面板新增 `_activeSubscriptionIds` 状态 + `_loadActiveSubscriptions()` + `_isSubscribed()` + `_scopeTile()`；`_buildScope()` 改用 `_scopeTile`，**已订阅范围显示「已订阅」徽标、不可点**，副标题「已订阅：如需修改请到「管理订阅」页。」；`_ChoiceTile` 的 `onTap` 改为可空 + 新增 `badge` 字段 + 锁定图标。
  - `calendar_page.dart` 的 `_openFlow` 增加 `SubscriptionScopeFinishedException` 分支；新增 `_showSubscribeResult()`（弹「订阅结果」对话框，明说系统日历写入数／新增更新／跳过／冲突／失败点名、本地提醒安排数／过期数／失败点名、已跳过已开始或已结束的环节数，按钮「知道了」+「管理订阅」）与 `_showFinishedScopeDialog()`（「无需订阅」对话框）。
- **拦截位置的设计决定（重要）**：重复订阅的拦截放在「**服务层提供判定 + 页面层执行阻断**」，`subscribe()` 本身**保持幂等/可重试**——既有 3 个用例依赖「失败项可重试」「权限恢复后可再次写入」。因此**未采用服务层硬抛异常**，以免打断既有恢复链路；服务层抛异常的只有「范围全部已结束」这一种全新语义。
- **已结束赛事的处理口径**：`syncSchedule` 走 `buildSnapshots`，**不受影响**；「过期提醒」路径仍由赛程同步与开机重排产生，本轮过滤只作用于**订阅入口**。
- **测试（已实际测试）**
  - 新增 `test/calendar_subscription_guard_test.dart`（**7 例**）：已订阅编号可查、再次订阅标记为更新、取消后不再算已订阅、已开始的环节不写入日历也不排提醒、全范围已结束拒绝订阅且不留空订阅、已结束单场赛事被拒、日历写入失败点名失败环节。
  - 既有 `test/calendar_service_test.dart` 的「已过期赛事不会再次提醒」**按新口径改写**：改为 expect 抛 `SubscriptionScopeFinishedException` + `platform.scheduled` 为空 + `store.reminders()` 为空，并在注释中说明「过期提醒」路径仍由赛程同步与开机重排产生（**保留其保护意图，不删用例**）。
  - `flutter analyze` → **No issues found!**（11.6s）；`flutter test` → **00:08 +245: All tests passed!**（238 → 245，净增 7）。
  - 日历与提醒专项（`test/` 下文件名含 calendar 或 reminder 的 **11** 个文件）→ **103 例**通过。
- **APK 重建**：`gradlew :app:assembleDebug "-Pkotlin.incremental=false" --no-daemon --offline` → BUILD SUCCESSFUL（31s）；产物 **254,250,828 B / `3214F002ECD88DFDCBF093F3B0C3039FF5586FB9E4C3854AC5BA66DF6440AE02`**（2026-12-08 14:36:33），**已含本轮新代码**。
- **集成用例口径的查实（本轮实测核对，重要）**：`integration_test/` 现为 **5 个文件共 10 条用例**（calendar_lifecycle_native 3、calendar_native 3、calendar_production_wiring_e2e 1、reminder_fired_native 1、reminder_native 2）。逐条核对设备执行记录后：
  - 上一轮记录「API 36 执行 8 条 + API 25 复跑 2 条」**指的是当时那 8 条**（calendar_native 3 + calendar_lifecycle_native 3 + reminder_native 2），其中 API 25 因**无可写日历账户**只复跑了 2 条；
  - 另有 **reminder_fired_native 1 条**在 Android 16（API 36）模拟器上实跑（`REVIEW_2026_12_07/REMINDER_FIRED_CARD_2026_12_07.md` 第 5 节，连续 5 次结果一致，状态 `scheduled → fired`、重复回报幂等）；
  - 另有 **calendar_production_wiring_e2e 1 条**由 D-039 在 Android 16（API 36.1）模拟器跑通（1/1 通过，`E2E_SYNC_NOTE=新增 0，变更 3，待核实 0，提醒重排 3`）。
  - 故当前可证口径为：**用例 10 条、累计执行 12 次（API 36 执行 10 条 + API 25 复跑 2 条）**，**全部在模拟器执行，无任何一条在物理真机上跑过**；且 `reminder_native_test.dart` 第二条在 2026-12-08 补强断言后**未在设备上复跑**（D-036 记录）。PPT P7 与交付文档按此口径书写，不沿用旧的「8 条 / 10 次」。
- **PPT 侧（本轮）**
  - `build_ro.py` 新增 **NOTES_FIX 命中断言**：逐条校验 old 串是否真命中基线备注（**区分链式替换**——链式产物由前序 new 生成，同样计入命中），未命中即 `sys.exit(2)` 中止构建；另加**陈旧措辞守卫**（第 6／7 页不得再出现「尚未接入生产流程」）与 `old == new` 无效替换检测。写入路径改为复用**已校验的** `prepared` 文本，保证「校验过的」与「写进 PPT 的」是同一份。
  - **负向验证已实跑**：故意把一条 old 串改成不存在的串 → 构建以退出码 1 中止并打印「NOTES_FIX 命中校验失败，构建中止。」；改回后构建正常通过。
  - `pages_r4.py` P7 数据卡由 217／75／0／8-10 改为 **245／103／0／10-12**，测试验证清单同步改为「集成用例 10 条、累计执行 12 次」「Android 16（API 36）执行 10 条」等；`NOTES_FIX[7]` 的计数替换由 217／75 改为 245／103。
  - 重建产物：PPTX **13,097,355 B / `3ED704E7A5A080CB0525FD0E0ECDE017479373A0EF0956C85CCE4F39DBDF467D`**；PDF **4,484,111 B / `84C583DD7DB25B22000B3D351AB2813EE67CA490BD4991B6A7E881D98939FBB4`**；`_geocheck.py` → **TOTAL ISSUES: 0**；8 页 PNG 与预览图／对比图已重新生成。
  - **逐页等价性**：与上一版（v7 对应件）91 个 OOXML 条目中 **89 个逐字节一致**，唯一差异为 `ppt/slides/slide7.xml` 与 `ppt/notesSlides/notesSlide7.xml`——**只有第 7 页变化**。
- **交付包（本轮追平）**：`source/` 快照刷新（含本轮新代码、新测试、新文档与新 DECISIONS）、`apk/` 换入新 APK `3214F002…`、PPT 副本同步为上述新件、两份文档改「第八轮」、两份清单重算，并**另打** `ApexRadio_DELIVERY_2026_12_07_v8.zip`（v1～v7 一律不覆盖）。详见 `PHASE1_BASELINE_FIX_REPORT.md` §9.17。
- **边界**：未改数据库表结构；未改 Kotlin；未做 Git 写操作；未生成真实签名密钥；未覆盖原始 PPTX／V2.1 基准／v1～v7 任一归档；`Static_Version_V2_1/PPT_FINAL_SPEECH.md` 基线未改写；**物理真机仍未验证**（本轮出清单，由用户在自己的手机上逐条执行）。
- **决策日志**：本条。

### D-045：补齐巴林赛道轮廓资产与 2027 赛季巴林站点位映射（2026-12-08 21:55-22:40）

- **起因**：实机发现切到「下赛季」后，首页大奖赛周末卡片与赛程页分站卡片的赛道轮廓位置显示「赛道轮廓暂不可用」占位文案。
- **根因（两层）**：
  1. **资产缺失**：`assets/circuits/` 只有 23 个赛道 json，没有 `bahrain.json`；
  2. **映射缺失**：`lib/data/f1official/official_circuit_map.dart` 的 `officialCircuitId('bahrain', {track})` 在 track 不含 `kuala lumpur` 时返回**空串**（2027 赛季在巴林举办，与 2026 赛季改在雪邦举办的特殊分支混在一起，无法区分）。
  → `CircuitOutline._load()` 先查 `circuitFactsFor(circuitId)`，查不到直接返回空列表，于是落到占位文案。
- **改动落在四处**：
  - `assets/circuits/bahrain.json`：**新增**，与上游 `bacinger/f1-circuits` 仓库 commit `fda4a2f74728fa033c81ba8d3b628966a4a095d2` 的 `circuits/bh-2002.geojson` **逐字节一致**（2,918 B / SHA-256 `6BAC0F8F1F870FAEDB0CDA06F04F6DE3E98445D5B27F32C351BDDDAE105C3864`）。**口径已抽样验证**：同目录既有的 `sepang.json` 与上游 `my-1999.geojson` 同样逐字节一致（3,174 B、哈希相同），且 `sources.json` 登记的 sha256 就是上游原文件字节的 sha256，故巴林条目照同一口径登记。
  - `assets/circuits/sources.json`：**新增** `bahrain` 条目（source URL 与 sha256 与既有条目同格式），既有 23 条一字未改。
  - `lib/data/f1official/official_circuit_map.dart`：bahrain 分支改为 track 含 `kuala lumpur` 仍返回 `sepang`，**否则返回 `bahrain`**（2026 赛季的雪邦特例不回归）。
  - `lib/data/circuit_catalog.dart`：**新增** `'bahrain'` 赛道事实（lengthKm 5.412 / laps 57 / raceDistanceKm 308.238 / officialUrl `/en/racing/2027/bahrain`），并在注释里登记取值口径。
  - `lib/data/circuit_images.dart`：**新增** `'bahrain'` → 2027 赛季 Sakhir 细图 URL（`HEAD` 实测 **200**）。
- **数值口径（重要，不得含糊）**：2027 赛季官方页的 `scheduledLapCount` 与 `scheduledDistance` 均为 **null**（2026-12-08 实读 `www.formula1.com/en/racing/2027/bahrain` 的页面 JSON），即官方**尚未公布** 2027 巴林站的圈数与正赛距离；因此「57 圈 / 308.238 km / 5.412 km」取自**最近一次在该赛道举行的比赛**——2025 巴林大奖赛官方页的同名字段（同站、同赛道、同一布局，`startSeason` 2011），并在代码注释中写明这一例外。**没有用长度 × 圈数推算**，与该表「正赛距离逐字照抄官方页、故意不做乘法」的口径一致。
- **测试（已实际测试）**：`test/official_circuit_map_test.dart` **新增 7 例**（bahrain→bahrain、kuala lumpur→sepang、无 track 时的默认、已知 slug 不受 track 影响、未知 slug 仍返回空串、目录事实与轮廓路径、轮廓资产可被解析且是一条足够长的 LineString）；`test/circuit_outline_test.dart` **新增 1 例**（bahrain 渲染真实轮廓，不再出现占位文案）。
- **实测结果**：`dart analyze lib test` → **No issues found!**；`flutter test` → **00:13 +322: All tests passed!**（314 → 322，净增 8，用例数只增不减）。
- **APK**：`gradlew :app:assembleDebug "-Pkotlin.incremental=false" --no-daemon --offline` → BUILD SUCCESSFUL（41s）；产物 **254,372,305 B / `E04DB1E7DF9CCA45C63D270E597DA49E0FEB7D2F45BC2FB775909E7E5C01A4CA`**；已安装到 `emulator-5554`（Pixel_10 / API 36）。
- **实机验证**：首页大奖赛周末卡片的语义标签为「真实赛道轮廓，非官方示意图 / 第1站 巴林大奖赛」；赛程页「下赛季」列表第 1 站巴林显示真实轮廓，占位文案在该站消失。
- **同时发现并如实登记（不在本轮修复范围）**：`_circuitIdsBySlug` 的键是**应用内部赛道 id**（albert_park / shanghai / suzuka …），而官方源传入的是**赛事页路径 slug**（australia / japan / china …），两者只有 `miami`、`monaco` 与本轮修好的 `bahrain` 三个 slug 恰好同名。实机滚动 2027 全季实测：仅第 1 站（巴林）、第 6 站（迈阿密）与第 8 站（蒙纳哥）显示真实轮廓，其余 21 站显示占位文案。**2026 赛季不受影响**（Jolpica 源直接给出应用内部 id）。按本轮授权边界「只修巴林，其它未登记赛道只在报告中列出」，此处仅登记，不扩大改动范围。
- **边界**：未改数据库表结构；未改 Kotlin；未改业务逻辑；未删除或改写既有 23 个赛道文件与 `sources.json` 既有条目；未执行 Git 写操作；未生成真实签名密钥；未覆盖任何既有交付物。
- **决策日志**：本条。

### D-046：物理真机验证完成（Android 真机 + 鸿蒙 4.2 真机），关闭 D-032 留下的真机缺口（2026-12-21）

- **起因**：D-032 的「限制」里写着「Release APK 仍未做真机安装与运行验证」；README 的「边界与已知限制」据此写着「未在物理真机验证，仅 Android 7.1.1 / API 25 与 Android 16 / API 36 模拟器」。**这条边界此前是真实状态，不是保守措辞**；本条记录它被实测关闭的过程。
- **实机核对范围（已实际验证）**：
  1. **安装**：Android 真机与鸿蒙 4.2 真机各一台，均能正常安装并启动，无崩溃；
  2. **启动**：冷启动正常，首页渲染与本地数据加载正常；
  3. **主要页面**：首页、赛程、积分榜、围场新闻等主流程页面在真机上均可正常打开与浏览；
  4. **离线数据**：导入本地 F1DB 后，**断网状态下仍能查询历年赛季数据**。
- **签名口径**：真机安装的是正式签名包，签名证书 `CN=Apex Radio`（证书 SHA-256 `ca465bd0cbacf9117521c5470f8cfdedc6104ec44ff1c58eed0f4d78fcf07e03`），与 `Releases v1.0.0` 附件为**同一张证书**（同一 release keystore 签出），因此真机验证与公开发布物在签名身份上一致。
- **改动落在四处**：
  - `README.md`：「未在物理真机验证」改为真机验证的准确范围；「校验与冒烟」一行补上真机口径；顺带修正「配套官网」指向的 `/wcnw/`（该路径实测 404，真实入口是根路径 `/`）。
  - `docs/verification/real-device/README.md`：**新增**，把真机验证的环境、已核对范围、未覆盖项单独成文，不与模拟器记录混在一起。
  - `DECISIONS.md`：本条。
  - 个人主页 README 与掘金文章：同步把「未在物理真机验证」改成真机验证口径。
- **刻意没做的事**：
  - `DECISIONS.md` 中 D-001 ~ D-045 既有条目里出现的「真机未验证」字样**一字未动** —— 那是各自作出决策**当时**的边界记录；回溯改写历史等于伪造证据。本条是**追加**，不是回溯。
  - 模拟器侧既有验证记录未删除、未改写。
- **边界**：iOS 仍不支持；TR 真实链路仍未完成（真实播放、音频提取、离线 ASR、音视频时间轴对齐均未实现，演示数据不能当真实识别结果）；历年赛季仍依赖本地 F1DB 库，且未做数据完整性的大规模抽查；**未逐台登记机型与系统小版本**，本次结论只覆盖「Android 与鸿蒙 4.2 两类真机」，不宣称覆盖所有厂商 ROM 的兼容性；未做长时间运行、弱网、省电模式、后台常驻等场景测试。
- **决策日志**：本条。

### D-047：真机截图入库，改为随仓库发布（2026-12-21）

- **起因**：D-046 记录了真机验证结论，但仓库里没有任何真机原图可作为可核对的证据，只能看到模拟器侧截图。
- **决策**：把 2026-12-06 拍摄的一批真机原图（18 张，1260×2720）改名归档到 `docs/screenshots/real-device/`，由 `docs/verification/real-device/README.md` 逐张索引并标明对应的核对项；主 `README.md` 增加真机截图入口。
- **为什么放 `docs/screenshots/` 而不是 `docs/verification/`**：仓库 `.gitignore` 有 `/docs/verification/**/*.jpg` 与 `/docs/verification/**/*.png`，验证目录下的图片不进版本库。真机截图需要随仓库发布供他人核对，因此沿用既有约定放进 `docs/screenshots/`（已有 `docs/screenshots/site/` 子目录先例），不动 `.gitignore`、不用 `git add -f`。
- **刻意没做的事**：不逐张标注来源设备（两台真机混拍，机型与系统小版本未登记）；不改写 D-001 ~ D-046 任何既有条目；不裁剪、不压缩原图；不把这批截图当作 v1.0.0 发布包的逐屏证据——它是较早构建拍的。
- **边界**：截图只能证明界面渲染与数据呈现，不能证明长时间运行、弱网、省电、后台常驻等场景。
- **决策日志**：本条。


### D-048：补记真机上的精确闹钟与通知系统弹窗交互验证（无截图），并同步各处口径（2026-12-21）

- **起因**：`docs/delivery/calendar-reminder-v2/04-验收报告.md` 第 4 节第 14 项记着「单元通过 / 真机未验证」，第 6 节限制 1 记着「精确闹钟与通知的系统弹窗交互未在真机人工验证」。上一轮同步真机验证口径时，这一项被当成「至今仍未验证」而原样保留 —— 用户反馈该路径**已在真机上人工核对通过**，只是**没有留存截图**，现予更正。
- **新口径**：该项在真机上人工核对通过；**证据等级为人工核对、无截图留存**，可以引用，但拿不出图供他人核对。
- **改动落在五处**：
  - `docs/verification/real-device/README.md`：已实机核对的范围新增第 5 项（精确闹钟与通知的系统弹窗交互），并注明无截图、证据等级更低；未覆盖清单保留「重启恢复、时区 / 系统时间变化后重排」的真机未执行项；截图边界补一条「权限弹窗没有截图」。
  - `docs/delivery/calendar-reminder-v2/04-验收报告.md`：**追加**「补记（2026-12-21）」，关闭第 14 项与限制 1，第 15–17 项与第 7 节仍为未验证；原有条目一字未改。
  - `docs/delivery/phase1-remediation-2026-12-07/REMINDER_PHYSICAL_DEVICE_CHECKLIST.md`：**追加**补记，说明 D 组弹窗交互已核对但未截图，勾选框不回填。
  - GitHub Release v1.0.0 说明与掘金文章：真机验证范围补上这一项，并注明无截图。
  - 简历 v1：真机验证一行补上「精确闹钟/通知系统弹窗交互」。
- **刻意没做的事**：**不回填清单勾选框**（没有截图就没有可回填的实测原文）；不改写 D-001 ~ D-047 任何既有条目；**不把「设备重启恢复 / 时区变化 / 系统时间变化后重排」一并算作已验证** —— 用户确认的只有弹窗交互这一项。
- **边界**：本条只能证明权限弹窗交互路径在真机上可用；**不能**证明通知在厂商省电策略下必然送达，也不覆盖开机自启、后台常驻与重启后恢复。
- **决策日志**：本条。
