# 面向设计的技术架构

## 1. 实际工程基线

- Flutter 3.50.0 stable，Dart 3.14.0；`pubspec.yaml` 的 Dart 约束为 `^3.14.0`。
- UI 包统一导入 `material_ui`，Material 3，无自建设计系统包。
- 路由：`Navigator` + `MaterialPageRoute`；主页面：`IndexedStack`。
- 状态：页面 `StatefulWidget` + `ChangeNotifier` Controller + `AnimatedBuilder`；没有 Riverpod、Bloc 或 GoRouter。
- Android：AGP 9.3.1、Gradle 9.5.0、Kotlin 2.4.20、NDK 28.2.13676358；JBR 25.0.3，Java／Kotlin 目标 JVM 17。
- 应用 ID：`dev.apexradio.apex_radio`；版本 `0.1.0+1`。
- 无本机 Web 服务或后端端口；外部数据走 HTTPS。没有 `ios/` 目录。

## 2. 分层与 UI 的关系

```text
Page / Widget
  ↓ AnimatedBuilder、StatefulWidget
Controller（Schedule / News / NewsLocalization / MediaLibrary）
  ↓
Repository 接口与实现
  ↓
Jolpica / OpenF1 / Formula 1 HTTPS、系统文件选择、ML Kit
  ↓
Domain（Race / SessionResult / NewsArticle / ImportedMedia 等）
```

UI 不直接解析外部 DTO。设计时不要要求组件读取 Jolpica／OpenF1 原始 JSON；新增展示字段应先检查 Domain 和 Mapper 是否支持。

## 3. 主要依赖对设计的意义

| 依赖 | 用途 | 设计约束 |
|---|---|---|
| `material_ui` | Material 组件与主题 | 当前视觉继承 Material 3；改主题要检查所有 `colorScheme` 语义色 |
| `file_picker` | 单视频系统选择 | 文件授权和取消是系统流程；不能假设有永久路径或全盘权限 |
| `xml`、`html` | 新闻／数据解析 | 内容结构依赖上游，必须保留解析失败与原文入口 |
| `url_launcher` | 外部官网 | 离开 App 是明确动作，不当作内嵌浏览器已验证 |
| `timezone` | IANA 双时区 | 显示赛道实际 UTC 偏移和北京时间，不能用固定时差 |
| `google_mlkit_translation` | 新闻设备端英中翻译 | 模型按需下载；段级异步、失败、释放和显隐都要可见 |
| `cached_network_image` | 人物／赛车等图片缓存 | 有内存／磁盘缓存但非永久离线；全屏高清图可能另请求 |
| `sqflite`、`path` | F1DB 技术 POC | 尚未形成正式历年 Repository、Domain 或 UI |

没有 `video_player`、FFmpeg、Sherpa-ONNX、Rive 或 Lottie 依赖。设计稿提到这些能力时必须标为方案，不得声称工程已支持。

## 4. 网络与数据状态

- Jolpica：当前赛程、积分、正赛／冲刺、赛季表现；社区服务，非官方实时计时。
- OpenF1：练习赛与排位；通过年度会话及 UTC 时间匹配，失败则空态。
- Formula 1：官方新闻列表／文章与远程人物、赛车、赛道素材。
- 所有网络模块都需要加载、成功、空、失败、重试和旧内容保留状态。
- 比赛状态只按日期分类，不是直播中、延迟或红旗。UI 不得自行根据时钟推断这些状态。

## 5. 缓存与生命周期

- `CachedRaceResultRepository` 复用当前进程内成功快照和同 key 进行中请求；强制刷新失败保留旧快照。
- `ScheduleController`、`NewsController` 使用请求代次与 `dispose`，防止过期结果写入新状态。
- 新闻列表懒构建，底部附近加载更多；长页面提供返回顶部。
- 图片有缓存，但文章、赛程和导入视频列表不是完整跨重启离线存储。
- 导入视频元数据只在内存保存；设计“历史任务”时需要先补持久化。

## 6. 翻译

新闻翻译是实际生产链路，TR 翻译不是。新闻页保留英文原文，每段异步生成中文，可显隐，单段失败可重试；没有“第几段”进度行。设备端模型可能需要下载，通用长句质量仍未通过。

因此设计应避免：

- 把机翻当作权威中文字幕；
- 用整页 spinner 阻塞英文阅读；
- 隐藏翻译失败或把英文原样返回当成功；
- 假设新闻翻译器可以直接满足 TR 的语境、时间轴与术语要求。

## 7. 视频、音频与 ASR（规划约束）

当前没有真实播放器、音频提取、Sherpa-ONNX 或 TR 翻译生产代码。后续方案至少要研究：

- 竖屏／横屏、播放／暂停、拖动、播放速率和安全区；
- 媒体时钟与无线电消息同步，而非演示 Timer；
- 音频提取、模型下载／加载、识别、翻译的分阶段状态；
- 取消、失败重试、后台／锁屏、进程回收和任务恢复；
- 本地文件权限、可用空间、电量、发热和模型体积；
- 字幕原文／译文密度、长文本、低置信度、说话者与未知内容；
- 不上传用户视频的最小数据边界。

这些是设计输入，不是已确认技术实现。具体方案须由 Kimi Work 另行评估。

## 8. F1DB 技术 POC

两个独立入口证明固定数据库可在 API 25 模拟器只读运行，以及用户主动下载、哈希校验、流式解压、原子更新和旧库保护可行。下载 POC 的最新全量测试为 95／95；真实网络曾超时，非连续重试后成功。

它们不在正式 App 导航内，不能作为“历年模块已完成”的截图或设计依据。正式历年 UI、生产更新策略、Domain 映射、全库审计和许可入口仍待实现。

## 9. 资源与平台

- 本地资源：`assets/circuits/` 的 GeoJSON 赛道轮廓及来源清单；`assets/branding/apex_splash.png`。
- 无自定义字体声明，使用 Material／系统默认字体；中文实际字体由平台回退，未形成统一字体资产。
- 图标主要来自 Material Icons；品牌图标是 Android 各密度 PNG 和自适应图标 XML。
- Formula 1 官方人物、赛车、写真和彩色赛道图主要远程加载，不打包进 APK。
- Android Manifest 仅声明 `INTERNET` 权限；文件选择经系统选择器。
- Release 当前仍使用 debug signing 配置，不能作为正式发布设计已完成的依据。

## 10. 仍无法确认的技术信息

- 物理真机、现代 Android 多版本、Release、iOS、平板和折叠屏行为。
- 最终视频解码／音频提取／ASR／TR 翻译技术栈、模型体积、性能与后台能力。
- 正式历年模块信息架构、生产数据库 Schema、迁移和更新策略。
- 中文品牌字体与完整排版规范。
- 新闻、官方图片与全文的最终发布使用边界；技术上可加载不等于许可确认。
