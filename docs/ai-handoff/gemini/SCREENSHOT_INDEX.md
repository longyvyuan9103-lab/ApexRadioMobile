# 当前真实页面截图索引

截图日期：2026-12-03  
构建入口：`lib/main.dart`（不是 F1DB POC 入口）  
构建：Debug APK 成功，`adb install -r` 返回 `Success`。  
设备：`ApexRadio_API_25_x64`／`emulator-5554`，Android 7.1.1／API 25 x86_64，1080 × 2400。  
方式：冷启动捕捉品牌页，等待正式数据加载后通过 ADB 导航；所有 PNG 均已实际查看。

这些图片证明对应构建在当时设备上显示了这些页面，不证明所有数据、所有交互或其他 Android／iOS 环境均通过。

| 文件 | 页面与状态 | 对应源码 | 实际观察与已知问题 |
|---|---|---|---|
| `screenshots/current_brand_splash.png` | 品牌启动页；`IMPLEMENTED + VERIFIED` | `lib/pages/brand_splash_page.dart` | 方格旗、字标和深色背景完整，无裁切；当前画面以青色流光为主，最终多色方案仍待对比 |
| `screenshots/current_home.png` | 首页，赛程和新闻已加载；`IMPLEMENTED + VERIFIED` | `lib/pages/home_page.dart`、`widgets/race_summary_card.dart`、`widgets/news_cards.dart` | 顶部 Abu Dhabi 卡，下方官方新闻与中文标题／摘要；当前第一篇显示“发布时间未知”，中文存在生硬／重复表达；红色主题与既定青／橙方向不一致 |
| `screenshots/current_event.png` | Abu Dhabi 分站详情；`IMPLEMENTED + VERIFIED` | `lib/pages/race_detail_page.dart` | 彩色官方赛道图、技术参数、正赛纪录和经纬度可见；杆位未发布，显示待发布；无真实天气／延迟／直播中状态 |
| `screenshots/current_schedule.png` | 2026 赛程“全部”；`IMPLEMENTED + VERIFIED` | `lib/pages/schedule_page.dart` | 全部／待赛／已赛筛选、赛道轮廓、双时区和状态标签可见；状态是日期分类，不是实时赛会状态 |
| `screenshots/current_standings.png` | 车手积分榜；`IMPLEMENTED + VERIFIED` | `lib/pages/paddock_page.dart` | 远程官方人物图、英文名、中文名、号码、积分和车队色可见；图片依赖网络与缓存，未证明离线可用 |
| `screenshots/current_media.png` | TR 工作台空状态；`IMPLEMENTED + VERIFIED` | `lib/pages/media_page.dart` | 本地视频为 0；提供系统导入和演示入口；页面明确音频提取／ASR／离线翻译待接入，不是真实播放器 |
| `screenshots/current_radio_cards.png` | TR 双语时间轴演示；`IMPLEMENTED（演示） + VERIFIED` | `lib/pages/transcript_demo_page.dart`、`data/demo_data.dart` | 对照／原文／译文、播放、Slider 和静态消息卡可见；内容是 4 条硬编码样例，不是 ASR、机器翻译或真实视频同步 |

## 明确不存在的截图

- `current_video_player.png`：真实视频播放器未实现。
- 历年赛季正式页面：未实现；F1DB 技术 POC 页面不冒充正式模块。
- 天气、实时赛会状态、模型管理、真实 ASR／TR 翻译任务页：未实现。
- iOS 页面：无 `ios/` 工程，未建立、未运行。

## 使用规则

- Gemini 可以在审计中引用这些文件，但概念设计图必须另命名并标注“候选方案”。
- 不把截图中的特定新闻、排名或赛程状态写成永久数据。
- 不用这些截图声称新闻翻译质量通过、官方素材获开放许可或全功能验收完成。
