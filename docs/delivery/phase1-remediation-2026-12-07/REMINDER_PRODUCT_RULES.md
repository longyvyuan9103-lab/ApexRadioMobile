# REMINDER_PRODUCT_RULES —— 多订阅提醒规则（产品规则设计）

日期：2026-12-07（第一阶段整改）  
状态：**已完成设计，未实施**（本轮禁止修改核心日历与提醒业务逻辑）  
范围：`lib/data/calendar_service.dart`、`lib/domain/calendar.dart`、`lib/data/app_database_schema.dart`、`android/.../ReminderBridge.kt`

## 〇、事实前提（本轮实读源码得到）

| 事实 | 证据位置 |
|---|---|
| 订阅粒度为 `season` / `race` / `session` 三级 | `lib/domain/calendar.dart` `enum SubscriptionScope` |
| 订阅写入时把范围展开为具体赛段集合存进 `subscription_event` | `calendar_service.dart` `subscribe()` → `store.linkSubscriptionEvent(...)` |
| `subscription_event` 是多对多，一个赛段可被多个订阅覆盖 | `app_database_schema.dart` 表 `subscription_event(subscription_id, internal_event_id)` |
| `subscriptionsRequiring(internalEventId)` 返回**多个**订阅 id | `lib/data/app_store.dart` 接口定义 |
| 一个赛段最多一个闹钟，主键固定 `rem:<internalEventId>` | `calendar_service.dart` `_reminderId()` |
| Kotlin 侧同一 `reminderId` 复用同一个 `PendingIntent` | `ReminderBridge.kt` `buildPendingIntent`：`PendingIntent.getBroadcast(context, reminderId.hashCode(), intent, FLAG_UPDATE_CURRENT or FLAG_IMMUTABLE)` |
| 一个 `reminderId` 对应一条通知 | `android/.../ApexNotificationReceiver.kt` |
| 当前归属规则：按 `subscriptionId` 字典序取**第一个** `reminderEnabled` 的订阅 | `_reconcileReminders`：`owners..sort()` 后 break |
| 当前触发时刻来源：已有记录用记录自身 `rule`/`leadMinutes`，否则用订阅自身 | `rule = record?.rule ?? owner.reminderRule` |
| `setReminderEnabled` 用新规则**全量覆盖**该订阅覆盖赛段的提醒记录 | `setReminderEnabled` → `scheduleReminders` → `upsertReminder` |

## 一、A 组：订阅与提醒的关系

**A1 一个订阅对应一个赛事环节还是整个周末？** 两种都有。`scope=session` 只对应一个环节；`scope=race` 对应该周末全部环节；`scope=season` 对应该赛季全部环节。订阅写入时展开为具体赛段集合存进 `subscription_event`，运行时永远是「订阅 → 多个赛段」。

**A2 同一环节是否可能被多个订阅覆盖？** **可能且常见。** 用户订阅「2026 赛季」后再单独订阅「巴林站排位赛」，该排位赛即被两个订阅覆盖；数据库结构本身允许多对多。

**A3 是否允许不同订阅设置不同提前量？** **当前允许且无任何提示或冲突检测。** `subscription.lead_minutes` 与 `reminder_rule` 是每订阅字段，`subscription_manage_page.dart:312-345` 允许逐个订阅选择 0/5/10/15/30 分钟。问题不在「允许」，而在于**同一赛段只能有一个闹钟**（`rem:<internalEventId>`），不同提前量必然取舍，而现有实现用**不可解释**的字典序取舍。

**A4 关闭某订阅的提醒后，其他订阅是否继续保留提醒？** **应该保留。** 提醒是用户对某赛段的需求，关闭 A 的提醒不等于取消该赛段提醒，只要还有别的订阅要求提醒。2026-12-07 18:38 的卡片改动已落地此语义（新增 `_anotherSubscriptionKeepsReminder`）。

**A5 取消一个订阅是否影响其他订阅？** **不应该。** 日历侧已有正确实现（`calendar_service.dart:462-464`、`:606-607`：只有无其它订阅需要时才删除本应用创建的事件）；提醒侧本轮已对齐。两侧归属判断必须同语义，否则会出现「日历被删但闹钟还在」或反之。

## 二、B 组：两方案对比

### 方案一：每个订阅独立管理提醒（每订阅一个闹钟）

| 维度 | 评估 |
|---|---|
| 用户偏好隔离 | 好——A 设 30 分钟、B 设 10 分钟互不影响 |
| 通知体验 | **差**——同一赛段最多被 3 个订阅覆盖，会弹 2–3 条相近通知，直接违反「同一赛事环节不会无意义地重复通知用户」 |
| 数据模型改动 | 大——`reminder` 主键要从 `rem:<eventId>` 变成 `rem:<eventId>:<subId>` |
| Kotlin 改动 | 大——`PendingIntent` requestCode 必须含订阅维度，否则两订阅闹钟互相覆盖 |
| 取消精度 | 可做但复杂——取消 A 只能取消 A 的闹钟 |
| 测试影响 | 大——现有 217 项测试多处断言「一个赛段一个闹钟」，需改语义而非改断言 |
| 可靠性风险 | 高——重复通知在课程演示时会被直接看见 |

### 方案二：同一赛事环节合并为一个提醒

| 维度 | 评估 |
|---|---|
| 通知体验 | 好——一个赛段一条通知 |
| 合并规则 | **关键难点**——必须显式、可解释、确定；「字典序取首个」不可接受 |
| 取消后重算 | **必须做**——取消归属者后要重新选举，否则漏提醒 |
| 偏好可见性 | 需补——必须显示「当前生效提前量来自哪个订阅」 |
| 数据模型改动 | 中——`subscription` 需「显式设置」标记与时间；`reminder` 需记归属者与来源 |
| 与现有实现兼容 | 高——「一个赛段一个闹钟」不变，Kotlin 侧 `PendingIntent` 语义不变 |

**结论**：方案一在产品层面不成立（重复通知）；方案二工程可行，但成败完全取决于合并规则是否显式可解释。

## 三、C 组：唯一推荐方案

### 3.1 名称
**「赛段级合并 + 显式优先的归属选举 + 单一闹钟 + 来源可解释」**。

### 3.2 规则定义

**第一步 候选集合**：赛段 S 的候选 = 所有 `subscriptionsRequiring(S)` 中 `reminderEnabled == true` 且 `cancelledAtMillis == null` 的订阅。只开日历不开提醒的订阅**永远不是候选**（2026-12-07 已修复的 APP-01 语义）。

**第二步 归属选举（确定性、可复现、与数据库行序无关）**，依次比较：
1. **显式设置优先**——用户手动改过提前量的订阅（`reminder_rule_explicit == 1`）优先于沿用默认值者；
2. **粒度更细优先**——`session` > `race` > `season`；
3. **最近设置优先**——同为显式设置时 `reminder_rule_updated_at_millis` 较大者胜；
4. **字典序兜底**——仍并列时按 `subscription_id` 升序，保证唯一且可复现（保留现有实现的确定性，但降级为最后一级兜底）。

**第三步 触发时刻**：胜出订阅决定该赛段的规则与提前量；触发时刻 = `新的 utcStartMillis − 提前量`。赛程改期只改时刻、不改提前量（保持 D-023 语义）。

**第四步 重新选举**：任何改变候选集合或候选属性的操作（订阅、取消、开关提醒、改提前量、赛程改期）都必须**重新选举**，而不是「谁改谁说了算」。取消归属者后若无候选则取消闹钟。

**第五步 来源可见**：订阅管理页必须显示「本赛段当前生效提醒：提前 N 分钟（来自 XX 订阅）」；存在其它不同提前量的候选时必须显式提示冲突，不得静默采用其一。

### 3.3 对照六条硬约束

| 约束 | 本方案如何满足 |
|---|---|
| 用户提醒偏好不被静默覆盖 | 归属规则是显式排序（显式设置 > 粒度 > 时间 > 字典序），界面显示来源与冲突提示；不存在「按 id 排序静默取首个」 |
| 取消订阅不留孤儿闹钟 | 取消后重新选举；无候选即取消。已由 `_anotherSubscriptionKeepsReminder` 落地并扩展到 `cancelSubscription` 全链路 |
| 不把 SharedPreferences 当唯一事实来源 | 数据库是唯一期望态；影子副本降级（见 `REMINDER_SELF_HEALING_DESIGN.md`） |
| 同赛段不无意义重复通知 | 一个赛段一个闹钟、一条通知 |
| 取消订阅不影响其它有效订阅 | 候选按赛段重算，其它候选仍在则闹钟保留 |
| 多次同步不产生重复提醒 | 归属选举是纯函数；闹钟按 `rem:<eventId>` 幂等覆盖 |

### 3.4 需要的数据结构调整（当前模型无法完整承载）

**结论：现有模型无法区分「用户显式设置」与「沿用默认值」，也没有记录归属者，必须升级 schema。** `app_database_schema.dart` 当前 `version = 3`，建议升到 **version = 4**：

| 表 | 新增列 | 用途 |
|---|---|---|
| `subscription` | `reminder_rule_explicit INTEGER NOT NULL DEFAULT 0` | 该订阅提前量是否被用户显式设置过 |
| `subscription` | `reminder_rule_updated_at_millis INTEGER NOT NULL DEFAULT 0` | 显式设置时间，用于「最近设置优先」 |
| `reminder` | `owner_subscription_id TEXT` | 该赛段闹钟的归属订阅（可空） |
| `reminder` | `owner_source TEXT NOT NULL DEFAULT 'scope'` | 归属来源：`explicit`/`scope`/`updated`/`fallback`，供界面解释 |
| `reminder` | `inexact INTEGER NOT NULL DEFAULT 0` | 是否为降级后的非精确闹钟 |
| `reminder` | `scheduled_at_millis INTEGER` | 实际安排成功时间，自愈时判断是否需重排 |

迁移要求：与 `AppDatabaseSchema.migrations` 现有写法一致，并**必须配套迁移测试**；
历史数据 `owner_subscription_id` 置空、`owner_source` 置 `'fallback'`，首次同步由归属选举自然纠正；
`reminder_rule_explicit` 历史值统一置 0，即历史订阅一律视为未显式设置，不凭空给用户加优先级。

### 3.5 需要修改的代码位置（设计层面，本轮不实施）

| 文件 | 位置 | 改动 |
|---|---|---|
| `lib/domain/calendar.dart` | `Subscription` | 新增 `reminderRuleExplicit`、`reminderRuleUpdatedAtMillis` |
| `lib/domain/calendar.dart` | `ReminderRecord` | 新增 `ownerSubscriptionId`、`ownerSource`、`inexact`、`scheduledAtMillis` |
| `lib/data/app_store.dart` | 映射 | 读写新列 |
| `lib/data/sqflite_app_store.dart` | `_subscriptionValues`/`_reminderValues` | 读写新列 |
| `lib/data/app_database_schema.dart` | `version`/`migrations` | v3 → v4 + 迁移语句 |
| `lib/data/calendar_service.dart` | `_reconcileReminders` | 用归属选举替换 `owners..sort()` 取首个 |
| `lib/data/calendar_service.dart` | `setReminderEnabled` | 标记 `explicit=1` 并更新时间；**不再全量覆盖**其它订阅赛段的记录 |
| `lib/data/calendar_service.dart` | `cancelSubscription`/`_cancelRemindersOf` | 取消后按候选集合重新选举，而非直接删除 |
| `lib/pages/subscription_manage_page.dart` | 提醒选项区 | 显示生效来源与冲突提示（`lib/pages/**` 本轮禁止修改，列入下批次） |
| `android/.../ReminderBridge.kt` | `scheduleReminders` 返回值 | 回传「非精确闹钟」标记（Kotlin 本轮禁止修改） |

### 3.6 明确不做的事
- 不把「每订阅一个闹钟」作为实现目标；
- 不允许在归属选举里用「按 id 排序了事」的简化，除非它只是最后一级兜底；
- 不允许在没有 `owner_source` 的情况下展示「当前生效提醒」；
- 本轮**不实施**以上任何一条：任务书禁止修改核心日历与提醒业务逻辑与数据库表结构。

## 四、仍待用户确认
1. **粒度优先 vs 显式优先的次序**：本方案「显式设置」优先于「粒度更细」。若认为「赛季订阅上显式设 30 分钟」应高于「单场订阅沿用默认 10 分钟」，本方案成立；反之需调换。**默认按本方案执行。**
2. **冲突提示强度**：只提示，还是保存时二次确认。**默认只提示，不阻断。**
3. **是否接受否决方案一**：本文件论证「一赛段多闹钟」不可取，需你确认接受。