# Apex Radio 本轮最终验证记录

日期：2026-12-03  
范围：F1 四栏、分阶段成绩、赛道与车手资料、新闻分页与全文、真实设备端翻译、图片缓存、当前车队阵容、刷新、内存和 Android Debug 交付

## 1. 最终自动化与构建

在 `D:\ApexRadio` 使用项目 Flutter SDK 和项目缓存执行：

```bash
dart format lib test
flutter analyze
env 'PROGRAMFILES(X86)=C:\Program Files (x86)' flutter test -j 1 --timeout=30s
env 'PROGRAMFILES(X86)=C:\Program Files (x86)' flutter build apk --debug
```

最终结果：

- 格式化完成，静态分析 `No issues found!`。
- 自动化测试：68／68 通过，最终输出 `00:20 +68: All tests passed!`。
- Debug APK：最终代码构建成功，并通过 `adb install -r` 返回 `Success`。
- 交付文件：`deliverables/ApexRadio-0.1.0-debug.apk`。
- 大小：231,581,789 字节。
- SHA-256：`b594f5dfb11d3bf9edfd8a1af02a5faac0a54d6162b82753e2d06f5a36941cfa`。
- `build/app/outputs/flutter-apk/app-debug.apk` 与交付副本的大小和 SHA-256 完全一致。

覆盖包括 DTO 映射、Q1／Q2／Q3 阶段排序、正赛时间与差距、真实官方 HTML、新闻分页与去重、逐段翻译和失败恢复、赛季表现、车队当前阵容、官方写真、懒加载、240 刷新阈值、缓存、双时区、文件选择和 360 × 640 窄屏。

## 2. 本轮模拟器实测

环境：`ApexRadio_API_25_x64`，`emulator-5554`，Android 7.1.1／API 25 x86_64，1080 × 2400。最终 APK 启动后的首页证据为 `docs/verification/device-final.xml`。

| 项目 | 实际观察 | 主要证据 |
|---|---|---|
| 首页结构 | 顶部保留 Abu Dhabi 赛道赛程卡，下方为 Formula 1 新闻 | `device-home.png`、`.xml`、`device-final.xml` |
| 新闻第二页 | 连续上滑后追加官方第二页文章，可见 Russell、Antonelli、Piastri 卡塔尔报道，未退出 | `device-home-page2.xml` |
| 返回顶部 | 长列表点击返回顶部后重新显示赛程卡和第一篇新闻 | `device-home-top.xml` |
| 真实翻译 | 官方文章显示 Formula 1、真实发布时间及 10／10 段中文结果；未出现整段源文本冒充成功 | `device-article.png`、`.xml` |
| 翻译质量 | 仍有“behind the wheel”等直译和不通顺标题，质量未通过；已改为单语引擎输入并修正稳定术语误译 | `device-translation.xml`、`device-final.xml` |
| 译文显示开关 | 段数进度行消失；点击隐藏后标题和正文仅保留英文，再次显示恢复已有译文，断言 `TOGGLE_RESTORE=PASS` | `device-toggle-visible.xml`、`device-toggle-hidden.png`、`.xml`、`device-toggle-restored.xml` |
| 车手图片 | Antonelli 第二张定妆照可全屏，显示“图片 2 / 2”；新增官方写真板块正常显示 | `device-driver.png`、`.xml`、`device-driver-viewer.xml` |
| 排名缓存复访 | 首页／排名反复切换后 Alpine、Haas、Audi 车辆图仍显示，未见占位 | `device-rankings-cached.png` |
| 红牛当前阵容 | 当前正式车手仅 Max Verstappen、Isack Hadjar；Lawson 位于特殊参赛记录并附说明 | `device-red-bull-scrolled.xml` |
| Racing Bulls 当前阵容 | 当前正式车手为 Liam Lawson、Arvid Lindblad；Tsunoda 位于特殊参赛记录并附说明 | `device-racing-bulls.xml` |

此前已实测卡塔尔 FP1、Q1／Q2／Q3、正赛、杆位卡和官方彩色赛道图；对应 `final-qatar-*`、`final-q1-stage-order.*`、`final-q2-stage-order.xml` 证据继续保留。本轮没有重新逐项重复这些已通过的旧检查。

## 3. 内存证据

使用 `adb shell dumpsys meminfo dev.apexradio.apex_radio` 的 `TOTAL PSS`：

| 场景 | TOTAL PSS | 结果 |
|---|---:|---|
| 最新懒加载首页 | 411,427 kB（约 402 MiB） | 正常显示 |
| 排名、写真及全屏图片浏览后 | 450,451 kB（约 440 MiB） | 正常显示 |
| 两页新闻与上述图片浏览后 | 511,668 kB（约 500 MiB） | 进程保持运行 |

此前旧实现曾观察到约 1.66 GB 并被系统回收。本轮未复现该峰值，但这只是单设备、单场景测量，不证明所有设备或无限制分页下均有固定内存上限。

## 4. 赛道与阵容来源复核

执行 `python tool/fetch_circuit_records.py`，逐站读取当前 Formula 1 官方页面：

- `f1-circuit-facts-audit.json`：23／23 为 `match`，长度、圈数和官方总里程与本地目录一致。
- `f1-circuit-records.json`：23／23 为 `ok`，正赛最快圈纪录重新提取成功。
- 总里程保留官方值，没有用长度乘圈数替换。
- Bahrain→Sepang 的 Jolpica／官方页面异常映射保留，不凭旧赛历常识改写。
- 红牛体系当前阵容和特殊换人说明来源见 `docs/research/SOURCE_REGISTER.md` SR-024。

## 5. 工程环境

- Flutter 3.50.0 stable、Dart 3.14.0。
- Android SDK 36、Build Tools 36；AGP 9.3.1、Gradle 9.5.0、Kotlin 2.4.20、NDK 28.2.13676358。
- 最终构建使用 Android Studio bundled JDK 25.0.3；Kotlin／Java 编译目标 JVM 17。
- 新增 `cached_network_image 4.1.1` 及实际锁定的传递依赖；未执行全量依赖升级。
- App 没有本机 Web／后端端口；ADB daemon 为 `127.0.0.1:5037`，外部数据与素材使用 HTTPS 443。

## 6. F1DB 后续隔离 POC 补充

本记录前述 App 验证完成后，同日另行从固定官方地址取得 F1DB v2026.22.0 持久附件并完成桌面 SQLite 只读 POC：官方 ZIP 哈希一致、数据库大小正确、完整性 `ok`、31 张表和指定历史样本可查。该 POC 没有修改 Flutter 业务代码，也没有重做上述 68 项 App 测试或重新构建 APK。

证据与完整边界见 `docs/verification/f1db/POC_2026-12-03.md`。早期“F1DB 附件不可读”只表示此前临时附件状态，不再代表当前状态。

## 7. 未验证和不得外推的结论

- 通用新闻长句翻译质量仍未通过；10／10 段返回中文只证明链路和完成状态，不证明语义自然准确。
- 未验证物理真机、现代 Android 多版本、Release、正式签名或不同真实屏幕。
- 未实现真实赛道天气、历年赛季资料库、实时比赛／延迟开赛／红旗等赛会状态。
- 未实现 TR 真实视频播放、音频提取、Sherpa-ONNX ASR、TR 音视频离线翻译、数据库、持久任务状态机和跨重启赛事缓存。
- 图片和文章实际渲染不等于取得开放许可证；发布前仍需复核全文、图片和翻译使用边界。
- F1DB 目前只通过桌面 SQLite POC；许可证、全库准确性、Flutter Asset、Android SQLite、Repository、历年 UI 和设备测试均未通过或未执行。
- Claude 审查附件仍不可读，具体审查条目未核对或据此修复。
- 自动化测试和内部 UI 验证不等于 ChatGPT 重要阶段独立复核或完整独立验收。
