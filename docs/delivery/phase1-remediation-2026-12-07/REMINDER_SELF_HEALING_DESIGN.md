# REMINDER_SELF_HEALING_DESIGN —— 闹钟一致性与自愈机制设计

日期：2026-12-07（第一阶段整改）  
状态：**已完成设计，未实施**（本轮禁止修改数据库表结构与 Kotlin 提醒实现）

## 〇、问题陈述

当前三处状态各自独立、互不校验：
- 应用数据库 `reminder` 表：业务记录（`triggerUtcMillis`、`state`、`rule`）；
- `SharedPreferences`（`apex_reminders` / key `apex_reminder_shadow`）：Kotlin 维护的影子副本；
- Android `AlarmManager`：真实存在的系统闹钟。

`ReminderBridge.rescheduleAll()` **只读影子副本**，完全不读数据库，也没有任何「查询系统现存闹钟」的能力。
因此三者一旦失配（进程在写库后被杀、用户清除闹钟、`cancelReminders` 中途失败、影子副本被系统清理），
**既检测不到也修不好**。

## 一、Android 系统限制核查（依据官方文档与实际实现）

### 1.1 AlarmManager 是否支持可靠地查询所有已创建闹钟？

**不支持。** `AlarmManager` 的公开 API 中没有任何列出已排期闹钟的方法（参考 
`https://developer.android.com/reference/android/app/AlarmManager`）。
社区结论一致：「没有办法从 API 查询某个闹钟是否已设置」，可用手段只有 `adb shell dumpsys alarm`——
**那是调试命令，不是应用可用的 API**（`https://stackoverflow.com/questions/4556670`）。

**设计含义**：不能设计「查询差异 → 修补差异」的自愈，只能设计「**按期望态重建**」的自愈。

### 1.2 PendingIntent 是否可以直接用于判断实际闹钟是否存在？

**只能做必要非充分的近似，不能作为权威判据。**
`PendingIntent.FLAG_NO_CREATE` 的官方语义是：若描述的 PendingIntent 不存在则返回 null 而不创建
（`https://developer.android.com/reference/android/app/PendingIntent`，常量 `FLAG_NO_CREATE`）。
但**「PendingIntent token 存在」不等于「闹钟已排期」**：调用 `alarmManager.cancel(pendingIntent)` 取消闹钟后，
token 仍可能存在（除非用 `FLAG_CANCEL_CURRENT` 取消 token 本身）。

**设计含义**：可以把 `FLAG_NO_CREATE` 探测作为**诊断信号**（例如给用户提示「系统闹钟可能已被清除」），
但**不能把它写进恢复逻辑的判据**。恢复必须走「无条件重排期望集合」。

### 1.3 Android 重启后的闹钟恢复机制

设备重启后系统闹钟会被清除，应用必须自行重新登记（`AlarmManager` 参考文档「调度闹钟」章节；
背景广播指南 `https://developer.android.com/develop/background-work/background-broadcasts` 说明 `BOOT_COMPLETED` 的投递时机）。
本工程**已经**具备这条链路：`AndroidManifest.xml` 声明 `RECEIVE_BOOT_COMPLETED`，
`ApexReminderReceiver` 监听 `BOOT_COMPLETED` / `TIME_SET` / `TIMEZONE_CHANGED` / `MY_PACKAGE_REPLACED`。

**缺口**：receiver 触发时读的是影子副本，不是数据库（见 1.1 的设计含义）。

### 1.4 Android 12 及以上的精确闹钟权限变化

- `SCHEDULE_EXACT_ALARM` 在 Android 12 引入；**Android 14 起，对以 API 33+ 为目标平台的新安装应用默认拒绝**
  （日历/闹钟类应用可声明 `USE_EXACT_ALARM`，安装时授予）
  （`https://developer.android.com/about/versions/14/changes/schedule-exact-alarms`）；
- 官方要求：安排精确闹钟前先调用 `AlarmManager.canScheduleExactAlarms()`，
  并监听 `AlarmManager.ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED` 广播以便用户授权后恢复精确能力；
- 未获授权时 `setExactAndAllowWhileIdle()` 抛 `SecurityException`，官方建议降级为 `setAndAllowWhileIdle()`。

本工程现状：`ReminderBridge.setAlarm()` 已实现「有权限用精确、否则降级为非精确并返回 `exact=false`」，
`ReminderBridge.canScheduleExactAlarms()` 已存在，`PermissionsBridge` 已暴露 `requestExactAlarmPermission`。
**缺口 1**：降级结果没有回传到数据库（`ReminderRecord` 无 `inexact` 字段），UI 不知道这条提醒可能延迟；
**缺口 2**：没有监听 `ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED`，用户重新授权后不会自动恢复精确闹钟。

### 1.5 Android 13 及以上的通知权限变化

Android 13（API 33）起，发送通知需要运行时权限 `POST_NOTIFICATIONS`
（`https://developer.android.com/develop/ui/compose/notifications/notification-permission`）。
本工程**已声明** `POST_NOTIFICATIONS`（`AndroidManifest.xml`），`PermissionsBridge` 已实现申请与状态查询。

**缺口**：若用户撤销通知权限，**闹钟仍会按时触发**，但通知被系统丢弃——用户表现为「提醒没响」，而系统显示一切正常。
当前实现没有任何提示，必须靠 UI 层显式说明。

### 1.6 版本差异小结

| 版本 | 关键差异 | 本工程现状 |
|---|---|---|
| API 24（minSdk） | `PendingIntent` 无需 `FLAG_IMMUTABLE` | 已按 `Build.VERSION_CODES.M` 分支处理 |
| API 26 | 通知渠道必须先创建 | `ensureChannel()` 已处理 |
| API 31/33（Android 12/13） | 精确闹钟成为特殊权限；通知运行时权限 | `canScheduleExactAlarms()`、`POST_NOTIFICATIONS` 申请已实现 |
| API 34（Android 14） | `SCHEDULE_EXACT_ALARM` 默认拒绝（新安装、target 33+） | 已声明权限 + 降级处理；**缺权限状态变化监听** |

## 二、数据职责重新定义（4.2 回答）

| 层 | 职责 | 是否事实来源 |
|---|---|---|
| **应用数据库 `reminder` 表** | 保存**期望态**：这个赛段应该在什么时候响、用什么规则、归属哪个订阅、当前是否 scheduled | **是，唯一事实来源** |
| **数据库 `reminder_tombstone` 表（新增）** | 保存**已取消但可能仍残留在系统上**的 `reminderId`，用于发出取消指令 | 是（清理意图的事实来源） |
| **SharedPreferences 影子副本** | 降级为**数据库的镜像缓存**，只用于「系统事件瞬间（用户还没打开 App）也能重建闹钟」 | **否**；由 Dart 每次变更后同步刷新，App 启动时以数据库为准纠正 |
| **AlarmManager** | 执行端：真实闹钟 | 实际执行状态，但不作为业务判据 |
| **`ReminderBridge`** | 只做两件事：按给定集合排期、按给定 id 取消。**不再自行决定「应该有哪些闹钟」** | 否 |
| **`ApexReminderReceiver`** | 在系统事件时触发「按镜像缓存即时重建」（Tier 1） | 否 |

**关键变化**：把「影子副本 = 事实来源」改成「**数据库 = 事实来源，影子副本 = 缓存**」，
并把自愈从「按影子修补」改成「**按数据库期望态重建**」。

## 三、自愈分级

- **Tier 1（系统事件即时恢复，秒级，无需打开 App）**：`BOOT_COMPLETED` / `TIME_SET` / `TIMEZONE_CHANGED` / `MY_PACKAGE_REPLACED`
  → `ApexReminderReceiver` → 用镜像缓存重建。**best-effort**：镜像可能滞后于数据库（进程被杀在写库之后），
  因此 Tier 1 之后必须由 Tier 2 纠正。
- **Tier 2（完整对账，以数据库为准，App 启动与每次同步后）**：
  1. 读数据库得到期望集合 `E = { reminderId → trigger, rule, … | state == scheduled }`；
  2. 读墓碑集合 `T`；
  3. **无条件重排** `E`（同一 `PendingIntent` + `FLAG_UPDATE_CURRENT` 覆盖，天然幂等）；
  4. **无条件取消** `T` 中的 id，然后清空墓碑；
  5. 把 `E` 回写为新的镜像缓存。
  **注意：不需要「检测差异」**——因为无法枚举系统闹钟，「有差异」只能靠「重建后即一致」来保证。
- **Tier 3（权限恢复）**：监听 `ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED`；
  用户重新授权精确闹钟权限后，对 `inexact = 1` 的记录重排为精确闹钟。
  通知权限被撤销时不做技术动作，只更新 UI 提示。

## 四、场景矩阵（4.3 逐项回答）

| 场景 | 触发时机 | 检查的数据 | 修复动作 | 失败处理 | 是否重试 | 是否提示用户 |
|---|---|---|---|---|---|---|
| 1 手机重启 | `BOOT_COMPLETED` → Tier 1；下次启动 → Tier 2 | 镜像缓存（Tier 1）／数据库期望态（Tier 2） | 按集合重建闹钟 | 逐条记录失败并写 `failed` | 是，下次 Tier 2 | 否（静默恢复） |
| 2 应用更新 | `MY_PACKAGE_REPLACED` → Tier 1；启动 → Tier 2 | 同上 | 同上 | 同上 | 是 | 否 |
| 3 系统清理/取消闹钟 | 下次启动 → Tier 2 | 数据库期望态 | **无条件重排期望集合**，被清除的闹钟会被重新建立 | 同上 | 是 | 否 |
| 4 应用进程被杀 | 下次启动 → Tier 2 | 数据库期望态 | 同上 | 同上 | 是 | 否 |
| 5 DB 有记录但系统无闹钟 | Tier 2 | 数据库期望态 | 无条件重排 → 自动恢复 | 同上 | 是 | 否 |
| 6 镜像有但 DB 已失效 | Tier 2 | 镜像 vs 数据库 | 以数据库为准重排；镜像收缩到数据库内容 | 同上 | 是 | 否 |
| 7 系统有闹钟但 DB 已删 | 取消订阅/关闭提醒时写墓碑 → Tier 2 取消 | 墓碑集合 | 取消墓碑 id 并清空墓碑 | 同上 | 是 | 否 |
| 8 用户取消订阅 | 立即（同步路径） | 该赛段的候选订阅集合 | 取消该赛段闹钟（仅当无其它提醒候选）→ 删记录 → 写墓碑 | 平台拒绝 → 保留墓碑 | 是 | 否 |
| 9 用户关闭提醒 | 立即（同步路径） | 同上 | 同上 | 同上 | 是 | 否 |
| 10 用户修改提前量 | 立即（同步路径） | 归属选举结果 | 按新提前量重排（覆盖同一 PendingIntent） | 平台拒绝 → `failed` | 是 | 否 |
| 11 赛程开始时间改变 | 同步路径 `_reconcileReminders` | 新 `utcStartMillis` + 既有规则 | 重排；新时刻已过 → 取消 + `expired` | 平台拒绝 → `failed` | 是 | 否 |
| 12 用户撤销通知权限 | 权限页 / 每次进入日历页检查 | `notifications` 权限状态 | **不改动闹钟**；把状态写进 DB 供 UI 使用 | 不适用 | 不适用 | **是**：明确提示「通知权限未开启，提醒不会弹出」 |
| 13 用户撤销精确闹钟权限 | 排期时 | `canScheduleExactAlarms()` | 降级为 `setAndAllowWhileIdle`，写 `inexact = 1` | `SecurityException` 已捕获 | 是 | **是**：提示「提醒可能延迟」 |
| 13b 用户重新授权精确闹钟权限 | `ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED` | `inexact = 1` 的记录 | 重排为精确闹钟并清 `inexact` | 失败 → 保留 `inexact` | 是 | 否 |
| 14 重复执行恢复 | 每次 Tier 2 | 同上 | 幂等：同 `reminderId` 覆盖同一 `PendingIntent`，不产生第二个闹钟；通知 id 固定为 `reminderId.hashCode()`，同 id 覆盖不重复 | 不适用 | 不适用 | 否 |

## 五、最终设计（4.5 逐项）

### 5.1 数据模型（需要 schema v4）

- `reminder`（期望态）新增：`owner_subscription_id`、`owner_source`、`inexact`、`scheduled_at_millis`（详见 `REMINDER_PRODUCT_RULES.md` §3.4）；
- **新增表** `reminder_tombstone(reminder_id TEXT PRIMARY KEY, internal_event_id TEXT NOT NULL, tombstoned_at_millis INTEGER NOT NULL)`；
- 迁移必须配套迁移测试（新增 `test/app_database_migration_test.dart`）。

### 5.2 状态转换

```
（无记录）──subscribe/sync──> scheduled
   scheduled ──赛程改期──> scheduled（trigger 变更，同 id 覆盖）
   scheduled ──触发──> fired
   scheduled ──取消/关闭提醒/订阅取消──> （删记录 + 写 tombstone）
   scheduled ──新时刻已过──> expired
   scheduled ──平台拒绝──> failed ──下次同步──> scheduled
   failed ──持续失败 N 次──> failed（并向用户提示）
```

`cancelled` 现有枚举值保留语义，但**取消时不再写 `cancelled` 行**，改为「删行 + 墓碑」，避免出现「有记录但不再期望」的中间态。

### 5.3 唯一标识策略

- 业务 id：`reminderId = "rem:<internalEventId>"`（一赛段一闹钟，与产品规则一致）；
- 平台 id：`PendingIntent` requestCode = `reminderId.hashCode()`（现状）；
  **建议下一批次改为**基于 `internalEventId` 内容哈希的稳定 int，以消除 Java `hashCode()` 碰撞风险（APP-05）；
- 通知 id：`manager.notify(reminderId.hashCode(), ...)`（现状）→ 同 id 覆盖，天然不重复。

### 5.4 创建 / 更新 / 取消流程

- 创建：归属选举 → 计算触发时刻 → `gateway.scheduleReminders` → 成功则写 `reminder`（`state=scheduled`、`inexact` 取平台返回值）+ 刷新镜像；失败写 `state=failed`；
- 更新：同一 `reminderId` 再次 `scheduleReminders` → `FLAG_UPDATE_CURRENT` 覆盖同一 `PendingIntent` → 天然幂等；
- 取消：`gateway.cancelReminders` → 成功则删 `reminder` 行并写 `reminder_tombstone`；失败则保留行与状态，等待 Tier 2 重试。

### 5.5 重启恢复流程
Tier 1（receiver，秒级）：用镜像缓存重建 → 重建成功后把结果回报给 Dart（可选）。
Tier 2（App 启动 / 每次同步后）：以数据库为准无条件重排期望集合 + 取消墓碑集合 + 刷新镜像。

### 5.6 权限恢复流程
- 精确闹钟权限变化 → 接收 `ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED` → 重排 `inexact = 1` 的记录；
- 通知权限变化 → 更新 DB/UI 状态，**不改动闹钟**（闹钟仍触发，通知被系统丢弃属于系统行为，需产品上明确告知）。

### 5.7 异常恢复流程
任何 `scheduleReminders` / `cancelReminders` 的平台异常 → 该条记录写 `state=failed` + `last_result` + `last_attempt_millis` → 下轮同步与 Tier 2 重试；连续失败达阈值时在日历页提示。

### 5.8 幂等策略
- 排期幂等：同 `reminderId` + `FLAG_UPDATE_CURRENT` → 覆盖同一 `PendingIntent`，重复调用不产生第二个闹钟；
- 取消幂等：`cancelReminders` 对不存在的 id 无副作用；
- 通知幂等：通知 id 固定，重复触发不会叠加通知；
- 墓碑幂等：同一 `reminderId` 的墓碑行用 `INSERT OR REPLACE`，取消后清空；
- **禁止**在恢复流程中「先删后建」，必须直接覆盖，避免中间窗口丢闹钟。

### 5.9 核心保证
**即使系统闹钟与本地数据完全失配，只要数据库中的期望态是可信的，Tier 2 就能在不依赖任何「查询系统闹钟」能力的前提下，
把系统状态重建到与期望态一致。** 这正是本设计与「依赖影子副本修补」的根本差别。

## 六、需要修改的位置（本轮不实施）

| 文件 | 改动 | 备注 |
|---|---|---|
| `lib/data/app_database_schema.dart` | v4 + `reminder_tombstone` 表 + 新列 | 本轮禁止改表结构 |
| `lib/domain/calendar.dart` | `ReminderRecord` 新字段、`ReminderTombstone` 模型 | |
| `lib/data/app_store.dart` / `sqflite_app_store.dart` | 新列读写 + 墓碑 CRUD | |
| `lib/data/calendar_service.dart` | 新增 `reconcileReminderState()`（Tier 2）；取消路径写墓碑 | 核心业务逻辑，本轮禁止 |
| `lib/data/calendar_gateway.dart` | 新增 `rescheduleFromSnapshot()`（一次性下发期望集合 + 墓碑） | |
| `android/.../ReminderBridge.kt` | `rescheduleAll()` 改为「接收下发的期望集合」；新增 `listScheduledIds()`（`FLAG_NO_CREATE` 探测，仅诊断） | Kotlin 本轮禁止修改 |
| `android/.../ApexReminderReceiver.kt` | 增加 `ACTION_SCHEDULE_EXACT_ALARM_PERMISSION_STATE_CHANGED` 分支 | |
| `android/app/src/main/AndroidManifest.xml` | 无需新增权限（`RECEIVE_BOOT_COMPLETED`、`SCHEDULE_EXACT_ALARM`、`POST_NOTIFICATIONS` 已声明） | |

## 七、仍待用户确认
1. **共享副本是否保留**：本设计保留它但降级为缓存，理由是「用户不打开 App 也能在重启后恢复」；
   若接受「必须打开 App 才恢复」，可以彻底删除影子副本与 Tier 1，模型更简单但恢复更慢。**默认保留（降级）。**
2. **通知权限被撤销时的产品口径**：本设计选择「技术上不动、UI 明确提示」。
3. **墓碑保留时长**：建议成功取消后立即清空，仅保留「取消失败」的条目直到重试成功。