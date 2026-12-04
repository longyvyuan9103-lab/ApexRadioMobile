# 当前真实功能状态

基准：2026-12-03 当前源码、既有最新验证记录和本包 18 张新截图。`VERIFIED` 只限指定模拟器和所列场景，不代表发布验收。

| 功能 | 状态 | 主要源码 | 证据与限制 |
|---|---|---|---|
| 品牌启动页 | `IMPLEMENTED + TESTED + VERIFIED` | `lib/pages/brand_splash_page.dart` | 本包冷启动截图；1500 ms 后 300 ms 淡入，动态启动未实现 |
| 四栏与页面保活 | `IMPLEMENTED + VERIFIED` | `lib/pages/main_shell.dart` | 首页／赛程／排名／TR，`IndexedStack`；非 GoRouter／Riverpod |
| 首页赛程＋新闻 | `IMPLEMENTED + TESTED + VERIFIED` | `home_page.dart`、`race_summary_card.dart`、`news_cards.dart` | 新首页截图；第一篇文章列表日期未知，中文机翻生硬 |
| 赛季赛程与筛选 | `IMPLEMENTED + TESTED + VERIFIED` | `schedule_page.dart` | 全部／待赛／已赛；日期分类不是实时赛会状态 |
| 当前分站详情 | `IMPLEMENTED + TESTED + VERIFIED` | `race_detail_page.dart` | 彩色赛道图、参数、纪录、经纬度；天气／延迟／红旗未接入 |
| 双时区 | `IMPLEMENTED + TESTED` | `widgets/race_time.dart` | IANA 时区与北京时间；天气未接入 |
| 当前练习成绩 | `IMPLEMENTED + TESTED + VERIFIED` | `session_result_page.dart`、OpenF1 Repository | 既有真实页面证据；本轮未重新截取练习赛 |
| 当前 Q1／Q2／Q3 | `IMPLEMENTED + TESTED + VERIFIED` | `session_result_page.dart` | 本包新 Q1／Q3 截图；每阶段独立排序，空成绩不伪造 |
| 当前正赛／冲刺 | `IMPLEMENTED + TESTED + VERIFIED` | 同上 | 本包新正赛截图；冲刺既有实现，本轮未新截 |
| 双语与固定车手列 | `IMPLEMENTED + TESTED + VERIFIED` | `bilingual_text.dart`、`session_result_page.dart`、展示目录 | 固定列 192、表头 40、行高 64 逻辑像素；历史未登记名称保留英文 |
| 车手／车队排名与详情 | `IMPLEMENTED + TESTED + VERIFIED` | `paddock_page.dart`、媒体组件 | 本包新排名截图；详情有既有实测，本轮未新截；远程图可能失败 |
| 当前阵容与特殊记录 | `IMPLEMENTED + TESTED + VERIFIED` | `team_roster.dart`、`paddock_page.dart` | 当前正式两人与其他参赛记录分区，不能混合 |
| 赛季表现表 | `IMPLEMENTED + TESTED` | `season_performance_section.dart` | 用户主动加载；车队按车人次，不是车队分站次数 |
| 新闻列表与分页 | `IMPLEMENTED + TESTED + VERIFIED` | Formula 1 Repository、`news_controller.dart` | 官方列表、去重、分页、失败保留旧内容；非离线全文库 |
| 新闻全文与图片查看 | `IMPLEMENTED + TESTED + VERIFIED` | `news_cards.dart`、`media_viewer.dart` | 本包新全文截图；来源与真实发布时间可见，图片可点击 |
| 新闻设备端翻译 | `IMPLEMENTED + TESTED + VERIFIED（链路）` | `news_translator.dart`、`news_cards.dart` | 逐段中文、显隐、失败重试；**通用长句质量未通过** |
| 滚动、刷新、返回顶部 | `IMPLEMENTED + TESTED + VERIFIED` | `app_scroll_view.dart`、`app_refresh_indicator.dart` | 触摸阈值 240、底部分页阈值 240、600 后返回顶部 |
| 历年数据主动准备 | `IMPLEMENTED + TESTED + VERIFIED` | `archive_page.dart`、F1DB Repository | 本包初始与复用截图；固定版本、校验、只读，无自动更新 |
| 历年赛季冠军／分站／正赛 | `IMPLEMENTED + TESTED + VERIFIED` | `archive_page.dart`、`session_result_page.dart` | 本包 2026／2024、巴林详情与 20 条成绩截图 |
| 历年练习／排位／冲刺 | `PLANNED` | 尚无正式接入 | 不用正赛记录伪造；下一阶段任务尚未开始 |
| 本地视频选择 | `IMPLEMENTED + TESTED` | `media_page.dart`、媒体 Controller | 系统选择器与内存元数据；重启不保留 |
| TR 双语时间轴 | `IMPLEMENTED（独立演示） + TESTED + VERIFIED` | `transcript_demo_page.dart`、`demo_data.dart` | 本包演示截图；4 条硬编码消息，无真实媒体时钟 |
| 真实视频播放 | `PLANNED` | 无生产播放器 | 不存在真实播放器截图 |
| 音频提取／Sherpa-ONNX ASR／TR 翻译 | `PLANNED` | 无生产链路 | 新闻 ML Kit 翻译不能代替 TR 翻译 |
| 持久任务状态机与生产数据库 | `PLANNED` | 无生产实现 | F1DB 上游 Release 不是 App 可写 Schema |
| 天气与实时赛会状态 | `PLANNED` | 无正式接入 | 不从计划时间推断 |
| iOS | `UNKNOWN / 未建立` | 无 `ios/` | 未适配、未运行 |

## 验证口径

- 既有最新完整记录：`flutter analyze` 无问题，`flutter test -j 1 --timeout=30s` 为 110／110，正式 Debug 构建成功。
- 本轮资料制作重新运行了已安装的正式 App 并采集截图，但没有重新执行全量测试或重新构建；不把旧记录冒充为本轮新测试。
- 未执行物理真机、现代 Android 多版本、iOS、Release、正式签名、完整独立 UI 验收或重要阶段独立复核。
- F1 动态专业知识库与通用翻译质量改造仍是后续任务，不在当前完成范围内。
