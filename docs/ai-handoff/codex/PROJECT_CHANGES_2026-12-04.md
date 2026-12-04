# Apex Radio 当前工作副本修改记录

日期：2026-12-04  
工作区：`E:\Apex Radio`  
原始工程：`D:\ApexRadio`，本轮未修改

## 1. 工作边界

- 原始工程在修改前被完整复制到 `_backups/source-snapshot-2026-12-04`。
- 备份排除 `.tooling`、`build`、`.dart_tool`、`.idea`、`.gradle` 等可重建缓存。
- 所有实现和验证都发生在 `E:\Apex Radio`。
- 未修改 API、Domain、数据库 Schema、正式数据契约或依赖版本。
- 未执行 Git 提交、合并或推送。

## 2. P0 视觉与交互修改

### 2.1 品牌主题

- 新增 `lib/theme/apex_theme.dart`。
- 将原红色 Material 主题统一为深海蓝背景、Racing Cyan 主强调、Racing Orange 辅助强调。
- 增加成功、警告、信息、失败等语义色。
- 统一按钮、导航、分段选择、输入、卡片边框和文本层级。
- 所有页面使用真实的系统字体，没有新增字体依赖。

### 2.2 状态与来源

- `SourceBadge` 改为中性描边标签并增加青绿来源点。
- `DemoBadge` 与警告状态使用橙色语义。
- 赛事状态、演示状态、数据来源和错误状态不再共用相同的暖色胶囊。

### 2.3 成绩表

- 修复 Q3 仍显示整场记录数的问题。
- 当前阶段明确显示阶段名、阶段条数和整场条数。
- 保留固定 192 逻辑像素车手列。
- 增加“左右滑动查看更多数据”提示和横向滚动条。
- 表格行高随系统文字缩放增长。
- 已验证 320 宽、1.4 倍字号下左右行仍然对齐。

### 2.4 分站详情

- 分站首屏增加“快速查看赛段”横向按钮。
- 可快速进入一练、二练、三练、排位、正赛或冲刺。
- 原赛道图、参数、纪录、经纬度和完整赛段列表均保留。

### 2.5 新闻

- 增加“机器翻译 · 仅供理解，英文原文为准”提示。
- 中英对照正文改为轻量中性表面，不再连续使用大面积暖色卡片。
- 发布时间明确标注为设备本地时间。

## 3. P1 页面与状态修改

### 3.1 排名页

- 车手卡由 124 逻辑像素压缩为最小 108 逻辑像素。
- 车队卡从大图上、文字下的结构改为紧凑横向结构。
- 首屏可显示第 5 名车手和第 5 支车队。
- 正式英文名允许双行，中文副标题保持次级层级。
- 已验证 320 宽和 1.4 倍字号。

### 3.2 赛程与历年

- 统一 `SegmentedButton` 选中态为青绿。
- 历年数据库完整性改为绿色确认横幅。
- 历年准备卡增加存储图标、标题和信息层级。
- 历年错误卡增加标题、图标和错误边框。

### 3.3 数据状态

- 新增 `DataStatePanel` 与 `DataStateBanner`。
- 已接入首页新闻、新闻列表、积分榜、赛程空态和页面错误态。
- 旧内容刷新失败时保留原列表，仅显示橙色提示和重试入口。
- 加载、空、错误、旧数据和离线状态使用不同语义。

## 4. 赛事视觉深化

### 4.1 页面背景

- 新增 `lib/widgets/apex_backdrop.dart`。
- 背景使用深海蓝渐变、青绿聚光、蓝色侧光和橙色底部环境光。
- 增加大面积波动方格旗、测速网格、计时刻度和赛道弧线。
- 方格旗覆盖大部分背景，但保持低透明度，避免影响正文。

### 4.2 赛车图形

- 重点赛事卡加入原创 F1 赛车水印。
- 水印包含开放式车轮、前后翼、halo、低矮车身和座舱结构。
- 水印与赛事状态颜色联动。
- 未复制 F1 TV、车队或 Formula 1 的版权图片和 Logo。

### 4.3 赛程卡

- 普通赛程卡改为比页面背景更深的独立表面。
- 卡片增加状态色边框和 4 像素状态侧轨。
- 首屏可显示约 5 张赛程卡。
- 卡片上下内边距、赛道缩略图与文字行距均已压缩。

### 4.4 赛道轮廓

- 继续使用项目内 `assets/circuits/*.json` 真实赛道轮廓数据。
- 修复旧绘制在缩略图中使用 32 像素固定留白的问题。
- 将固定 11 像素外描边改为按尺寸缩放的细线。
- 赛程缩略图主描边约 1.15–2.8 像素。
- 完整赛道图保留起点标记；缩略图不重复绘制多个起点圆点。

### 4.5 品牌启动页保持不变

- 按用户要求恢复最初的品牌启动页。
- `lib/pages/brand_splash_page.dart` 与修改前备份 SHA-256 完全一致。
- 保留最初的 1500ms 品牌停留和 300ms 淡入切换。
- 不叠加新背景、方格旗、赛车水印或页面主题特效。

### 4.6 赛程与赛段时间密度

- 赛程卡删除 `UTC±hh:mm` 偏移行。
- 普通赛程卡隐藏次要城市行，仅保留赛事名、北京时间、赛道当地时间和状态。
- 卡片上下内边距、赛道缩略图和行距继续压缩，API 25 实际首屏可显示约 6 张卡片。
- 大奖赛详情“快速查看赛段”只保留排位赛和正赛两个入口。
- 大奖赛周末阶段列表删除赛道当地时间和 UTC，只显示北京时间与成绩状态。
- 完整赛段行从多行详情改为紧凑双行，保留全部练习、排位、正赛和冲刺入口。

### 4.7 新闻实时链路检查

- 新增 `tool/check_live_news.dart`，直接使用 App 的生产新闻 Repository 请求 Formula 1 `/en/latest`。
- 实际联网返回 16 条文章和下一页游标 `2`。
- 首条为 `The state of play in F2 as title-deciding weekend awaits`，与模拟器新闻页首条一致。
- 模拟器点击联网刷新后，“最近获取”从 04:25 更新到 04:27，列表保持最新内容。
- 该更新是基于启动、下拉或按钮触发的真实网络拉取，不是 WebSocket／后台自动推送。
- 当前 Formula 1 列表元数据不再包含发布时间。
- 新闻 Repository 会以最多 4 个并发请求解析文章详情页 JSON-LD 的 `datePublished`，补齐列表发布时间并缓存结果。
- 实测首屏 16 条新闻均成功获得发布时间，最新一条为 `2026-12-03T17:33:41.744Z`。
- 首页和全部新闻列表卡片现直接显示真实发布日期与时间，不再显示“发布时间未知”。
- 不根据文章排序、URL 或抓取时间伪造发布时间。

### 4.8 首页大奖赛背景照片

- 新增 `lib/data/race_header_images.dart`。
- 从 Formula 1 官方 2026 赛事页提取对应分站头图。
- 当前 23 个分站图片 URL 均已验证，最终 23/23 返回 HTTP 200。
- 首页“大奖赛周末”重点卡以对应大奖赛照片作为背景。
- 使用左侧深色渐变遮罩保证赛事名称、双时区和状态可读。
- 图片加载失败时自动回退到原有深色赛事卡和赛车水印。
- 图片只作远程引用，继续由 Formula 1 及权利方保留图片权利。

## 5. 主要修改文件

- `analysis_options.yaml`
- `lib/app.dart`
- `lib/theme/apex_theme.dart`，新增
- `lib/data/race_header_images.dart`，新增
- `lib/pages/schedule_page.dart`
- `lib/pages/race_detail_page.dart`
- `lib/pages/session_result_page.dart`
- `lib/pages/paddock_page.dart`
- `lib/pages/archive_page.dart`
- `lib/pages/home_page.dart`
- `lib/pages/news_page.dart`
- `lib/pages/media_page.dart`
- `lib/pages/transcript_demo_page.dart`
- `lib/widgets/apex_backdrop.dart`，新增
- `lib/widgets/common.dart`
- `lib/widgets/source_badge.dart`
- `lib/widgets/data_states.dart`
- `lib/widgets/race_summary_card.dart`
- `lib/widgets/race_time.dart`
- `lib/widgets/circuit_outline.dart`
- `lib/widgets/news_cards.dart`
- `lib/widgets/driver_editorial_gallery.dart`
- `test/app_test.dart`
- `test/f1_features_test.dart`
- `test/session_result_test.dart`
- `test/race_time_test.dart`
- `test/news_article_test.dart`
- `test/news_feed_test.dart`
- `test/data_states_test.dart`，新增
- `tool/check_live_news.dart`，新增

## 6. 验证记录

### 自动化

```text
flutter analyze
No issues found!

flutter test -j 1 --timeout=30s
118/118 passed
```

新增测试覆盖：

- Q1/Q2/Q3 阶段记录数动态变化。
- 成绩表横向提示与固定车手列。
- 320 宽、1.4 倍字号表格对齐。
- 320 宽、1.4 倍字号排名卡。
- 赛程卡高度上限和真实赛道缩略图构建。
- 机器翻译提示。
- 错误面板、旧数据横幅与重试入口。

### Android 模拟器

- 设备：`ApexRadio_API_25_x64`
- Android：7.1.1 / API 25，x86_64
- 分辨率：1080 × 2400
- 安装：成功
- 冷启动：成功
- 页面切换：成功
- 本地 F1DB 复用和完整性检查：成功
- 断网后旧新闻保留和重试提示：成功
- 赛程卡删除 UTC 并提升单屏可见卡数：成功
- 分站快捷入口仅显示排位赛和正赛：成功
- 完整赛段仅显示北京时间并压缩高度：成功
- 新闻页面实际联网刷新和新鲜度时间更新：成功
- 新闻列表 16/16 条真实发布时间补齐：成功
- 首页 23/23 个官方大奖赛头图 URL 可访问：成功
- Flutter 日志：未发现应用异常

## 7. APK

- 文件：`bin/ApexRadio-0.1.0-race-photo-debug.apk`
- 大小：252,333,149 字节
- SHA-256：
  `786756319319172D619C6D93662EDDC5805FAB092AF56ACA707AAA326892D048`
- 类型：Debug APK

构建 APK、交付副本和模拟器内安装 APK 的 SHA-256 已核对一致。

## 8. 当前实机截图

- `artifacts/codex/2026-12-04/apex-splash-original2.png`
- `artifacts/codex/2026-12-04/apex-home-flag-car.png`
- `artifacts/codex/2026-12-04/apex-schedule-compact2.png`
- `artifacts/codex/2026-12-04/apex-race-detail-compact.png`
- `artifacts/codex/2026-12-04/apex-session-compact.png`
- `artifacts/codex/2026-12-04/apex-news-live.png`
- `artifacts/codex/2026-12-04/apex-news-refreshed.png`
- `artifacts/codex/2026-12-04/apex-news-dates.png`
- `artifacts/codex/2026-12-04/apex-home-race-photo2.png`
- `artifacts/codex/2026-12-04/apex-live-news-with-dates.json`
- `artifacts/codex/2026-12-04/apex-schedule-contrast.png`
- `artifacts/codex/2026-12-04/apex-p1-driver-after.png`
- `artifacts/codex/2026-12-04/apex-p1-team-after.png`
- `artifacts/codex/2026-12-04/apex-p1-archive-ready.png`
- `artifacts/codex/2026-12-04/apex-p1-data-state-error2.png`

## 9. 未完成或未验证

- 物理 Android 真机。
- 现代 Android 多版本。
- iOS。
- Release 构建和正式签名。
- 不同厂商 Launcher 和折叠屏。
- 完整 TalkBack 人工验收。
- 新闻机器翻译质量仍不代表专业翻译质量。
- F1 TV 仅作为视觉氛围参考，未使用其素材，也未声称获得其授权。

## 10. F1DB 历年排位赛

### 10.1 上游字段核对

- 固定 F1DB `v2026.22.0` 的现代排位记录类型为 `QUALIFYING_RESULT`。
- Q1／Q2／Q3 分别读取 `qualifying_q1`、`qualifying_q2`、`qualifying_q3`；圈数为 `qualifying_laps`。
- 2024 年第 24 轮实际返回 20 条排位记录，Q2 有 15 条、Q3 有 10 条。
- 未使用正赛记录生成排位成绩，也没有把空阶段补成模拟排名。

### 10.2 实现

- `F1dbArchiveMapper.qualifyingResult` 映射车手身份、车队、圈数及 Q1／Q2／Q3。
- `F1dbArchiveRepository` 现在只读支持 `race` 和 `qualifying`；练习赛、冲刺赛等仍明确失败。
- 历年分站摘要新增“查看排位赛成绩”，复用现有三阶段成绩表和固定车手列。
- 页面来源保持 `F1DB v2026.22.0`，不误标为 OpenF1 或 Jolpica。

### 10.3 验证

```text
flutter analyze
No issues found!

flutter test -j 1 --timeout=30s
121/121 passed
```

API 25 x86_64 模拟器实测：

- 2024 阿布扎比排位赛 Q1 显示 20 条。
- Q2 显示 15 条，按本阶段有效时间排序。
- Q3 显示 10 条；Norris `1:22.595`、Piastri `1:22.804`、Sainz `1:22.824`。
- 横向滑动后时间列可见，左侧车手列保持固定。
- 排位赛→分站→历年→赛程逐级返回正常。
- 清空日志后复走 Q1、Q2、Q3 和返回路径，未发现 Flutter、数据库或布局异常。

证据：

- `artifacts/codex/2026-12-04/apex-archive-qualifying-q2.png`
- `artifacts/codex/2026-12-04/apex-archive-qualifying-q3.png`
- `artifacts/codex/2026-12-04/apex-archive-qualifying-q3-times.png`

### 10.4 APK

- 文件：`deliverables/ApexRadio-0.1.0-archive-qualifying-debug.apk`
- 大小：252,331,705 字节
- SHA-256：`3D3AF5B763CFAA4B78CF9AF460CA1339437814396AEE91E4E014EF2F19943C98`
- 类型：Debug APK
- 构建产物、交付副本和模拟器内安装 APK 的 SHA-256 一致。

### 10.5 未覆盖

- 早期独立 `QUALIFYING_1_RESULT`／`QUALIFYING_2_RESULT` 赛制尚未接入。
- 冲刺排位、练习赛和冲刺赛仍未接入。
- 未执行现代 Android 多版本、物理真机、Release 或独立第三方验收。

## 11. 大奖赛照片、历年赛道资料与紧凑成绩表

### 11.1 大奖赛卡片照片

- `RaceSummaryCard` 的全部卡片现在都使用 Formula 1 官方大奖赛头图，不再只限于首页主卡。
- 首页主卡、赛程页普通卡片均保留左侧深色渐变，确保赛事名、北京时间和赛道当地时间可读。
- 图片继续远程引用 Formula 1 CDN，不打包、不重新许可；加载失败回退赛车图标。
- 23 个当前赛季头图 URL 实际逐个 HEAD 验证，23／23 返回 HTTP 200。

### 11.2 历年赛道详情

- F1DB 分站数据补充：北京时间字段、比赛日期／UTC 时刻、排位日期／UTC 时刻、赛道布局编号、地点、国家、经纬度和弯角数。
- 历年详情采用当前赛季同级的结构：官方彩色赛道图、赛事名、城市／国家、日期、时间、布局、经纬度、长度、圈数、官方总里程、弯角、正赛最快圈纪录和周末阶段入口。
- 无具体时刻时明确显示“未查询到具体时刻”，不依据日期或当前赛历推断。
- 正式赛道图仅对已核实的现代赛道展示；较早赛季未查询到对应图时明确提示，不用当前布局冒充历史布局。
- 2024 阿布扎比实测显示：比赛 `2024-12-08 13:00 UTC`、赛道当地 `12月8日 17:00`、北京 `12月8日 21:00`；排位赛 `2024-12-07 14:00 UTC`、当地 `12月7日 18:00`、北京 `12月7日 22:00`。

### 11.3 全部成绩表的车手与车队色

- 公共成绩表渲染器统一应用：车手固定列由 192 逻辑像素缩至 152。
- 车手主标识改为官方三字缩写，中文短名作为次级文本；完整姓名保留在辅助工具提示和语义信息中。
- 已核实的 2024／2025／2026 车手组合加载 Formula 1 官方赛季头像；未核实或无可用头像时使用车队色缩写占位，不找错人、不伪造肖像。
- 每一行同时使用车队色侧轨与轻微底色，车队单元格增加车队色标识；正赛、排位、练习赛共用同一表格实现。
- API 25 实测：2024 阿布扎比排位表显示真实头像、三字缩写与 Ferrari／Mercedes／Red Bull／McLaren／Alpine／Haas／Sauber 等车队色；横滑后时间列可见，固定车手列不移动。

### 11.4 必须联网验证

生产 Repository 直接联网实测，不经过本地业务缓存：

```text
Jolpica F1：2026 赛季 23 场，下一站 Abu Dhabi Grand Prix
Formula 1 新闻：16 条，下一页 2
Jolpica 正赛：2026 Qatar Grand Prix，22 条记录
```

最终安装 APK 在 API 25 模拟器点击联网刷新后显示“在线数据”，最近获取时间更新为本次刷新时间，未发现 Flutter、数据库或布局异常。证据保存在 `artifacts/codex/2026-12-04/apex-live-app-data.json`。

### 11.5 自动化与视觉证据

```text
flutter analyze
No issues found!

flutter test -j 1 --timeout=30s
125/125 passed
```

- `artifacts/codex/2026-12-04/apex-home-live-final.png`
- `artifacts/codex/2026-12-04/apex-schedule-live-photos.png`
- `artifacts/codex/2026-12-04/apex-archive-detail-full.png`
- `artifacts/codex/2026-12-04/apex-archive-detail-labels.png`
- `artifacts/codex/2026-12-04/apex-qual-compact-avatars.png`
- `artifacts/codex/2026-12-04/apex-qual-compact-times.png`
- `artifacts/codex/2026-12-04/apex-race-image-url-check.json`

### 11.6 APK

- 文件：`deliverables/ApexRadio-0.1.0-history-media-results-debug.apk`
- 大小：252,357,422 字节
- SHA-256：`CC1EEB790632A500E440D4375027E9DE2E388DB4CB76DA75A40F99548EE9F4E2`
- 类型：Debug APK
- 构建产物、交付副本和模拟器内安装 APK 的 SHA-256 一致。

### 11.7 未覆盖

- Formula 1 官方图片仅远程引用，继续由 Formula 1 及其权利方保留权利。
- 历史车手头像覆盖已核实的 2024／2025 及当前赛季组合；更早赛季的对应历史肖像尚未建立完整授权图库。
- 2018 年以前的历史赛道图未查询到对应版本时明确显示缺失，不能用现代赛道图替代。
- 未执行物理真机、现代 Android 多版本、iOS、Release、正式签名或独立第三方验收。

## 12. 全头像成绩表、紧凑首页与官方周末倒计时

### 12.1 全部车手头像

- 2024 阿布扎比排位赛全部 20 名车手现在均加载真实 Formula 1 官方图片，不再有本场缩写占位。
- 已补齐 Hülkenberg、Lawson、Tsunoda、Magnussen、Zhou、Doohan 等此前缺口。
- 2025 赛季实际参赛车手组合也已逐项建立官方图片映射。
- 2026 赛历中的全部 25 个参赛车手缩写均已建立官方图片映射，包括 Ocon、Tsunoda 和 Hirakawa。
- 头像继续使用圆形裁切，`BoxFit.cover` 优先裁切人物上半身；图片加载失败时才回退到车队色缩写。
- 2024 排位表底部实测可见 HUL、STR、LAW、TSU、ALO、ALB、ZHO、HAM、COL、DOO 全部为真实头像。

### 12.2 紧凑首页

- 首页主标题由大标题压缩为 `titleLarge`，顶部留白和区块间距缩小。
- 首页大奖赛主卡取消状态标签独占一行，缩小题图、内边距和圆角内文字行距。
- 主卡继续保留真实大奖赛照片，图片使用 `BoxFit.cover`，左侧渐变保证文字可读。

### 12.3 Formula 1 官方阶段倒计时

- 新增 `Formula1WeekendRepository`，从赛道对应的 Formula 1 官方 2026 赛事页读取 JSON-LD `subEvent`。
- 每个周末阶段同时读取官方 `startDate` 和 `endDate`：一练、二练、三练、排位、冲刺排位、冲刺和正赛。
- 倒计时每秒刷新：
  - 周末前显示距第一次练习。
  - 阶段之间显示距下一阶段。
  - 官方阶段窗口内显示“该阶段进行中”，倒计时指向阶段结束。
  - 完成后显示本周周末已结束。
- 单位支持天、小时、分钟；不足一小时时显示分钟和秒。
- 首页主卡和赛程页当前大奖赛卡片的状态同步切换：`下一站`、`进行中` 或 `已结束`；周末阶段之间也保持“进行中”。
- 当前 2026-12-04 FP2 结束后实测为“进行中”，显示“距第三次练习还有 20小时12分钟”。
- 官方原始阶段时间保存在 `artifacts/codex/2026-12-04/apex-live-app-data-weekend.json`。

### 12.4 最终验证

```text
flutter analyze
No issues found!

flutter test -j 1 --timeout=30s
134/134 passed
```

API 25 x86_64 模拟器：

- 首页状态从固定“下一站”变为实时“进行中”。
- 官方倒计时按秒显示，接口失败时显示重试，不伪造进行中。
- 320 宽与 1.4 倍字号回归通过。
- 2024 全部 20 名车手头像实机可见。
- Flutter 日志未发现阻塞异常、数据库异常或布局溢出。

### 12.5 APK

- 文件：`deliverables/ApexRadio-0.1.0-live-weekend-debug.apk`
- 大小：252,382,058 字节
- SHA-256：`3E7D3BE0B6DAEC79CEBEC96D52888B44E49B3A4EACA6C8D95C63BD7D565A895D`
- 构建产物、交付副本和模拟器内安装 APK 的 SHA-256 一致。

最终视觉证据：

- `artifacts/codex/2026-12-04/apex-home-final-live.png`
- `artifacts/codex/2026-12-04/apex-home-clock-format-final.png`
- `artifacts/codex/2026-12-04/apex-home-countdown-large.png`
- `artifacts/codex/2026-12-04/apex-home-refined-final2.png`
- `artifacts/codex/2026-12-04/apex-2024-all-avatars-top.png`
- `artifacts/codex/2026-12-04/apex-2024-all-avatars-bottom.png`

### 12.6 边界

- 可完整显示车手头像的范围为当前赛季及已逐项核实的 2024／2025 参赛组合；更早历史赛季若 F1 没有可核实的对应肖像，仍使用车队色缩写，不能找错人或伪造照片。
- Formula 1 官方赛事页只提供计划阶段窗口；“进行中”按官方开始和结束时间计算，不代表已经获得实时计时、红旗或延迟开赛的额外赛会状态接口。

### 12.7 计时器格式与实时接口核实

- 倒计时改为始终按秒变化的 `HH:MM:SS`，小时累计可超过 24；另有“天”辅助文本。
- API 25 实测同一页面间隔 2 秒取到 `19:46:06` → `19:46:01`，确认数字持续变化。
- Formula 1 官方 `livetiming.formula1.com` 静态接口实测返回 HTTP 403；官方网页脚本显示 SignalR 地址为 `https://livetiming.formula1.com/signalrcore`，但连接依赖订阅用户 `subscriptionToken` 和 JWT 校验。
- OpenF1 文档说明实时数据需要付费订阅；当前 `/v1/sessions`、`/v1/session_status` 实测返回 HTTP 401。
- 因此没有把计划时间冒充为赛会实时计时。正式实时接入必须通过受控后端代理持有订阅凭据，客户端只读取后端输出的标准化阶段状态，不能把凭据写入 APK。
- 当前已验证的公开实时链路是：Formula 1 官方赛程页提供阶段开始/结束时间，客户端每秒本地递减；新闻、赛程和成绩仍为真实联网请求。
- 倒计时卡最终采用真实大奖赛照片背景、四段大数字和天／小时／分钟／秒标签；首页大奖赛主卡高度提升至 150 逻辑像素，约为此前紧凑版本的 1.5 倍。
- 最终实机间隔 2 秒读取 `19:15:23` → `19:15:18`，确认秒级变化；卡内四段数字分别显示天、小时、分钟、秒。
- 首页大奖赛卡最终高度为 180 逻辑像素，赛事编号改为标题前缀“第23站 阿布扎比大奖赛”，赛道轮廓移除编号并扩大占用。
- 倒计时卡高度收紧到 196 逻辑像素，阶段标题与数字之间不再使用弹性空白；背景从同一 Formula 1 赛事页选取不同的 2026 训练赛照片，与主卡头图不重复，并每 5 分钟重新检查。

本工作副本和本文件是 Codex 的实现与验证记录，不自动构成正式项目决策。正式采纳内容应由 Kimi Work 核验后写入正式状态和决策文件。
