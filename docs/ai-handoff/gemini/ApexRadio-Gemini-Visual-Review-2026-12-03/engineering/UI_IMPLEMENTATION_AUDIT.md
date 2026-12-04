# 当前 UI 实现审查

依据：2026-12-03 当前源码、本包 18 张新真实截图和既有最新验证记录。本轮未修改 UI。

## 全局 Theme 与公共组件

- `lib/app.dart`：Material 3、`ColorScheme.fromSeed`，种子色 `#E10600`，暗色 surface `#15161B`；Scaffold／AppBar `#0C0D11`，底部导航 `#121318`。
- `lib/widgets/common.dart`：`ContentSurface` 最大宽 920；`SectionHeader`、`StatusPill`、`DemoBadge` 等轻量组件，不是完整设计系统。
- `lib/widgets/app_scroll_view.dart`：`ClampingScrollPhysics`、固定滚动条、240 底部分页阈值、600 后返回顶部。
- `lib/widgets/app_refresh_indicator.dart`：只累计触摸位移，刷新阈值 240 逻辑像素。
- `lib/widgets/bilingual_text.dart`：英文主文本＋较小中文副标题；未登记名称不显示猜翻中文。
- `lib/widgets/network_media.dart`：`cached_network_image`，按视图限制内存解码和磁盘缓存尺寸，失败保留图标回退。

**主要视觉缺口**：全局红／粉强调和暗红表面与既定 Racing Cyan／Orange 方向不一致。不能仅替换种子色，需审查派生表面、文字、状态和对比度。

## 页面映射与审查重点

| 页面／组件 | 真实源码 | 当前实现与审查边界 |
|---|---|---|
| 品牌页 | `lib/pages/brand_splash_page.dart` | `Image.asset` 居中，窄屏宽度 78%，否则 300；1500 ms＋300 ms 淡入；背景 `#020D13` |
| 四栏 | `lib/pages/main_shell.dart` | `IndexedStack` 保活；共享赛程、新闻、媒体和成绩仓库 |
| 首页 | `lib/pages/home_page.dart` | `CustomScrollView`＋懒构建 `SliverList`；顶部一张近期大奖赛，下方新闻；保留分页和错误卡 |
| 赛程卡 | `lib/widgets/race_summary_card.dart` | 本地轮廓、轮次、双时区、状态；featured 宽 92／高 96 图形区，普通 64／62 |
| 赛程 | `lib/pages/schedule_page.dart` | 三筛选、历史入口、列表滚动条；状态只是日期分类 |
| 当前分站 | `lib/pages/race_detail_page.dart` | 彩色远程图失败回退本地轮廓；杆位、赛季最快圈、技术参数、纪录、经纬度、赛段长页 |
| 杆位／最快圈 | `lib/widgets/race_session_highlights.dart` | 数据未开始或为空保持待发布；最快圈比较所有已发布记录 |
| 当前／历年成绩 | `lib/pages/session_result_page.dart` | 共用加载、错误、空态与表格；Q1／Q2／Q3 分段，练习与正赛列不同 |
| 固定列表格 | 同上 `_ResultsTable` | 左车手列 192；表头 40、行 64；右侧独立横滑，左列不移动；长名最多两行并省略 |
| 历年 | `lib/pages/archive_page.dart` | 主动准备、赛季下拉、冠军、分站、许可；二级分站共享 Repository；目前只有正赛 |
| 排名与详情 | `lib/pages/paddock_page.dart` | 车手卡高 124；车队赛车图高 124；详情双图 PageView 高 300；长英文名可能换行／截断 |
| 赛季表现 | `lib/widgets/season_performance_section.dart` | 用户主动加载；首列 235，其余 85–90，整表横滑，尚无固定首列 |
| 新闻卡 | `lib/widgets/news_cards.dart` `NewsCard` | 图片高 168、内边距 18、圆角 20；摘要最多 3 行；中文标题／摘要来自独立卡片翻译 |
| 新闻全文 | 同上 `NewsArticlePage` | 16:9 图片可点击；英文正文行高 1.75；逐段译文可显隐、失败可重试；完成译文以 350–2400 ms 逐字显示 |
| 全屏图片 | `lib/widgets/media_viewer.dart` | PageView＋InteractiveViewer，1–4 倍缩放；远程高清图仍有网络成本 |
| TR 工作台 | `lib/pages/media_page.dart` | 渐变导入卡、文件空态／列表、演示项目、能力状态；无真实处理任务 |
| TR 演示 | `lib/pages/transcript_demo_page.dart` | Timer／Slider 驱动 4 条静态消息；对照／原文／译文；无媒体时钟、ASR 或真实翻译 |

## 截图支持的现状问题

1. **品牌不统一**：新首页、赛程、排名和成绩页均为红／粉主题，既定品牌主强调为青绿。
2. **双语层级不完全一致**：成绩和历年页为英文主／中文副；当前分站详情顶部与赛程卡以中文主／英文次。需统一规则但不能删除双语。
3. **数据表阅读成本**：固定车手列有效；右侧车队名在窄屏仍被截断，需要横滑提示、列宽和表头规范，而非取消横滑。
4. **长英文压力**：车队正式名称和车手全名会换行或省略，需大字体、窄屏与语义策略。
5. **新闻内容质量与排版交织**：真实全文和逐段中文已显示，但标题和正文仍有机翻；列表第一篇日期未知，全文则能加载真实日期。不能用设计宣称质量解决。
6. **长页层级**：分站详情首屏包含赛道图、杆位、参数、纪录和经纬度，赛段入口在下方；可研究分组或锚点，不能删除信息。
7. **TR 真实性**：当前视觉完整但只是导入与演示；未来状态模型应先于“真实播放器”视觉定稿。

## 直接交互控制源码

为理解保活、分页、翻译和文件导入，本包有选择地包含 `ScheduleController`、`NewsController`、`NewsLocalizationController`、`MediaLibraryController` 及必要接口。这些文件用于说明交互，不表示完整数据层或架构已开放审查。

## 未实现页面

真实视频播放器、音频处理／模型管理、ASR／TR 翻译任务、历年练习／排位／冲刺、天气、实时赛会状态、设置和 iOS 页面均未实现。不要将概念图标记为这些页面的当前截图。
