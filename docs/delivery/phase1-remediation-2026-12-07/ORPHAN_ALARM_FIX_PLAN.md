# ORPHAN_ALARM_FIX_PLAN —— 取消订阅与孤儿闹钟（完整调用链 + 场景矩阵）

日期：2026-12-07（第一阶段整改）  
状态：**链路已实读追踪；一处修复已落地并测试通过；其余为设计，未实施**

## 一、完整调用链（本轮实读源码确认）

### 1.1 `cancelSubscription(subscriptionId)`
```
├─ 读 subscription（不存在则 return）
├─ _scopeSnapshotsOfSubscription / required = subscriptionEventIds(subscriptionId)
├─ 遍历 calendar_event_links：
│   ├─ customAppPackage != appPackage → 跳过（不是本应用创建的）
│   ├─ systemEventId == null → 跳过（从未创建成功）
│   ├─ others.any((id) => id != subscriptionId) → 保留事件（其它订阅仍需要）
│   └─ 否则加入 eventIds / obsolete
├─ gateway.deleteEvents(eventIds)   → store.deleteCalendarEventLink → unlinkSubscriptionEvent
├─ 遍历 store.reminders()：
│   ├─ !required.contains(reminder.internalEventId) → 跳过
│   ├─ stillRequired = _anotherSubscriptionKeepsReminder(...)   ← 2026-12-07 已修复
│   ├─ stillRequired → 保留闹钟
│   └─ 否则 owned
├─ gateway.cancelReminders(owned) → store.deleteReminder
└─ store.cancelSubscription(subscriptionId, now)
```

### 1.2 `setReminderEnabled(id, enabled: false)`
`upsertSubscription` → `_scopeSnapshotsOfSubscription` → `_cancelRemindersOf(subscription)`（内部同样调用 `_anotherSubscriptionKeepsReminder`）→ return。**不触碰系统日历**。

### 1.3 `setCalendarEnabled(id, enabled: false)`
`_removeCalendarEventsOf`：只处理系统日历事件与映射，**完全不触碰本地闹钟**（两个子系统独立，符合设计）。

### 1.4 `confirmDisappearedCancellation(internalEventId)`
删本应用创建的日历事件 → 遍历该赛段 `reminder` → `cancelReminders` → `deleteReminder`。此路径**不检查其它订阅**：赛段已从来源消失并经用户确认取消，连带清掉该赛段提醒是合理的，需在文档中固定此语义。

### 1.5 `_reconcileReminders(incoming)`
按赛段重算触发时刻；新时刻已过 → 取消旧闹钟 + 标记 `expired`；平台拒绝 → 标记 `failed` 待下轮重试。不改变订阅集合，故不涉及归属选举。

## 二、2026-12-07 已落地的修复（卡片改动，本轮复核确认）

**新增** `lib/data/calendar_service.dart:631-644`：
```dart
Future<bool> _anotherSubscriptionKeepsReminder(
  String internalEventId,
  String subscriptionId,
) async {
  final others = await store.subscriptionsRequiring(internalEventId);
  for (final id in others) {
    if (id == subscriptionId) continue;
    final subscription = await store.subscription(id);
    if (subscription == null || !subscription.isActive) continue;
    if (!subscription.reminderEnabled) continue;
    return true;
  }
  return false;
}
```

**接入点两处**：`cancelSubscription` 内 `:484`；`_cancelRemindersOf` 内 `:657`。

**语义变化**：判断条件由「是否还有别的订阅覆盖该赛段」改为
「是否还有别的**开启了提醒且未取消**的订阅覆盖该赛段」。只开日历不开提醒的订阅不再能让闹钟存活。

**验证**：`test/calendar_reminder_ownership_test.dart`（2026-12-07 18:39 新建，4 项）覆盖「取消订阅」「关闭提醒」两条路径 × 「有/无其它提醒订阅」，并断言日历事件不被误删（`platform.deleted` 为空）。
本轮复跑：`flutter analyze` → `No issues found! (ran in 71.4s)`；`flutter test` → **`00:16 +217: All tests passed!`**（总数由 213 升至 217）。

## 三、十个场景的期望行为矩阵

状态：**已实现**＝当前代码满足且有测试；**待实现**＝需按本表改造。

| # | 场景 | 数据库应保留什么 | 系统日历 | 系统闹钟 | 重复通知 | 恢复机制 | 状态 |
|---|---|---|---|---|---|---|---|
| 1 | 取消唯一订阅 | 删 `subscription`、其 `subscription_event`、该赛段 `reminder`（无其它所有者时） | 删本应用创建的事件 | 取消 | 否 | 期望态已无该赛段，不再重建 | **已实现** |
| 2 | 取消多个订阅之一 | 该订阅行与其 `subscription_event` 删；赛段级 `reminder` 按候选集合决定 | 仍有订阅需要则**保留** | 仍有提醒候选则**保留**，否则取消 | 否 | 按数据库期望态重建 | **已实现**（`:484`） |
| 3 | 取消**最后一个**开启提醒的订阅 | 同上 | 同上 | **必须取消**，即使仍有只开日历的订阅覆盖该赛段 | 否 | 期望态已无提醒所有者 | **已实现**（本轮修复） |
| 4 | 取消一个**关闭提醒**的订阅 | 该订阅行与其 `subscription_event` 删 | 无其它订阅需要才删事件 | **完全不触碰任何闹钟** | 否 | 无影响 | **已实现** |
| 5 | 其他订阅仍开启提醒 | 该赛段 `reminder` 保留 | 保留 | 保留 | 否 | 保留 | **已实现** |
| 6 | 用户修改提前提醒分钟数 | 该订阅 `lead_minutes`/`reminder_rule` 更新；**若该赛段归属者是别的订阅，则不改该赛段 `reminder` 记录** | 无影响 | 仅当本订阅是归属者时重排该赛段闹钟 | 否 | 归属者变更后按新规则重算 | **待实现**（现 `setReminderEnabled` 全量覆盖，与 `REMINDER_PRODUCT_RULES.md` §3.2 冲突） |
| 7 | 关闭提醒但保留日历订阅 | 无其它提醒候选时删该赛段 `reminder` | 日历事件**保留** | 取消 | 否 | 无提醒则不重建 | **已实现** |
| 8 | 关闭日历但保留提醒 | 删 `calendar_event_link` | 日历事件删除 | 闹钟**保留** | 否 | 期望态仍有提醒 → 重建 | **已实现** |
| 9 | 取消全部订阅 | 所有 `subscription` 取消、`subscription_event` 清空、所有 `reminder` 删除 | 本应用创建的事件全删 | 全取消 | 否 | 无订阅则不重建 | **已实现** |
| 10 | 重新订阅同一赛事环节 | 复用同一 `subscription_id`（`upsertSubscription` 更新而非重复插入），重建 `subscription_event` | 按 `calendarEnabled` 写入 | 按归属规则重算；幂等，不产生第二条闹钟 | 否 | 按数据库期望态重建 | **待实现**（当前靠 `rem:<eventId>` 主键 + `ConflictAlgorithm.replace` 达成幂等，但归属规则未按新方案选举） |

## 四、明确禁止引入的行为
- **不得误删其它订阅创建的日历事件或提醒**——日历侧有 `customAppPackage` + `others.any(...)` 双重保护，提醒侧有 `_anotherSubscriptionKeepsReminder`，两者强度必须对等；
- **不得因为一个订阅被取消就删掉整个赛段的提醒**——只要还有提醒候选就必须保留；
- **不得在用户关闭提醒时连带关闭日历**——两个子系统独立；
- **不得把「记录存在」当作「闹钟存在」**——见 `REMINDER_SELF_HEALING_DESIGN.md`；
- **不得在本轮实施上述未实施项**——任务书禁止修改核心日历与提醒业务逻辑与数据库表结构。

## 五、仍待用户确认
1. 场景 6 与 10 的期望行为依赖归属选举规则，需先确认 `REMINDER_PRODUCT_RULES.md` 第三节的推荐方案；
2. `confirmDisappearedCancellation`「不检查其它订阅」这一语义是否保留——本文件建议保留并写入文档（赛段已由用户确认取消）；
3. 是否需要在用户取消订阅时提示「该赛段的提醒来自另一个订阅，已保留」——建议在接入生产流程那一批（改 `lib/pages/**`）一并处理。