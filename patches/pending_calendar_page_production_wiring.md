# 已实施补丁：把 `syncSchedule` 接入生产调用流程

日期：2026-12-07（初版方案） → 2026-12-08（实施并补正）  
状态：**已实施**（原「会话级权限拒绝」已由用户明确授权解除，见 `DECISIONS.md` D-037）  
配套文档：`docs/delivery/phase1-remediation-2026-12-07/PRODUCTION_WIRING_PLAN.md`（九个问题的完整回答与验收标准）

## 实施前的授权

第一阶段整改轮无法落地的原因是会话级权限拒绝规则 `edit(D:\ApexRadio\lib\pages/**)`。
2026-12-08 08:52—08:53，用户明确授权后，已备份会话级权限文件
`~/.minimax/sessions/mvs_247cd541310f49b0b95bd5ef18c1dc00/permission.json`
（备份 `permission.json.bak-2026-12-08-0852`，与原文件逐字节一致），
并**只**移除了针对 `D:\ApexRadio\lib\pages/**` 的那一条 deny 规则；
全局 `~/.minimax/permission.json` 未改动（其 `deny` 本来就是空的，`allow` 已覆盖 `D:\ApexRadio\**`）。
解除后立即在 `lib/pages/` 下做过一次写入探针，写入成功且探针已清理。

## 与 2026-12-07 原方案的差异（实施前补正的六处）

原方案在实施前逐条比对了当前源码，发现六处必须先补正的问题；以下为最终形态，
原方案对应的段落以此为准：

1. **缺少 `domain/calendar.dart` 的 import（阻断级）**。`sessionFingerprint` 与 `contentHash` 定义在
   `lib/domain/calendar.dart:93/134`，`calendar_service.dart` 只是 import 它，Dart 不做再导出。
   原方案的 import 列表缺少这一行，按原样实施会直接编译失败。→ 已补 `import '../domain/calendar.dart';`。
2. **指纹漏掉结束时间**。原方案固定传 `utcEndMillis: null, hasExplicitEnd: false`，
   而服务层的 `dataVersion` 用的是 `session.utcEndMillis` / `session.hasExplicitEnd`（`RaceSession` 两个 getter 都在）。
   后果是「只有结束时间变化」的赛段不会触发自动同步。→ 改为传入真实值，并新增一条测试专门覆盖。
3. **失败即永久跳过**。原方案在 `await` 之前就写 `_lastSyncedFingerprint`，同步抛错后指纹已提交，
   赛程不再变化就永远不再重试。→ 指纹只在同步成功后提交，失败时保留旧指纹，等下一次赛程变化重试。
4. **并发窗口丢更新**。原方案的 `_scheduleSyncRunning` 为 true 时直接 return，
   新指纹却被标记为「已同步」，该次赛程变更就此丢失。→ 用 `_syncPending` 标记，
   本次同步结束后按当前赛程重新计算指纹并补跑一次。
5. **空 catch 触发 lint**。原方案写 `on Object { /*注释 */ }`，是空 catch 块，`empty_catches` 规则会报 analyze 问题。
   → 统一改成 `on Object catch (_) { ... }`。
6. **静默失败**。原方案在壳层吞掉异常，用户完全无感知（无日历权限时最常见）。
   → 新增 `autoSyncError` 参数，失败原因由壳层透传到日历页，以「自动同步未完成」横幅展示。

另有两处按实际代码做了调整并记录在此：

- **日历页的同步入口使用页面自身生效的 `_service`**，而不是 `widget.service`。
  `CalendarPage` 在未注入时也会创建默认服务（`widget.service ?? CalendarService(...)`），
  用 `widget.service` 会让「未注入」时按钮永远不可用；生产路径上壳层始终注入，两者本就是同一个实例。
  因此原方案第 4 节第 3 项测试（`service == null` 时按钮禁用）改为「赛程尚未加载时给出提示」与
  「自动同步失败原因在页面显示」两项。
- **壳层的 service 改为按需创建**（`CalendarService? _calendarService` + getter），
  避免从未打开日历功能时也创建 store；`dispose` 只在确实创建过时才关闭它，并吞掉关闭异常。

## 实施内容

### 一、`lib/pages/main_shell.dart`

新增 import：`dart:async`、`../data/app_store.dart`、`../data/calendar_gateway.dart`、
`../data/calendar_service.dart`、`../data/sqflite_app_store.dart`、`../domain/calendar.dart`、`../domain/race.dart`。

新增字段：

```dart
  CalendarService? _calendarService;
  String? _lastSyncedFingerprint;
  bool _scheduleSyncRunning = false;
  bool _syncPending = false;
  String? _autoSyncError;

  CalendarService get _calendar => _calendarService ??= CalendarService(
        store: SqfliteAppStore(),
        gateway: CalendarGateway(),
      );
```

`initState` 在首次 `load()` **之前**注册监听；`dispose` 注销监听并在创建过 service 时关闭 store：

```dart
    _scheduleController.addListener(_onScheduleChanged);
    // ...
    _scheduleController.removeListener(_onScheduleChanged);
    final calendar = _calendarService;
    if (calendar != null) {
      unawaited(_closeStore(calendar.store));
    }
```

监听与同步（只认 `ScheduleLoadStatus.ready` 的那次通知，控制器在加载前也会通知一次）：

```dart
  void _onScheduleChanged() {
    final data = _scheduleController.data;
    if (data == null) return;
    if (_scheduleController.status != ScheduleLoadStatus.ready) return;
    final fingerprint = scheduleSyncFingerprint(data);
    if (fingerprint == _lastSyncedFingerprint) return;
    unawaited(_runScheduleSync(data, fingerprint));
  }
```

顶层函数（可直接被测试调用）：

```dart
String scheduleSyncFingerprint(SeasonData data) { /* 内容指纹，含真实起止时间 */ }

Future<ScheduleSyncOutcome> syncScheduleForProduction({
  required CalendarService service,
  required SeasonData data,
}) async {
  try {
    await service.store.open();
    final subscriptions = await service.store.subscriptions();
    if (subscriptions.isEmpty) return const ScheduleSyncOutcome.skipped();
    final report = await service.syncSchedule(data);
    return ScheduleSyncOutcome.completed(report);
  } on Object catch (error) {
    return ScheduleSyncOutcome.failed(error.toString());
  }
}
```

`SchedulePage` 由此拿到共享 service 与自动同步失败原因：

```dart
          SchedulePage(
            controller: _scheduleController,
            resultRepository: _resultRepository,
            calendarService: _calendar,
            autoSyncError: _autoSyncError,
          ),
```

### 二、`lib/pages/schedule_page.dart`

构造函数新增 `calendarService` 与 `autoSyncError`，并透传给日历页；
并发会话此前加入的「日历与提醒」入口按钮（key `schedule-open-calendar`）原样保留：

```dart
                  MaterialPageRoute<void>(builder: (_) => CalendarPage(
                    scheduleController: widget.controller,
                    service: widget.calendarService,
                    autoSyncError: widget.autoSyncError,
                  )),
```

### 三、`lib/pages/calendar_page.dart`

构造函数新增 `autoSyncError`；新增「检查赛程变更」按钮与同步结果描述；
页面顶部在 `autoSyncError` 非空时显示「自动同步未完成」横幅。

```dart
  Future<void> _checkScheduleChanges() async {
    final data = widget.scheduleController.data;
    if (data == null) { /* 「赛程尚未加载，请先在赛程页刷新。」 */ }
    if (_syncing) return;
    setState(() => _syncing = true);
    try {
      final report = await _service.syncSchedule(data);
      await _refresh();
      // 「赛程比对完成：新增 N，变更 M；按新赛程重排提醒 K……」
    } on Object catch (error) { /* 展示错误 */ }
  }
```

结果串包含 `added/changed/updatedEvents/rescheduledReminders/expiredReminders/failedReminders/retried/conflicts/disappeared`，
其中「安排失败」与「待重试」必须出现，否则用户看不到平台拒绝与下一轮重试。

## 测试

新增 `test/calendar_production_wiring_test.dart`（9 项）：

| 分组 | 用例 |
|---|---|
| 赛程指纹 | 相同内容的赛程指纹相同 |
| 赛程指纹 | 开赛时间变化时指纹不同 |
| 赛程指纹 | 结束时间变化时指纹不同（覆盖补正第 2 项） |
| 生产同步入口 | 没有订阅时跳过同步，不产生任何安排 |
| 生产同步入口 | 赛程改期后提醒按新赛程重排 |
| 生产同步入口 | 同步失败时返回错误，而不是抛出异常 |
| 日历页的手动同步 | 点击检查赛程变更后提示按新赛程重排提醒 |
| 日历页的手动同步 | 赛程尚未加载时给出提示而不是崩溃 |
| 日历页的手动同步 | 自动同步失败的原因会在页面上显示 |

## 验证证据

- `flutter analyze` → **No issues found**（0 问题）。
- `flutter test` → **231/231 全绿**（实施前基线 222，新增 9）。
- `flutter analyze` → **No issues found**（0 问题）；`flutter test` → **231/231 全绿**（实施前基线 222，新增 9）。
- 未执行任何 Git 操作、未生成真实签名密钥、未改动 `lib/data/**` 业务逻辑与表结构。

### 设备端到端与 APK（2026-12-08 09:2x）

- **APK 重建**：`android\gradlew.bat assembleDebug '-Pkotlin.incremental=false' --no-daemon` → BUILD SUCCESSFUL；
  `D:\ApexRadio\build\app\outputs\flutter-apk\app-debug.apk`
  **254,241,556 B / `8D766BB0B6481C397FEE2B5E0F01B01DA0D4C5CA726501E000F377E6E902D79E`**。
- **端到端**：`integration_test/calendar_production_wiring_e2e_test.dart` 在 Android 16（API 36.1）模拟器上跑真实生产路径
  （真实 `ApexRadioApp` → 真实 `MainShell` → 赛程页刷新 → 指纹判重 → `syncScheduleForProduction` →
  真实 `CalendarService` → 真实 MethodChannel → 真实 AlarmManager），
  实测 `ReminderState.scheduled`、触发时间随新赛程移动、同步记录「新增 0，变更 3，待核实 0，提醒重排 3」，**1/1 通过**。
- **冒烟**：同一 APK 安装并启动，`topResumedActivity=dev.apexradio.apex_radio/.MainActivity`，logcat 无 FATAL / `E/flutter`。
- **未覆盖**：本机模拟器没有可写的系统日历账户，「赛程改期 → 系统日历事件被重写」这一段仍未在设备上验证。

## 实施后仍未做的事（口径同步清单）

PPT 第 6 页工程边界与第 7 页限制卡**目前仍是「尚未接入生产流程」**，这是正确的：
生产接入要等 APK 重建、交付包刷新与 PPT 重新导出完成并验证之后，才可以改口径。

| 顺序 | 文件 | 改动 |
|---|---|---|
| 1 | APK | 用新源码重建 debug APK，记录体积与 SHA-256 |
| 2 | `PROJECT_STATE.md` / `SESSION_HANDOFF.md` | 「尚未接入生产调用流程」改为「已接入生产调用流程」 |
| 3 | `DECISIONS.md` | 已追加 D-037 |
| 4 | `docs/API_CONTRACT.md` | 补充生产同步契约条目 |
| 5 | `DECISIONS.md`（交付包副本）与交付包文档 | 随交付包刷新同步 |
| 6 | PPT 第 6、7 页 | 改为「已接入生产流程」，重新导出 PDF/PNG，更新 `PPT_IMPACT_CHECK.md` |
| 7 | 交付包 | 另存新归档（不覆盖 v1～v6），刷新清单并自校验 |