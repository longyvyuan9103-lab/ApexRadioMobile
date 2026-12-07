# PRODUCTION_WIRING_PLAN —— `syncSchedule` 生产接入方案（只完善方案，不改生产代码）

日期：2026-12-07（第一阶段整改）  
状态：**方案已完善，未实施**（本轮禁止修改 `lib/pages/**`）  
配套：`D:\ApexRadio\patches\pending_calendar_page_production_wiring.md`（本轮新建的完整可实施补丁）

## 〇、真实页面与调用链（本轮实读确认）

| 事实 | 证据 |
|---|---|
| `MainShell` 在 `initState` 创建 `ScheduleController` 并（`autoLoadSchedule` 为真时）调用 `load()` | `lib/pages/main_shell.dart` |
| `SchedulePage` 只接收 `controller` 与 `resultRepository`；日历页由 AppBar 按钮 `schedule-open-calendar` **以新路由** push | `lib/pages/schedule_page.dart:52-59` |
| push 出的 `CalendarPage` **只传了 `scheduleController`，没有传 `service`** | `lib/pages/schedule_page.dart:56-58` |
| `CalendarPage` 因此**自己 new 了一个 `CalendarService`** | `lib/pages/calendar_page.dart:32`（`final CalendarService? service;`）、`:39-41`（`late final _service = CalendarService(...)`） |
| `ScheduleController.load()` 在「非 force 且已有数据」时**直接 return**；`refresh()` = `load(force: true)` | `lib/data/schedule_controller.dart` |
| `load()` 会通知两次：开始时（status=loading）一次、成功后（status=ready）一次；成功时 `_data` 被替换为**新的 `SeasonData` 实例**；失败时 `_data` 保持旧实例 | 同上 |
| 控制器用 `_generation` 防止过期响应覆盖新状态；`dispose()` 后不再响应 | 同上 |
| 赛程页有两条刷新入口：AppBar `schedule-refresh` 与下拉 `AppRefreshIndicator(onRefresh: controller.refresh)` | `lib/pages/schedule_page.dart:70-77`、`:156-158` |

**由此得到的关键结论**：
1. **当前存在两个 `CalendarService` 实例**（`MainShell` 若新增一个，`CalendarPage` 还会自己 new 一个），
   必须统一为**单一实例**，否则 `AppStore` 与 gateway 会分裂；
2. `ScheduleController` 的「两次通知」语义很关键：同步钩子必须挂在**成功后的那次通知**上，
   否则会在加载开始时用旧数据同步一次；
3. `identical(data, _lastSyncedSchedule)` 恰好与当前控制器行为吻合（加载前通知时 `data` 仍是同一实例 → 跳过；
   成功后是新实例 → 触发）。**上一轮复核把它判为「必然失效」并不准确**，但它确实**依赖控制器内部实现细节**，
   且会在每次刷新时都触发一次全量同步（哪怕内容没变）。
   → 本方案改用**内容指纹**判重，既不依赖内部实现，又避免无谓的重复同步。

## 一、任务书九个问题的逐条回答

### 1. 哪个业务入口触发同步？

**唯一入口：`ScheduleController` 状态变为 `ready` 且携带新赛程数据时。**
实现方式：由 `MainShell` 持有唯一的 `CalendarService`，在 `initState` 注册 `_scheduleController.addListener(_onScheduleChanged)`；
监听器只在 `controller.status == ScheduleLoadStatus.ready` 且数据指纹变化时才同步。
不新增第二个触发点，避免多处同步互相打架。

### 2. 首次进入页面是否触发？

**触发，但仅在用户已有订阅时。** `MainShell.initState` → `load()` → 成功 → 监听器触发 → 同步。
同步前先查 `store.subscriptions()`，为空则**直接跳过**（没有任何订阅时同步没有意义，且会白白写库）。
注意：`MainShell.autoLoadSchedule == false`（测试构造）时不会加载赛程，也就不会同步——这是合理的。

### 3. 用户手动刷新是否触发？

**触发。** `schedule-refresh` 按钮与下拉刷新都调用 `controller.refresh()` → `load(force: true)` → 成功后触发同步。
刷新是用户明确表达「赛程可能变了」的信号，必须重新比对。

### 4. 后台赛程更新是否触发？

**当前架构下不触发**，并**不应该假装会触发**。
现状：`ScheduleController` 只在 `MainShell.initState` 主动 `load()` 一次；没有定时刷新、没有推送、没有 WorkManager 任务。
因此本方案的「后台赛程更新」= **下一次 App 启动或用户刷新时的赛程加载**。
若未来要真正的后台更新（例如每 6 小时拉一次赛程），需要新增后台任务，**属于独立批次**，
并且必须复用同一个同步入口，不能另起一条路径。

### 5. 如何防止重复请求？

三层防抖：
1. **内容指纹判重**：对 `SeasonData` 计算指纹（赛季 + 各赛段的 `sessionFingerprint` 集合），与上次同步的指纹比较；
   相同则跳过。这比 `identical` 更稳，且避免「每次刷新都全量同步」。
2. **运行标志**：`_syncRunning` 为真时直接返回（与 `ScheduleController._generation` 同思路）。
3. **单飞**：`unawaited()` 触发但内部用 `_syncRunning` 保护，避免并发进入。

### 6. 网络失败如何处理？

- 赛程加载失败由 `ScheduleController` 自己处理（`status = error`，保留旧数据）；**同步逻辑不参与网络**，
  它只消费已加载到的 `SeasonData`，因此网络失败不会让同步抛错；
- 同步过程中的平台异常（日历/提醒权限被拒、平台拒绝）由 `CalendarService` 内部按赛段隔离并计入 `failed`/`retried`；
- 同步整体失败（数据库异常等）必须被 `try / on Object` 吞掉，**绝不能影响 App 启动**；
- 失败信息写回 `store.recordSyncRun(...)` 的 note，日历页可显示「上次同步：xx，失败 N 个赛段」。

### 7. 日历与提醒权限如何分别处理？

**分别处理，互不影响**（这是本模块的设计底线）：
- 日历权限（`READ_CALENDAR` / `WRITE_CALENDAR`）缺失 → 只影响日历事件写入，
  `syncSchedule` 中该赛段标记 `failed` 并计入 `retried`；**提醒仍然照常重算**；
- 通知权限（`POST_NOTIFICATIONS`）缺失 → 闹钟仍会被排期，但通知不会弹出；
  UI 必须明确提示「通知权限未开启，提醒不会弹出」；
- 精确闹钟权限（`SCHEDULE_EXACT_ALARM`）缺失 → 降级为非精确闹钟（`inexact = 1`），提示「提醒可能延迟」；
- 权限申请**不在同步路径里做**——同步只在用户已有权限时工作，申请动作由权限页与订阅页在用户操作时触发。

### 8. 页面生命周期如何管理？

- `MainShell` 持有 `CalendarService`，在 `dispose()` 中释放（`store.close()` / `gateway` 无需显式释放）；
- `SchedulePage` / `CalendarPage` **不再自己 new `CalendarService`**，改为接收注入；
  `CalendarPage.service` 保持可空，但 `null` 时页面必须显示「服务未初始化」而不是抛空引用（**上一轮复核的补正 1**）；
- 监听器必须在 `dispose()` 中 `removeListener`，否则 `ScheduleController.dispose()` 后回调会访问已释放对象；
- `CalendarPage` 以新路由 push，路由销毁即其 `State` 销毁；同步任务由 `MainShell` 持有，
  页面销毁**不取消**同步（同步是应用级动作，不属于页面）。

### 9. 如何避免同步操作阻塞 UI？

- 同步是 `async` 的，且全程不涉及 UI；触发方用 `unawaited(...)`，不 `await`；
- `syncSchedule` 内部是逐赛段串行的数据库/平台调用，**本身不会阻塞 UI 线程**（Dart 的异步 I/O 与平台通道调用都在其他线程/消息循环）；
- 日历页的「检查赛程变更」按钮需要 `await`（用户明确要结果），但必须用 `_syncing` 标志禁用按钮并显示进度，
  **不得**在 `build` 里做同步；
- 建议给同步加超时保护（例如单轮 30 s），超时按失败处理，避免平台通道长时间不返回导致按钮一直转圈。

## 二、相对上一轮补丁的三处补正

| 编号 | 问题 | 补正 |
|---|---|---|
| 补正 1 | `CalendarPage.service` 可空，补丁直接使用 `widget.service` 会空引用 | 统一改为注入；未注入时显示「服务未初始化」并禁用按钮 |
| 补正 2 | 判重条件 `identical(data, _lastSyncedSchedule)` 依赖控制器内部实现，且每次刷新都全量同步 | 改为**内容指纹**判重（赛季 + 赛段快照指纹集合） |
| 补正 3 | `_describeSync` 未展示 `failedReminders` 与 `retried` | 描述串追加「失败 N 个赛段、待重试 M 个」 |

## 三、修改范围（本轮不实施）

| 文件 | 改动 | 是否在本轮授权内 |
|---|---|---|
| `lib/pages/main_shell.dart` | 持有唯一 `CalendarService`、注册监听、内容指纹判重、`dispose` 释放 | 否（`lib/pages/**` 禁止修改） |
| `lib/pages/schedule_page.dart` | 把同一个 `calendarService` 传给 `CalendarPage` | 否 |
| `lib/pages/calendar_page.dart` | 新增「检查赛程变更」按钮与同步状态展示；处理 `service == null` | 否 |
| `lib/data/calendar_service.dart` | 暴露 `fingerprints(SeasonData)` 或等价能力（若需要） | 否（本轮禁止改核心业务逻辑） |
| `docs/API_CONTRACT.md` | 补充生产同步契约条目 | 是（文档，但**本轮未修改**：契约描述的是尚未实施的生产接入，实施批次再补） |
| `PROJECT_STATE.md` / `SESSION_HANDOFF.md` / `DECISIONS.md` | 同步口径 | 是（文档） |
| PPT 第 6 页工程边界 / 第 7 页限制卡 | 「尚未接入生产调用流程」→ 「已接入生产调用流程」 | **否**（原始交付版本不得覆盖；下一批次处理） |

## 四、实施后的验收标准

1. Widget 测试：赛程改期后调用一次同步，`store.reminder()` 的 `triggerUtcMillis` 随新赛程变化；
2. Widget 测试：点击「检查赛程变更」→ 页面出现「按新赛程重排提醒 N」及失败/待重试计数；
3. Widget 测试：连续两次相同内容的刷新 → 只同步一次（断言 `syncSchedule` 调用次数）；
4. Widget 测试：`service == null` 时按钮禁用且不抛异常；
5. 回归：`flutter analyze` 0 问题、`flutter test` 全绿（当前 217/217，接入后用例数应增加）；
6. 模拟器手动验收：订阅一场 → 改库中快照时间 → 触发同步 → `adb shell dumpsys alarm` 显示闹钟时刻变化；
7. 真机验收由用户在下一批次完成。

## 五、仍待用户确认
1. 「检查赛程变更」按钮的位置：日历页 AppBar（与 `schedule-refresh` 同级）还是页面内卡片 —— 本方案建议 AppBar；
2. 指纹判重是否需要覆盖「同一赛季但赛程内容部分变化」的情况 —— 建议覆盖（按赛段集合的指纹）；
3. 同步超时的阈值 —— 本方案建议单轮 30 s，可配置；
4. 同步是否需要在用户**从未打开过日历页**时也执行 —— 本方案建议**不执行**（避免无谓的权限与平台调用），
   只在存在订阅且用户曾使用过日历功能时执行。