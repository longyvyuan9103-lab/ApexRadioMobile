# Apex Radio 技术资料来源登记

查阅日期：2026-12-02 至 2026-12-03  
维护者：Kimi Work

## 1. 用途与边界

本登记表记录实际访问过的资料，以及每条资料能够支持的结论。它是技术事实的追溯入口，不是功能完成清单。

- 优先使用官方文档、官方源码仓库、官方发布页、包注册表和模型发布方资料。
- 版本、日期、Commit、许可证和适用范围必须保留原始依据；无法确认时明确标记。
- 网页可访问只证明检索能力，不证明内容适用于 Apex Radio，也不证明 POC 或部署通过。
- 对具体结论分别标记状态，禁止用单个“已研究”概括整个模块。

## 2. 状态定义

| 状态 | 含义 |
|---|---|
| `RESEARCH_PENDING` | 尚未完成所需资料检索或事实核验。 |
| `RESEARCHED` | 已查阅资料，但仍有适用性、版本、许可证或兼容性缺口。 |
| `FACTS_VERIFIED` | 指定事实已有可追溯依据；不等于实现或测试通过。 |
| `POC_PENDING` | 尚需最小概念验证。 |
| `POC_PASSED` | 指定 POC 已按记录实际通过，不代表完整功能完成。 |
| `IMPLEMENTED` | 指定实现已经存在于工程中，不自动代表测试通过。 |
| `TESTED` | 指定测试已有实际命令、结果和证据，范围以记录为准。 |

## 3. 本轮联网能力

| 能力 | 实际结果 | 边界 |
|---|---|---|
| 网页搜索 | 已实测可用 | 一次 Android AGP 定向搜索返回 `404 Not Found`，说明搜索可能暂时失败，不能把每次搜索视为必然成功。 |
| 网页与原始文本读取 | 已实测可用 | 已成功读取 Flutter/Dart 官方文档、Android Developers、pub.dev 和原始许可证文本。 |
| GitHub Release | 已实测可用 | 已读取 Flutter 3.50.0 官方标签页。 |
| pub.dev | 已实测可用 | 已读取 `material_ui` 包页；本次页面内容未显示可核验的版本号。 |
| Hugging Face 模型卡 | 已实测可用 | 已读取 `Helsinki-NLP/opus-mt-en-zh` 页面；仅证明访问能力，不代表选型、许可证复核或 Android 部署通过。 |

## 4. 已登记来源

### SR-001：Flutter 手动安装

- 技术主题：Flutter SDK 安装与验证。
- 资料名称：Install Flutter manually。
- 原始 URL：https://docs.flutter.dev/install/manual
- 发布主体：Flutter 官方。
- 版本／日期／Commit：页面反映 Flutter 3.50；示例包 `flutter_windows_3.50.0-stable.zip`；页面最后更新 2026-11-11。
- 实际查阅日期：2026-12-02。
- 许可证及原始依据：本页用于安装指导，未据此判定 SDK 许可证；SDK 许可证见 SR-005。
- 支持的结论：官方流程包含 SDK 解压、将 `bin` 加入用户 `Path`，并以 `flutter --version`、`dart --version`、`flutter doctor` 验证。
- 对应模块：Flutter 框架与开发环境。
- 核验状态：`FACTS_VERIFIED`（仅限上述安装指导）。

### SR-002：Flutter Android 平台配置

- 技术主题：Android SDK、工具与设备配置。
- 资料名称：Set up Android development for Flutter。
- 原始 URL：https://docs.flutter.dev/platform-integration/android/setup
- 发布主体：Flutter 官方。
- 版本／日期／Commit：页面反映 Flutter 3.50；最后更新 2026-11-03。
- 实际查阅日期：2026-12-02。
- 许可证及原始依据：本页用于环境配置，未据此判定 SDK 许可证；SDK 许可证见 SR-005。
- 支持的结论：当前说明要求 API 36，并列出 Build-Tools、Command-line Tools、Emulator、Platform-Tools、CMake、NDK（Side by side）及许可、设备检查步骤。
- 对应模块：Flutter Android 工具链。
- 核验状态：`FACTS_VERIFIED`（仅限文档所述配置要求）。

### SR-003：Flutter 3.50.0 官方 Release

- 技术主题：Flutter 版本与修订。
- 资料名称：Flutter 3.50.0 Release。
- 原始 URL：https://github.com/flutter/flutter/releases/tag/3.50.0
- 发布主体：Flutter 官方 GitHub 仓库。
- 版本／日期／Commit：标签 `3.50.0`，页面提交短哈希 `ab29120`；实际 SDK 报告框架修订 `ab2912035e`。页面显示 flutteractionsbot 于 2026-11-09 16:50 标记，提交信息包含 engine.version 同步。
- 实际查阅日期：2026-12-02。
- 许可证及原始依据：Flutter SDK 为 BSD 3-Clause；原文见 SR-005。
- 支持的结论：官方存在 3.50.0 标签，且与实际安装 SDK 的版本和修订前缀一致。
- 对应模块：Flutter SDK。
- 核验状态：`FACTS_VERIFIED`。

### SR-004：Flutter Windows Release 元数据

- 技术主题：Flutter Release 元数据一致性。
- 资料名称：`releases_windows.json`。
- 原始 URL：https://storage.googleapis.com/flutter_infra_release/releases/releases_windows.json
- 发布主体：Flutter 官方发布存储。
- 版本／日期／Commit：本次读取的 `current_release.stable` 为 `924134a44c189315be2148659913dda1671cbe99`，对应 Flutter 3.44.1、Dart 3.12.1、发布日期 2026-06-01。
- 实际查阅日期：2026-12-02。
- 许可证及原始依据：元数据接口，不用于许可证判断。
- 支持的结论：该 JSON 的 `current_release` 与安装页、GitHub 3.50.0 标签和实际 SDK 不一致，不能单独用于断言当前最新版本。
- 对应模块：Flutter 版本来源治理。
- 核验状态：`FACTS_VERIFIED`（冲突事实已确认，冲突原因未确认）。

### SR-005：Flutter SDK 许可证

- 技术主题：Flutter SDK 许可证。
- 资料名称：Flutter 3.50.0 `LICENSE`。
- 原始 URL：https://raw.githubusercontent.com/flutter/flutter/3.50.0/LICENSE
- 发布主体：Flutter 官方 GitHub 仓库。
- 版本／日期／Commit：标签 `3.50.0`。
- 实际查阅日期：2026-12-02。
- 许可证及原始依据：原文署名 Flutter Authors，正文为 BSD 3-Clause 条款；以该原始文件为准。
- 支持的结论：Flutter 3.50.0 SDK 的许可证文本可按 BSD 3-Clause 识别。
- 对应模块：Flutter SDK 合规。
- 核验状态：`FACTS_VERIFIED`（不等同于全量第三方依赖法律审查）。

### SR-006：Dart 3.14 发布记录

- 技术主题：Dart 版本与发布日期。
- 资料名称：Dart Changelog。
- 原始 URL：https://dart.dev/changelog
- 发布主体：Dart 官方。
- 版本／日期／Commit：Dart 3.14，页面显示 2026-11-11 发布。
- 实际查阅日期：2026-12-02。
- 许可证及原始依据：本页用于版本记录；SDK 许可证见 SR-008。
- 支持的结论：Dart 官方 Changelog 将 3.14 列为 2026-11-11 发布，与实际 Dart 3.14.0 SDK 一致。
- 对应模块：Dart SDK。
- 核验状态：`FACTS_VERIFIED`。

### SR-007：Dart 3.14.0 标签 Changelog 原文

- 技术主题：Dart Release 元数据一致性。
- 资料名称：Dart SDK 3.14.0 标签 `CHANGELOG.md`。
- 原始 URL：https://raw.githubusercontent.com/dart-lang/sdk/3.14.0/CHANGELOG.md
- 发布主体：Dart 官方 GitHub 仓库。
- 版本／日期／Commit：标签 `3.14.0`。
- 实际查阅日期：2026-12-02。
- 许可证及原始依据：本文件用于发布记录；SDK 许可证见 SR-008。
- 支持的结论：同版本标签文件仍包含 `Released on: Unreleased`，与官方 Changelog 网页的发布状态不一致；不得据此声称 Dart 3.14 当前仍未发布。
- 对应模块：Dart 版本来源治理。
- 核验状态：`FACTS_VERIFIED`（冲突事实已确认，冲突原因未确认）。

### SR-008：Dart SDK 许可证

- 技术主题：Dart SDK 许可证。
- 资料名称：Dart SDK 3.14.0 `LICENSE`。
- 原始 URL：https://raw.githubusercontent.com/dart-lang/sdk/3.14.0/LICENSE
- 发布主体：Dart 官方 GitHub 仓库。
- 版本／日期／Commit：标签 `3.14.0`。
- 实际查阅日期：2026-12-02。
- 许可证及原始依据：原文署名 Dart project authors，正文为 BSD 3-Clause 条款；以该原始文件为准。
- 支持的结论：Dart 3.14.0 SDK 的许可证文本可按 BSD 3-Clause 识别。
- 对应模块：Dart SDK 合规。
- 核验状态：`FACTS_VERIFIED`（不等同于全量第三方依赖法律审查）。

### SR-009：Android Gradle Plugin 9.3 兼容性

- 技术主题：AGP、Gradle、Build Tools、NDK 与 JDK 版本关系。
- 资料名称：Android Gradle plugin 9.3.0 (July 2026)。
- 原始 URL：https://developer.android.com/build/releases/past-releases/agp-9-3-0-release-notes?hl=en
- 发布主体：Android Developers。
- 版本／日期／Commit：AGP 9.3 系列，页面列出 9.3.1；最后更新 2026-12-01 UTC。
- 实际查阅日期：2026-12-02。
- 许可证及原始依据：页面声明内容适用其 Content License；本登记不将该文档许可证扩展为构建工具许可证。
- 支持的结论：AGP 9.3 最高支持 API 37；Gradle 最低／默认 9.5.0；SDK Build Tools 最低／默认 36.0.0；默认 NDK 28.2.13676358；JDK 最低／默认 17。项目 AGP 9.3.1、Gradle 9.5.0、Build Tools 36.0.0、NDK 28.2.13676358 与该表一致，JDK 21.0.6 高于文档最低版本 17。
- 对应模块：Android 构建工具链。
- 核验状态：`FACTS_VERIFIED`（精确矩阵依据已补齐；项目构建通过另由 POC 证据支持）。

### SR-010：Material UI 包

- 技术主题：Flutter Material 包与迁移。
- 资料名称：`material_ui` package。
- 原始 URL：https://pub.dev/packages/material_ui
- 发布主体：pub.dev；页面标识为 Flutter 官方 Material Design 包。
- 版本／日期／Commit：本次抓取内容未显示可核验的页面版本号，因此不声称 `1.1.0` 为最新版。
- 实际查阅日期：2026-12-02。
- 许可证及原始依据：本轮未核验该包许可证原文，状态为待核验。
- 支持的结论：Material 已从 `package:flutter/material.dart` 解耦至 `material_ui`，新仓位于 `flutter/packages`；官方迁移方式包含添加包、改用 `package:material_ui/material_ui.dart`，旧第三方 Widget 可使用 `MaterialUiCompatibilityBridge`。
- 对应模块：Flutter UI。
- 核验状态：`RESEARCHED`（迁移说明已查阅；版本与许可证仍待核验）。项目使用 `material_ui: ^1.1.0` 属于已实现配置，Debug 构建和运行证据见框架验证记录。

### SR-011：Helsinki-NLP 英中模型卡访问

- 技术主题：离线翻译资料检索能力。
- 资料名称：`Helsinki-NLP/opus-mt-en-zh` 模型页。
- 原始 URL：https://huggingface.co/Helsinki-NLP/opus-mt-en-zh
- 发布主体：Hugging Face 上的 Helsinki-NLP 发布方页面。
- 版本／日期／Commit：本轮未锁定模型 Commit。
- 实际查阅日期：2026-12-02。
- 许可证及原始依据：本轮未完成许可证原文复核，不作许可证结论。
- 支持的结论：仅证明模型卡页面可访问。
- 对应模块：离线翻译前期研究。
- 核验状态：`RESEARCHED`（仅访问能力）；模型选型、格式转换、Android 推理和 POC 均为 `RESEARCH_PENDING` 或 `POC_PENDING`。

### SR-012：Jolpica F1 API 文档

- 技术主题：当前赛季赛程、积分榜和请求规范。
- 原始 URL：https://github.com/jolpica/jolpica-f1/blob/main/docs/README.md 及 `docs/endpoints/races.md`。
- 发布主体：Jolpica F1 官方项目。
- 实际查阅日期：2026-12-02。
- 支持的结论：赛程和积分榜端点、分页参数、自定义 User-Agent 要求及兼容响应结构。
- 核验状态：`FACTS_VERIFIED`；实际响应另存于 `docs/verification/real-data/`。

### SR-013：Jolpica 速率限制

- 原始 URL：https://github.com/jolpica/jolpica-f1/blob/main/docs/rate_limits.md
- 发布主体：Jolpica F1 官方项目。
- 实际查阅日期：2026-12-02。
- 支持的结论：当前未认证访问突发 4 次/秒、持续 500 次/小时，并明确未来可能变化；建议缓存和高效查询。
- 核验状态：`FACTS_VERIFIED`，不得将额度视为永久不变。

### SR-014：file_picker 使用与 Android 选择器

- 原始 URL：https://pub.dev/packages/file_picker 及 https://pub.dev/documentation/file_picker/latest/file_picker/PlatformFile-class.html
- 发布主体：pub.dev 包维护方文档。
- 版本：项目约束 `^13.3.3`，锁文件实际解析 13.4.1。
- 实际查阅日期：2026-12-02。
- 支持的结论：`pickFile`、可空长度、URI、本地路径及按需读取 API；Android 系统选择器实际运行另有模拟器证据。
- 核验状态：`FACTS_VERIFIED` 与指定导入 POC `POC_PASSED`；不代表大文件、持久授权或播放链路通过。

### SR-015：file_picker 许可证

- 原始 URL：https://raw.githubusercontent.com/miguelpruivo/flutter_file_picker/master/LICENSE
- 发布主体：file_picker 项目仓库。
- 实际查阅日期：2026-12-02。
- 支持的结论：所读取仓库许可证原文为 MIT。
- 核验状态：`RESEARCHED`；发布前仍应复核实际依赖包内许可证和全部传递依赖。

## 5. 来源冲突与处理

| 冲突 | 已观察事实 | 当前处理 | 未确认事项 |
|---|---|---|---|
| Flutter 当前版本元数据不一致 | SR-001、SR-003 和实际 SDK 指向 3.50.0；SR-004 的 `current_release.stable` 仍指向 3.44.1。 | 当前安装版本以安装页、官方标签和实际 SDK 三者一致为依据；不再用该 JSON 的 `current_release` 单独判断最新版本。 | 发布存储未同步的原因未确认，不作推断。 |
| Dart 3.14 发布状态不一致 | SR-006 显示 2026-11-11 发布；SR-007 同版本标签仍写 `Unreleased`。 | 以官方 Changelog 网页和实际 SDK 为当前发布依据，同时保留标签原文冲突。 | 标签 Changelog 未更新的原因未确认，不作推断。 |

## 6. 使用规则

1. 新研究先登记来源，再引用结论；不要先写结论后补看似相关的链接。
2. 版本、许可证和 Commit 发生变化时新增或更新对应记录，并保留查阅日期。
3. 来源之间冲突时并列记录，不静默选择符合预期的来源。
4. 官方资料核验通过后，仍需按风险执行 POC、实现和测试；状态不得跳级。
5. 其他主题按开发需要研究，不为了填满资料库阻塞工程。


### SR-016：Formula 1 官方车队、车手与赛道资料

- 原始 URL：https://www.formula1.com/en/drivers、https://www.formula1.com/en/teams，以及各车队和赛道官方详情页。
- 发布主体：Formula 1。
- 实际查阅日期：2026-12-02 至 2026-12-03。
- 支持的结论：车队资料页提供官方英文 `Full Team Name`；赛道页用于核验长度、正赛圈数和总里程；官网人物与赛车远程 URL 已建立映射。
- 许可证与边界：远程渲染不等于开放许可，素材未打包进 APK；赛道轮廓为本地非官方示意图。
- 核验状态：指定资料 `FACTS_VERIFIED`，模拟器图片显示为指定 POC `POC_PASSED`；不代表再分发法律审查完成。

### SR-017：Formula 1 官方新闻 RSS

- 原始 URL：https://www.formula1.com/en/latest/all.xml
- 发布主体：Formula 1。
- 实际查阅日期：2026-12-03。
- 实际响应：HTTP 200，`Content-Type: text/xml`；样本保存在 `docs/verification/real-data/f1-news-feed.xml`。
- 支持的结论：RSS 提供真实标题、摘要、HTTPS 原文链接和 GUID；当前样本未提供文章 `pubDate` 和 `enclosure`，应用保持缺省。
- 许可证与边界：可访问不等于全文和素材可任意再分发；权利仍归原发布方。
- 核验状态：端点与结构 `FACTS_VERIFIED`，RSS 解析器 `IMPLEMENTED` / `TESTED`；默认分页新闻已改用 SR-025 的官方列表页，RSS 不再是默认来源。

### SR-018：Autosport RSS 当前访问异常

- 原始 URL：https://www.autosport.com/rss/f1/news/
- 发布主体：Autosport；响应由 CloudFront 返回。
- 实际查阅日期：2026-12-03。
- 实际响应：HTTP 405，响应头含 `x-amzn-waf-action: captcha`；模拟器 UI XML 保存于 `f1-home-news.xml`。
- 支持的结论：原默认运行时新闻源在当前环境不可用，应展示错误并选择可核验替代源；不尝试绕过验证。
- 未确认事项：不推断该状态对所有地区、网络或未来时间均相同，也不推断服务商的数据保存或处理方式。
- 核验状态：本次异常 `FACTS_VERIFIED`；原解析器测试保留，运行时默认源已切换。


### SR-019：OpenF1 会话、练习赛与排位赛成绩

- 原始 URL：https://openf1.org/ 及 `https://api.openf1.org/v1/sessions`、`session_result`、`drivers`。
- 发布主体：OpenF1 社区项目，非 Formula 1 官方计时接口。
- 实际查阅日期：2026-12-03。
- 支持的结论：练习赛 `duration` 为最佳单圈秒数，`gap_to_leader` 为秒差，`number_of_laps` 为完成圈数；排位赛 `duration` 数组依次对应 Q1／Q2／Q3 单圈秒数。当前文档说明历史数据自 2023 年起，免费限制为 3 次/秒和 30 次/分钟，额度可能变化。
- 实测样本：卡塔尔 FP1 `session_key=11421` 返回 22 条成绩，头名最佳圈 83.217 秒；卡塔尔排位 `session_key=11424` 返回 22 条，63 号车手 Q1／Q2／Q3 为 82.557／82.079／81.695 秒。原始样本位于 `docs/verification/real-data/openf1-qatar-*.json`。
- 边界：只用于按需练习赛和排位赛成绩，不据此宣称实时、商业授权或永久可用；限流、服务条款和扩大使用前复核仍是发布事项。
- 核验状态：字段与指定样本 `FACTS_VERIFIED`，应用接入另有自动化和设备验证记录。

### SR-020：Formula 1 文章正文与元数据

- 原始 URL：官方 RSS 文章链接及其实际 HTTPS HTML 页面。
- 发布主体：Formula 1。
- 实际查阅日期：2026-12-03。
- 支持的结论：样本 JSON-LD 类型为 `NewsArticle`，含 `datePublished`、`headline`、`publisher.name` 和 `og:image`；正文使用 `typography-module_body...` 段落类。
- 样本：`docs/verification/real-data/f1-article-sample.html`；该样本标记 `isAccessibleForFree=true`，不得外推到全部文章。
- 许可证与边界：保留来源和原文链接，不宣称全文、翻译或图片获得开放再分发许可；导航、App 宣传和版权页脚必须过滤。
- 核验状态：指定样本 `FACTS_VERIFIED`，解析器 `IMPLEMENTED`；真实设备加载另记。

### SR-021：ML Kit 设备端英中翻译

- 原始 URL：https://pub.dev/packages/google_mlkit_translation 及对应 Android 文档。
- 发布主体：Google ML Kit 与 Flutter 插件维护方。
- 实际查阅日期：2026-12-03。
- 项目版本：`google_mlkit_translation 1.0.3`、`google_mlkit_commons 1.0.3`。
- 支持的结论：`OnDeviceTranslator` 支持英文到中文，`translateText()` 可按需下载模型，翻译器需要 `close()`；Android 最低 API 21。
- 设备实测：API 25 真实官方文章 10／10 段返回中文；单段失败隔离与重试由自动化覆盖。翻译前先混入中文术语会造成丢名和重复词，已改为完整英文输入、输出后恢复 F1 术语。
- 边界：官方 API 文档不证明上下文翻译质量。当前真实输出仍有不通顺机翻，通用长句质量未通过；不得将术语表、后处理或完成段数当成质量验收。失败时保留英文且不填造中文。
- 核验状态：API 与指定设备链路 `FACTS_VERIFIED` / `IMPLEMENTED` / `TESTED`；通用语义质量保持未解决，详见最终验证记录。

### SR-022：Formula 1 赛道技术数据、正赛最快圈纪录与彩色赛道图

- 原始 URL：当前 23 个分站对应的 `https://www.formula1.com/en/racing/2026/...` 官方页面及 `media.formula1.com` 素材。
- 实际查阅日期：2026-12-03；本轮于同日重新逐站抓取并复核。
- 支持的结论：23 条 `Circuit Length`、`Number of Laps`、`Race Distance` 均与本地目录逐字段一致；总里程采用官方展示值，不用长度乘圈数替换。23 条 `Fastest lap time` 记录已重新提取；它只表示官方正赛最快圈纪录，不是全场历史或排位赛纪录。22 条明确对应关系的彩色详细赛道图已登记并远程引用。
- 原始证据：`f1-circuit-facts-audit.json`（23／23 `match`）、`f1-circuit-records.json`（23／23 `ok`）、`f1-circuit-images.json`、`f1-driver-gallery-urls.json`；复核脚本 `tool/fetch_circuit_records.py` 只更新验证 JSON，不自动改写 Dart 数据。
- 来源冲突：Jolpica 将 Bahrain 标为 `sepang`，官方 Bahrain 页面当前也展示 Sepang 的长度、圈数、总里程、正赛最快圈及 `2026trackkualalumpurdetailed` 图。该映射异常按实际来源保留，不凭旧赛历常识改写；映射冲突未解决，因此该站不展示这张可能错误的官方图。
- 许可证与边界：素材不打包、不声称开放许可；网页可访问不代表长期可用。本轮一致只证明抓取时点的指定字段，不证明坐标、天气、赛历状态或未来页面永不变化。

### SR-023：Jolpica 本赛季正赛累计表现

- 原始 URL：`https://api.jolpi.ca/ergast/f1/current/results.json?limit=100`。
- 实际查阅日期：2026-12-03。
- 样本：`docs/verification/real-data/jolpica-current-results.json`。
- 支持的结论：按已发布每场正赛结果累计车手与车队出赛、完赛、未完赛、领奖台和正赛积分；车队按车人次统计，不冒充车队分站次数。
- 状态：指定映射 `IMPLEMENTED` / `TESTED`；不代表历史赛季或实时数据已接入。

### SR-024：2026 当前车队阵容与红牛体系特殊换人

- 原始 URL：https://www.formula1.com/en/teams；https://www.formula1.com/en/latest/article/red-bull-confirm-hadjar-to-miss-dutch-grand-prix-as-lawson-steps-up-and-tsunoda-returns.3D3k7oc9dUwwEBZC7upjR1；https://www.formula1.com/en/latest/article/hadjar-to-make-racing-return-with-red-bull-at-azerbaijan-gp.1ddPnUSDEze0V9MCiQ9d2U。
- 发布主体：Formula 1。
- 实际查阅日期：2026-12-03。
- 支持的结论：11 支车队当前正式车手名单按官方车队页建立 `driverId` 白名单；跨完整积分榜查找车手，避免把 Lawson 因旧积分记录挂在红牛而漏出 Racing Bulls 当前阵容。官方报道支持 Hadjar 伤缺期间 Lawson 代打红牛、Tsunoda 代打 Racing Bulls，以及 Hadjar 于阿塞拜疆站复出后的归队安排。
- 实现边界：当前正式车手与“赛季内其他参赛记录”分区展示；其他车队没有资料时不推断换人原因。积分、名次和旧车队字段仍是 Jolpica 历史快照，不被阵容筛选器改写。
- 核验状态：指定名单和特殊换人事实 `FACTS_VERIFIED`，筛选实现另有 `team_roster_test.dart` 自动化证据；未来阵容变化仍需更新白名单并重新核验。


### SR-025：Formula 1 官方新闻列表分页与车手写真

- 原始 URL：https://www.formula1.com/en/latest、https://www.formula1.com/en/latest?page=2，以及各 `https://www.formula1.com/en/drivers/...` 官方车手页。
- 发布主体：Formula 1。
- 实际查阅日期：2026-12-03。
- 支持的结论：官方列表页结构化数据提供真实文章 ID、slug、标题、摘要、发布时间、缩略图及 `link[rel=next]` 页码；第二页样本与模拟器追加文章对应。官方车手页包含可用于写真的 `w_3200` 图片，解析器过滤小新闻卡和赞助商素材。
- 原始证据：`f1-news-page-2-sample.html`、`f1-driver-antonelli-profile.html`、`device-home-page2.xml`、`device-driver.png`。
- 许可证与边界：可访问和远程渲染不等于开放许可；文章与图片不打包，保留来源链接。页面结构可能变化，解析失败必须显示错误，不生成模拟文章或写真。
- 核验状态：指定样本 `FACTS_VERIFIED`，列表分页与写真提取 `IMPLEMENTED` / `TESTED`，指定模拟器路径已有设备证据。

### SR-026：F1DB v2026.22.0 SQLite 固定发布附件

- 原始 URL：https://github.com/f1db/f1db/releases/download/v2026.22.0/f1db-sqlite.zip 及同版本 `checksums_sha256.txt`。
- 发布主体：F1DB 官方 GitHub 项目。
- 实际查阅与本机下载日期：2026-12-03。
- 持久附件：`poc/f1db/f1db-sqlite.zip` 和单独解压的 `poc/f1db/f1db.db`；上一轮临时目录已不再引用。
- 支持的结论：ZIP SHA-256 与官方校验值一致；包内仅有 `f1db.db`，解压后 74,235,904 字节；桌面 Python SQLite 以 `mode=ro` 和 `query_only=ON` 打开，完整性检查为 `ok`，31 张表可查询。指定赛季、积分、赛道和正赛样本见 `docs/verification/f1db/POC_2026-12-03.md` 及 JSON。
- 数据发现：2024 McLaren 的 `season_entrant_driver` 同时包含两名测试车手和两名正式车手，接入时必须过滤并结合轮次／实际参赛记录，不能将全部关联记录当作当前正式阵容。
- 许可证与边界：固定标签许可证另见 SR-027。桌面 POC 不证明全库准确、Flutter Asset、Android SQLite、业务映射或历年 UI 通过；完整数据库仍不进入 Assets 和源码包。
- 核验状态：固定附件与指定桌面 SQLite POC `FACTS_VERIFIED` / `POC_PASSED`；移动接入与正式采纳保持 `POC_PENDING`。

### SR-027：F1DB v2026.22.0 许可证、版本和标签

- 原始 URL：https://raw.githubusercontent.com/f1db/f1db/v2026.22.0/LICENSE、同标签 `README.md`、`CHANGELOG.md`，以及 GitHub Tags API。
- 发布主体：F1DB 官方项目；许可证为 Creative Commons Attribution 4.0 International。
- 固定版本：标签对象 `a8d9df6a37ac0a2ee7672db5e45e1068f519c07c`，Commit `4e06358bab6493eec219e9479283cced5f40c8e3`；API 返回标签未签名，不声称签名验证通过。
- 支持的结论：允许在遵守署名、许可证／免责声明引用、原始链接和修改说明等条件下分享及改编；不授权商标，不保证数据准确，也不覆盖 Formula 1 其他素材。官方版本按赛季轮次和补丁编号，当前说明对应 JSON Schema v6.5.0。
- 项目要求：应用内数据与许可入口、第三方声明、固定版本记录和裁剪／转换说明应在正式分发时实现。
- 核验状态：指定许可证与版本事实 `FACTS_VERIFIED`；完整合规验收和正式分发尚未执行。

### SR-028：sqflite 平台、Asset 复制和许可证资料

- 原始 URL：https://pub.dev/packages/sqflite；https://raw.githubusercontent.com/tekartik/sqflite/master/sqflite/doc/opening_asset_db.md；仓库 `sqflite/LICENSE`。
- 发布主体：sqflite 项目与 pub.dev。
- 实际查阅日期：2026-12-03。
- 支持的结论：Android 使用系统 SQLite，插件最低 API 19且仍受 Flutter 最低版本约束；数据库调用在后台线程执行。官方 Asset 文档说明 Android 通常先复制 Asset 到文件系统再只读打开，并提供版本化复制策略示例。仓库 LICENSE 为 BSD 2-Clause。
- 当前工程事实：`pubspec.lock` 已间接锁定 `sqflite 2.4.6`、`path 1.9.1` 等包，但 `pubspec.yaml` 未直接声明，不代表本项目 SQLite API POC 已通过。
- 核验状态：文档与指定锁文件事实 `FACTS_VERIFIED`；依赖直接采用和 Android 实测为 `POC_PENDING`。

最小移动 POC 与分发比较见 `docs/research/F1DB_MOBILE_POC.md`。
