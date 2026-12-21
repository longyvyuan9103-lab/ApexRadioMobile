# 真机验证记录（2026-12-21）

> 用途：单独记录 **ApexRadioMobile 在物理真机上的实测范围**，与模拟器侧的记录分开保存。
> 口径纪律：只写实际核对过的项；没覆盖的，写进「未覆盖」，不靠"应该没问题"补空白。

## 验证环境

| 项 | 值 |
|---|---|
| 设备一 | Android 真机 1 台，系统为 **Android** |
| 设备二 | 鸿蒙 4.2 真机 1 台，系统为 **HarmonyOS 4.2** |
| 安装包 | 正式签名包，`CN=Apex Radio`（证书 SHA-256 `ca465bd0cbacf9117521c5470f8cfdedc6104ec44ff1c58eed0f4d78fcf07e03`） |
| 签名来源 | 本机 release keystore，与 [Releases v1.0.0](https://github.com/longyvyuan9103-lab/ApexRadioMobile/releases/tag/v1.0.0) 附件为同一张证书 |
| 对照组 | Android 7.1.1 / API 25 与 Android 16 / API 36 模拟器（既有记录，见上级目录） |
| 覆盖口径 | 结论只覆盖「Android」与「HarmonyOS 4.2」两类真机环境，不覆盖其它系统与厂商 ROM 分支 |

### 两条真机链路的环境说明

| 环境 | 系统 | 本轮核对到的范围 | 结果 |
|---|---|---|---|
| 设备一 | Android | 安装 → 启动 → 主要页面浏览 → F1DB 离线历年数据查询 | 全部通过 |
| 设备二 | HarmonyOS 4.2 | 安装 → 启动 → 主要页面浏览 → F1DB 离线历年数据查询 | 全部通过 |

两类环境的实测范围**一致**，不是「Android 跑通、鸿蒙只验证安装」这种主次关系。机型与系统小版本未登记，所以这两行只代表「该系统环境下的一台真机」，**不代表该系统下的全部机型或全部厂商分支**。

## 已实机核对的范围

1. **安装** —— 两台真机均能正常安装并启动，无崩溃。
2. **启动** —— 冷启动正常，首页渲染与本地数据加载正常。
3. **主要页面** —— 首页、赛程、积分榜、围场新闻等主流程页面在真机上均可正常打开与浏览。
4. **离线数据** —— 导入本地 F1DB 后，**断网状态下仍能查询历年赛季数据**。
5. **精确闹钟与通知的系统弹窗交互** —— 在真机上人工核对：系统权限弹窗的允许 / 拒绝路径，以及通知权限被拒后提醒状态记为失败且可恢复。**这一项是人工核对通过、没有留存截图**，证据等级低于上面四项（有原图可查）。

## 真机截图

18 张真机原图在 `docs/screenshots/real-device/`（相对本文件路径为 `../../screenshots/real-device/`），均为 **1260×2720** 原始截屏，未做裁剪或压缩之外的加工。取自上表的**两台真机（Android 与 HarmonyOS 4.2）**，作为「App 在真机上的界面与数据呈现」的证据。

| 文件 | 页面 | 对应的核对项 |
|---|---|---|
| [01-home.jpg](../../screenshots/real-device/01-home.jpg) | 首页：赛程与围场新闻 + 正赛倒计时 | 启动 / 首页渲染 |
| [02-paddock-news.jpg](../../screenshots/real-device/02-paddock-news.jpg) | 围场新闻列表 | 主要页面 |
| [03-schedule-2026.jpg](../../screenshots/real-device/03-schedule-2026.jpg) | 2026 赛季赛程（全部 / 待赛 / 已赛） | 主要页面 |
| [04-race-detail.jpg](../../screenshots/real-device/04-race-detail.jpg) | 大奖赛详情（Round 23 阿布扎比，含赛道图） | 主要页面 |
| [05-race-summary.jpg](../../screenshots/real-device/05-race-summary.jpg) | 大奖赛详情下半屏：冠军、最快圈、赛道坐标 | 主要页面 |
| [06-race-weekend-sessions.jpg](../../screenshots/real-device/06-race-weekend-sessions.jpg) | 大奖赛周末：练习赛 / 排位赛 / 正赛分阶段 | 主要页面 |
| [07-race-calendar-subscription.jpg](../../screenshots/real-device/07-race-calendar-subscription.jpg) | 赛事日历与订阅设置 | 主要页面 |
| [08-archive-f1db-entry.jpg](../../screenshots/real-device/08-archive-f1db-entry.jpg) | 历年赛季入口（F1DB 本地只读） | 离线数据 |
| [09-driver-standings.jpg](../../screenshots/real-device/09-driver-standings.jpg) | 2026 赛季车手积分榜 | 主要页面 |
| [10-driver-detail.jpg](../../screenshots/real-device/10-driver-detail.jpg) | 车手详情（VER，中英对照） | 主要页面 |
| [11-team-standings.jpg](../../screenshots/real-device/11-team-standings.jpg) | 车队积分榜 | 主要页面 |
| [12-team-detail-redbull.jpg](../../screenshots/real-device/12-team-detail-redbull.jpg) | 车队详情（红牛） | 主要页面 |
| [13-tr-workbench.jpg](../../screenshots/real-device/13-tr-workbench.jpg) | TR 工作台（本地文件导入，文件不出本机） | 主要页面 / TR 边界 |
| [14-qualifying-results.jpg](../../screenshots/real-device/14-qualifying-results.jpg) | 排位赛成绩表 | 主要页面 |
| [15-race-results.jpg](../../screenshots/real-device/15-race-results.jpg) | 正赛成绩表（Qatar） | 主要页面 |
| [16-news-bilingual.jpg](../../screenshots/real-device/16-news-bilingual.jpg) | 新闻全文：英文原文 + 逐段中文翻译 | 围场新闻 |
| [17-archive-2023-season.jpg](../../screenshots/real-device/17-archive-2023-season.jpg) | 历年赛季 2023（22 场，**已复用本地数据库并通过完整性检查**） | 离线数据 |
| [18-archive-2023-abu-dhabi.jpg](../../screenshots/real-device/18-archive-2023-abu-dhabi.jpg) | 历年赛季分站详情：阿布扎比正赛（F1DB v2026.22.0，日期 2023-11-26，20 条成绩记录） | 离线数据 |

离线数据核对的直接证据是最后两张：界面角标明确显示 **「F1DB 本地只读」** 与 **「已复用本地数据库并通过完整性检查」**，页面文案也写明"数据保存在本机，准备完成后查询不依赖实时网络"。

| 首页 | 历年赛季（本地 F1DB） |
|---|---|
| ![首页](../../screenshots/real-device/01-home.jpg) | ![历年赛季](../../screenshots/real-device/17-archive-2023-season.jpg) |

| 车队积分榜 | 新闻全文（中英对照） |
|---|---|
| ![车队积分榜](../../screenshots/real-device/11-team-standings.jpg) | ![新闻全文](../../screenshots/real-device/16-news-bilingual.jpg) |

### 这批截图的边界

- **拍摄于 2026-12-06**，对应的是**早于 v1.0.0 重建发布包**的较早构建；页面结构与当前版本一致，但**不能当作 v1.0.0 发布包的逐屏证据**。
- **未逐张标注来源设备**：两台真机（Android 与 HarmonyOS 4.2）混在同一批截图里，机型与系统小版本未登记；**不能拿某一张截图去反推它出自哪台设备**，只能证明「真机上的 App 长这样、数据是这样呈现的」。
- 赛程、新闻、积分榜等页面取自**联网数据源**；历年赛季两页取自**本地 F1DB 库**。
- 截图只能证明界面渲染与数据呈现，**不能证明**长时间运行、弱网、省电、后台常驻等场景。
- **权限弹窗没有截图**：精确闹钟与通知的系统弹窗交互是人工核对通过的，但这 18 张里**不含任何权限弹窗画面**。

## 未覆盖 / 仍不成立

- **iOS 不支持**，本轮没有 iOS 设备。
- **TR 真实链路未完成**：仍是本地文件导入与演示项，真实播放、音频提取、离线 ASR、音视频时间轴对齐均未实现；**演示数据不能当作真实识别结果**。
- 历年赛季仍依赖本地 F1DB 库，需先按 `docs/INSTALLATION.md` 准备数据；**未做数据完整性的大规模抽查**。
- **未逐台登记机型与系统小版本**：本次结论覆盖「Android 与 HarmonyOS 4.2 两类真机」，**不宣称覆盖所有厂商 ROM 的兼容性**（同一系统版本下的不同厂商分支同理）。
- **鸿蒙侧特有能力未纳入本轮验证**：多设备流转、华为账号体系与推送通道等未测；本轮只核对了 App 自身功能在 HarmonyOS 4.2 上可用。
- 未做长时间运行、弱网、省电模式、后台常驻等场景测试。
- **提醒的重排链路仍有真机未执行项**：设备重启后的提醒恢复、系统时区与系统时间变化后的重排，仍按[交付验收报告](../../delivery/calendar-reminder-v2/04-验收报告.md)第 4 节第 15–17 项记为「单元通过 / 真机未执行」；本轮只核对了权限弹窗交互。

## 与其它记录的关系

- 模拟器侧记录：`docs/verification/` 下既有的 API 25 / API 36 记录**未因本次真机验证而删除或改写**。
- 截图目录：`docs/screenshots/real-device/`（该目录不在 `.gitignore` 的 `/docs/verification/**` 规则内，图片随仓库一起发布）。
- 交付侧记录：日历与提醒的逐项验收见 `docs/delivery/calendar-reminder-v2/04-验收报告.md`（其「补记（2026-12-21）」关闭了弹窗交互那条限制）。
- 决策记录：本条对应 `DECISIONS.md` 的 **D-046**（真机验证）、**D-047**（截图入库）与 **D-048**（弹窗交互补记，无截图）。
