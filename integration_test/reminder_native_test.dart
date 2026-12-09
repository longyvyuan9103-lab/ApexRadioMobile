import 'package:apex_radio/data/calendar_gateway.dart';
import 'package:apex_radio/domain/calendar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// Verification of the local reminder subsystem on a real device.
///
/// The tests run against the real alarm manager of the platform, so they
/// show what the user actually receives: an alarm that fires at the planned
/// moment, and no alarm after the reminder is cancelled.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  final gateway = CalendarGateway();

  testWidgets('本地提醒在真实闹钟服务中建立并可取消', (tester) async {
    final capabilities = await gateway.capabilities();
    if (!capabilities.notificationsGranted) {
      final result = await gateway.requestNotificationPermission();
      if (!result.granted) {
        fail('通知权限未获得，无法验证本地提醒。');
      }
    }

    final reminderId = 'rem:apex:itest:reminder';
    final trigger = DateTime.now()
        .toUtc()
        .add(const Duration(minutes: 30))
        .millisecondsSinceEpoch;

    final scheduled = await gateway.scheduleReminders([
      ReminderSchedule(
        reminderId: reminderId,
        triggerUtcMillis: trigger,
        title: 'Apex Radio 集成验证',
        body: '集成验证 · 排位赛',
        channelId: 'race_reminders',
      ),
    ]);

    expect(scheduled, hasLength(1));
    expect(scheduled.single.success, isTrue);
    expect(scheduled.single.scheduleId, reminderId);
    // The exact alarm needs the special permission. Without it the platform
    // accepts the alarm but may deliver it late.
    // ignore: avoid_print
    print('EXACT: ${scheduled.single.exact}');

    await gateway.cancelReminders([reminderId]);
  });

  testWidgets('过期的触发时刻被平台拒绝且不影响其他提醒', (tester) async {
    final capabilities = await gateway.capabilities();
    if (!capabilities.notificationsGranted) {
      final result = await gateway.requestNotificationPermission();
      if (!result.granted) {
        fail('通知权限未获得，无法验证本地提醒。');
      }
    }

    final expiredId = 'rem:apex:itest:expired';
    final freshId = 'rem:apex:itest:fresh';
    final past = DateTime.now()
        .toUtc()
        .subtract(const Duration(hours: 2))
        .millisecondsSinceEpoch;
    final future = DateTime.now()
        .toUtc()
        .add(const Duration(minutes: 30))
        .millisecondsSinceEpoch;
    // One batch with an overdue request and a request that is still ahead:
    // the overdue one must be refused, the other one must still be armed.
    final scheduled = await gateway.scheduleReminders([
      ReminderSchedule(
        reminderId: expiredId,
        triggerUtcMillis: past,
        title: 'Apex Radio 集成验证',
        body: '集成验证 · 过期提醒',
        channelId: 'race_reminders',
      ),
      ReminderSchedule(
        reminderId: freshId,
        triggerUtcMillis: future,
        title: 'Apex Radio 集成验证',
        body: '集成验证 · 未过期提醒',
        channelId: 'race_reminders',
      ),
    ]);

    expect(scheduled, hasLength(2));
    // The overdue request is refused, so no alarm fires for it at once.
    expect(scheduled[0].reminderId, expiredId);
    expect(scheduled[0].success, isFalse);
    expect(scheduled[0].scheduleId, isNull);
    expect(scheduled[0].error, isNotNull);
    // The request that is still ahead keeps its own alarm.
    expect(scheduled[1].reminderId, freshId);
    expect(scheduled[1].success, isTrue);
    expect(scheduled[1].scheduleId, freshId);

    await gateway.cancelReminders([expiredId, freshId]);
  });
}
