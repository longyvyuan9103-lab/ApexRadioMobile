# REMINDER_TEST_PLAN —— 日历与提醒测试方案

日期：2026-12-07（第一阶段整改）  
状态：**已完成设计，未实施**（任务书要求「在方案确认之前，不要擅自大规模修改测试和源码」）

## 〇、当前基线（本轮实跑）

```
flutter analyze  → No issues found! (ran in 71.4s)
flutter test    → 00:16 +217: All tests passed!
```

| 项 | 数值 | 说明 |
|---|---|---|
| 全量测试 | **217** | 上一轮 213，本轮「孤儿闹钟」卡片新增 4 项（`test/calendar_reminder_ownership_test.dart`） |
| 其中日历与提醒专项 | **75** | 71 + 4，**包含在 217 之内，不重复相加** |
| 原生集成测试 | 8 条 | `integration_test/` 三个文件；**本轮未重新执行**，沿用上一轮记录（均在模拟器） |

**口径提醒（已闭合）**：本文件初稿记录的「PPT 第 7 页仍写 213 / 71，待下一版同步」已完成 —— 第三轮（2026-12-07 21:08）
经用户授权更新为 **217 / 75**，见 `DECISIONS.md` D-029 与 `PHASE1_BASELINE_FIX_REPORT.md` 第九节。

## 一、多订阅测试（6.1）

统一前置：用 `MemoryAppStore` + `FakeCalendarPlatform`（现有替身），构造固定赛季与两个订阅
（`sub:session:...` 与 `sub:season:2026`）。建议新文件 `test/calendar_multi_subscription_test.dart`。

| 编号 | 用例 | 关键断言 | 层级 |
|---|---|---|---|
| MS-01 | 两个订阅对同一赛段设置不同提前量 | 归属选举选出**预期胜者**；闹钟触发时刻 = 胜者提前量；`reminder.owner_source` 符合预期 | Dart 单元 |
| MS-02 | 一个订阅关闭提醒 | 该赛段的闹钟按剩余候选决定：仍有提醒候选则保留，否则取消；`reminder` 记录相应存在或删除 | Dart 单元 |
| MS-03 | 一个订阅被取消 | 同 MS-02，且**其它订阅的日历事件不被删除**（`platform.deleted` 为空） | Dart 单元 |
| MS-04 | 多个订阅同时取消 | 全部相关闹钟被取消，`reminder` 表无残留，`reminder_tombstone` 有对应条目 | Dart 单元 |
| MS-05 | 修改其中一个订阅的提前量 | 若它是该赛段归属者 → 闹钟重排到新时刻；若不是 → **该赛段闹钟时刻不变**，且订阅字段已更新 | Dart 单元 |
| MS-06 | 重新订阅同一赛事环节 | `subscription` 不产生重复行（`upsertSubscription` 更新）；闹钟不重复；时刻按新规则 | Dart 单元 |
| MS-07 | 多次重复同步 | 连续 10 次 `syncSchedule` 后，`platform.scheduled` 调用次数不增长，`rescheduledReminders` 为空 | Dart 单元 |
| MS-08 | 显式设置优先于粒度更细 | 赛季订阅显式设 30 分钟、单场订阅沿用默认 10 分钟 → 胜者是赛季订阅 | Dart 单元 |
| MS-09 | 同为显式设置时最近者优先 | 两个订阅都显式设置 → 胜者是 `reminder_rule_updated_at_millis` 较大者 | Dart 单元 |
| MS-10 | 归属者被取消后重新选举 | 取消胜者 → 闹钟按剩余候选重排到新胜者的提前量（不是简单删除） | Dart 单元 |

## 二、系统一致性测试（6.2）

建议新文件 `test/calendar_reminder_consistency_test.dart`（Dart 侧）与 `integration_test/reminder_self_healing_test.dart`（原生侧）。

| 编号 | 用例 | 关键断言 | 层级 |
|---|---|---|---|
| SC-01 | 数据库有记录、系统闹钟不存在 | Tier 2 重排后 `platform.scheduled` 收到该 `reminderId` | Dart 单元 + 集成 |
| SC-02 | 系统闹钟存在、数据库无记录 | 该 id 出现在墓碑集合 → 取消指令被发出，墓碑清空 | Dart 单元 + 集成 |
| SC-03 | 影子记录与数据库不一致 | 以数据库为准：镜像被重写为数据库内容；影子多出的 id 进入墓碑 | Dart 单元 |
| SC-04 | 重启后恢复 | `BOOT_COMPLETED` → Tier 1 重建；随后 Tier 2 与数据库一致 | **模拟器集成** |
| SC-05 | 应用更新后恢复 | `MY_PACKAGE_REPLACED` 同上 | **模拟器集成** |
| SC-06 | 权限撤销后恢复 | 撤销 `SCHEDULE_EXACT_ALARM` → 排期降级为非精确，`reminder.inexact == 1`，`last_result` 标注可能延迟 | Dart 单元 + 模拟器 |
| SC-07 | 权限重新授予后恢复 | 重新授权后 `inexact` 记录被重排为精确闹钟，`inexact` 清零 | **模拟器集成** |
| SC-08 | 闹钟创建失败后重试 | 平台抛异常 → `state=failed`；下一轮同步重试成功 → `state=scheduled` | Dart 单元 |
| SC-09 | 闹钟取消失败后重试 | 取消抛异常 → 记录仍存在且保持可重试状态；墓碑保留 | Dart 单元 |
| SC-10 | 通知权限被撤销 | 闹钟仍排期；UI/状态能表达「通知权限未开启」 | Dart 单元 + 模拟器 |

## 三、幂等测试（6.3）

| 编号 | 用例 | 关键断言 | 层级 |
|---|---|---|---|
| ID-01 | 同一恢复流程连续执行 10 次 | 不创建重复闹钟：`platform.scheduled` 中同一 `reminderId` 始终只有一个 | Dart 单元 |
| ID-02 | 连续恢复不产生重复通知 | 通知 id 固定为 `reminderId.hashCode()`，同 id 覆盖 | **模拟器集成**（检查通知栏数量） |
| ID-03 | 连续恢复不删除其它有效订阅的闹钟 | 断言其它订阅赛段的 `reminderId` 不出现在 `platform.cancelled` | Dart 单元 |
| ID-04 | 连续恢复不覆盖用户提醒偏好 | 恢复后 `reminder.rule` / `lead_minutes` 与恢复前完全一致 | Dart 单元 |
| ID-05 | 恢复不产生中间空窗 | 恢复流程**不得先删后建**：断言 `platform.cancelled` 中不含随后又被 `platform.scheduled` 的同一 id | Dart 单元 |

## 四、测试分层与效力边界（6.4）

| 层 | 工具 | 能证明什么 | **不能**证明什么 |
|---|---|---|---|
| 1 Dart 单元测试 | `flutter test`，纯函数 + 替身 | 业务规则、归属选举、幂等、状态机 | 不触碰真实 CalendarProvider / AlarmManager |
| 2 Repository / 数据库测试 | `sqflite_common_ffi` 或真实设备上的 `SqfliteAppStore` | SQL 正确性、迁移正确性 | 不证明平台闹钟行为 |
| 3 MethodChannel 测试 | `FakeCalendarPlatform`（现有替身） | 通道契约、参数与返回映射 | **不证明 Kotlin 实现正确** |
| 4 Android Kotlin 单元测试 | `android/app/src/test/`（JVM + Robolectric 或纯单测） | `ReminderBridge` 的影子读写、`PendingIntent` requestCode 计算、降级分支 | 不证明真实系统闹钟存在 |
| 5 模拟器集成测试 | `integration_test/`（`adb` + 模拟器） | 真实 MethodChannel → Kotlin → 系统 API 链路；`dumpsys alarm` 可验证闹钟 | **不证明物理真机与国产系统行为** |
| 6 真机验证 | 用户自己的 Android 手机 | 真实设备上的安装、提醒响铃、通知权限、重启恢复 | 未覆盖的机型与系统版本仍属未知 |

**硬性口径（写入所有测试报告）**：
1. **Mock 测试通过 ≠ Android 系统实际行为通过。** 现有 75 项日历与提醒测试**全部基于替身**，
   必须在报告里显式写明；
2. **模拟器通过 ≠ 物理真机通过。** 历轮集成测试均在模拟器执行；
3. **本轮未重新执行 `integration_test/`**，报告不得把上一轮结果写成本轮结果；
4. 涉及真实闹钟存在性的断言，只能用 `adb shell dumpsys alarm`（**诊断命令**）在模拟器/真机上人工核对，
   不能用应用 API 断言——因为 `AlarmManager` 没有枚举接口（见 `REMINDER_SELF_HEALING_DESIGN.md` §1.1）。

## 五、执行顺序建议

1. 先做 6.1（多订阅）——它是产品规则落地的验收口径，需要先确认 `REMINDER_PRODUCT_RULES.md` 的方案；
2. 再做 6.2（一致性）——依赖 schema v4 与墓碑表；
3. 6.3（幂等）与 6.1/6.2 同批实现；
4. 6.4 的第 4 层（Kotlin 单测）与第 5 层（模拟器集成）随对应实现一并补；
5. 第 6 层（真机）由用户在下一批次配合完成，**本轮不安排**。

## 六、仍待用户确认
1. 是否引入 `sqflite_common_ffi` 做数据库层单测（新增一个 dev 依赖），还是只在设备/模拟器上验证迁移；
2. Kotlin 单元测试是否引入 Robolectric（较重的依赖），还是先只写纯 JVM 单测覆盖影子读写与 requestCode 计算；
3. 真实闹钟存在性的验收是否统一采用「模拟器 `dumpsys alarm` + 真机人工核对」这一口径。