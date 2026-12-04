# 功能状态清单

状态以 2026-12-03 的真实源码和已有证据为准。`VERIFIED` 均限定于已记录环境，不代表发布验收。源码路径是正式工程内路径，未随本资料包完整附上。

## 1. 状态总表

| 功能 | 当前状态 | 源码与来源 | 测试／验证证据 | 已知问题与 UI/UX 影响 |
|---|---|---|---|---|
| 品牌启动页 | `IMPLEMENTED + TESTED + VERIFIED` | `lib/pages/brand_splash_page.dart`；本地 `assets/branding/` | 3 项品牌测试；API 25 冷启动证据 | 当前背景 `#020D13`；多色流光最终视觉仍待定稿 |
| 四栏导航与页面保活 | `IMPLEMENTED + VERIFIED` | `lib/pages/main_shell.dart`，`IndexedStack` | 正式 App 模拟器运行 | 四栏共享 Controller；不是 GoRouter／Riverpod |
| 首页近期大奖赛 | `IMPLEMENTED + TESTED + VERIFIED` | `home_page.dart`、`race_summary_card.dart`；Jolpica | 真实首页和分页记录 | 保留在新闻上方；赛程加载失败时有独立错误卡 |
| 赛季赛程与筛选 | `IMPLEMENTED + TESTED + VERIFIED` | `schedule_page.dart`、`schedule_controller.dart`；Jolpica `current.json` | 模拟器与自动化映射证据 | 状态按日期分为已完赛／下一站／未开始，不是实时赛会状态 |
| 大奖赛详情 | `IMPLEMENTED + TESTED + VERIFIED` | `race_detail_page.dart`；Jolpica、本地核验目录、Formula 1 远程图 | 卡塔尔等分站历史实测 | 延迟开赛、红旗、比赛中真实状态未接入；Bahrain 异常映射不展示官方图 |
| 双时区 | `IMPLEMENTED + TESTED` | `widgets/race_time.dart`；`timezone` IANA 数据 | 双时区与夏令时自动化测试、页面记录 | 天气未接入；不能把固定时差设计进 UI |
| 练习赛成绩 | `IMPLEMENTED + TESTED + VERIFIED` | `openf1_practice_repository.dart`、`session_result_page.dart` | 卡塔尔 FP1 实测与样本测试 | OpenF1 匹配失败时显示待发布；不是官方实时数据 |
| 排位 Q1／Q2／Q3 | `IMPLEMENTED + TESTED + VERIFIED` | 同上；Composite Repository 路由 | 三阶段排序和真实页面记录 | 各阶段独立表格；空成绩必须保留空态 |
| 正赛／冲刺成绩 | `IMPLEMENTED + TESTED + VERIFIED` | `jolpica_race_result_repository.dart`；Jolpica | 卡塔尔正赛及 Mapper 测试 | 与前一名差距只在双方绝对总时间有效时显示 |
| 杆位／赛季最快圈卡 | `IMPLEMENTED + TESTED` | `race_session_highlights.dart` | 自动化及旧设备记录 | 数据未发布时显示待发布；历史正赛纪录另列 |
| 车手积分榜与详情 | `IMPLEMENTED + TESTED + VERIFIED` | `paddock_page.dart`；Jolpica、Formula 1 远程素材 | 图片、缓存、窄屏等记录 | 网络图可能慢或失败；保留文字回退，不能承诺离线图片 |
| 车队积分榜与详情 | `IMPLEMENTED + TESTED + VERIFIED` | `paddock_page.dart`、`team_roster.dart` | 红牛体系阵容和缓存实测 | 当前正式车手与赛季内其他参赛记录必须分组 |
| 赛季表现表 | `IMPLEMENTED + TESTED` | `season_performance_section.dart`；Jolpica `current/results.json` | 累计规则自动化测试 | 车队按车人次统计，不能设计成“车队分站次数” |
| Formula 1 新闻列表 | `IMPLEMENTED + TESTED + VERIFIED` | `formula1_news_repository.dart`、`news_controller.dart` | 官方样本、第二页追加实测 | 网络失败保留旧内容；新闻不是离线全文库 |
| 新闻全文与媒体查看 | `IMPLEMENTED + TESTED + VERIFIED` | `formula1_article_repository.dart`、`news_cards.dart`、`media_viewer.dart` | 官方文章和全屏图片记录 | 无法解析时显示摘要／错误／原文入口；内容使用权限仍需发布前复核 |
| 新闻设备端英中翻译 | `IMPLEMENTED + TESTED + VERIFIED（链路）` | `news_translator.dart`、`news_localization_controller.dart`；ML Kit | 真机链路返回中文、失败边界与显隐测试 | **通用长句质量未通过**；不能把“翻译完成”设计成“质量可靠” |
| 统一滚动与刷新 | `IMPLEMENTED + TESTED + VERIFIED` | `app_scroll_view.dart`、`app_refresh_indicator.dart` | 240 阈值、返回顶部和第二页记录 | 触摸下拉阈值 240 逻辑像素；鼠标滚轮不累计；加载更多阈值为距底部 240 |
| 本地视频选择 | `IMPLEMENTED + TESTED` | `media_picker.dart`、`media_library_controller.dart`；`file_picker` | 文件选择、取消、重复、失败测试 | 只读用户选择的单文件；元数据仅内存保存，重启不保留 |
| 真实视频播放 | `PLANNED` | 无播放器依赖或生产播放器页面 | 无 | 不存在 `current_video_player.png`；不得伪造播放器截图 |
| 音频提取 | `PLANNED` | `media_page.dart` 明确“待接入” | 无 | 需未来呈现处理中、失败、取消和空间／资源状态 |
| Sherpa-ONNX 离线 ASR | `PLANNED` | 无 Sherpa 依赖、模型或生产代码 | 无 | 模型下载、加载、识别进度与低置信度均未形成生产 UI |
| TR 音视频离线翻译 | `PLANNED` | 无对应生产链路；新闻翻译不能代替 | 无 | 不得把 ML Kit 新闻翻译写成 TR 翻译已完成 |
| 双语无线电卡片 | `IMPLEMENTED（独立演示） + TESTED` | `transcript_demo_page.dart`、`demo_data.dart` | 演示交互测试 | 4 条硬编码消息；不是识别结果，未连接视频或 ASR |
| 视频时间轴同步 | `PLANNED（真实链路）`；`IMPLEMENTED（演示时间轴）` | `transcript_demo_page.dart` 的 Timer／Slider | 演示测试 | 拖动和播放只改变演示文本；没有真实媒体时钟 |
| 赛道天气 | `PLANNED` | `docs/API_CONTRACT.md` 明确未接入 | 无 | 未来必须按赛道当地时区并显示预报生成时间／时效 |
| 实时比赛中／延迟／红旗 | `PLANNED` | `race_detail_page.dart` 明示未接入 | 无 | 不用计划开始时间推断真实赛会状态 |
| 历年赛季正式 UI | `PLANNED` | 正式四栏无入口 | 无 | 不得把 F1DB POC 技术页当历年模块 |
| F1DB Asset 只读 POC | `IMPLEMENTED + TESTED + VERIFIED（独立 POC）` | `lib/f1db_poc_main.dart` 等 | API 25：复制、完整性、代表查询通过 | 仅技术验证；大 Asset 未进入当前正式包 |
| F1DB 按需下载 POC | `IMPLEMENTED + TESTED + VERIFIED（独立 POC）` | `lib/f1db_download_poc_main.dart` 等 | 95／95；本地复用 688 ms；重试成功 12,832 ms | 曾真实超时并保留旧库；生产清理、断点续传、自动更新和 Domain 映射未完成 |
| 生产数据库与迁移 | `PLANNED` | 无正式 `DATABASE_SCHEMA` 生产实现 | 无 | F1DB 上游 Release 不等于 App 数据库版本 |
| 持久任务状态机 | `PLANNED` | 无生产实现 | 无 | 未来 TR 长任务必须考虑后台、恢复、取消和失败 |
| iOS | `UNKNOWN / 未建立` | 工程无 `ios/` | 无 | 不可声称 iOS 已适配或验证 |

## 2. 验证口径

- 最近完整测试记录是 F1DB 下载 POC 阶段的 95／95 通过和静态分析无问题；这证明该阶段源码的自动化结果，不等于每个产品功能均完成设备验收。
- 本次交接另外从 `lib/main.dart` 构建并运行正式入口，证据只覆盖 `SCREENSHOT_INDEX.md` 列出的页面与当时数据状态。
- Release、正式签名、物理真机、现代 Android 多版本、不同厂商 Launcher 和完整独立审查均未完成。

## 3. 后续任务但不属于本轮

`docs/research/incoming/apex-radio-full-brief-2026-12-03.txt` 是后续 F1 动态专业知识库任务书。赛季感知、来源可追溯、可版本化术语、2026 规则知识、监控 POC 和专业翻译测试集均未在本轮实施，状态为 `PLANNED`。
