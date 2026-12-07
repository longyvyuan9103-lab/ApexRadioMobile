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
- 结论：将 Flutter 3.50.0 stable 下载并解压到 `D:\ApexRadio\.tooling\sdk\flutter`，`.tooling/` 加入 Git 忽略；仅向当前用户 `Path` 追加一次 `D:\ApexRadio\.tooling\sdk\flutter\bin`，不修改机器级 `Path`，不执行 `flutter upgrade`。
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
    **字节已不可恢复**：已在 `ApexRadio_PPT_Project`、`D:\ApexRadio`、`C:\Users\Lenovo\Desktop`、`C:\Users\Lenovo\Downloads`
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

- 背景：本轮第三轮（PPT 计数统一 + v3 打包）进行期间，**并发会话**在 `D:\ApexRadio` 上继续推进了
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
  `D:\ApexRadio\build\app\outputs\flutter-apk\app-debug.apk` 已由并发会话重建（观测时点 21:26:50 为 254,227,776 B / `3CD32E7FD5838243...`，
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
