import 'package:apex_radio/data/app_store.dart';
import 'package:apex_radio/data/calendar_gateway.dart';
import 'package:apex_radio/data/calendar_service.dart';
import 'package:apex_radio/data/sqflite_app_store.dart';
import 'package:apex_radio/domain/calendar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// Counts the reminder writes of the real database, so the test can prove
/// that a repeated report does not touch the row again.
class CountingSqfliteStore extends SqfliteAppStore {
  CountingSqfliteStore({
    super.databaseName = SqfliteAppStore.defaultDatabaseName,
    super.databaseFactory,
  });

  final Map<String, int> writes = {};

  @override
  Future<void> upsertReminder(ReminderRecord reminder) {
    writes[reminder.reminderId] = (writes[reminder.reminderId] ?? 0) + 1;
    return super.upsertReminder(reminder);
  }
}

/// Verification of the fired reminder path on a real device.
///
/// The test uses the real alarm manager of the platform: it writes a
/// scheduled reminder row, asks the native bridge to arm a real alarm, and
/// waits for the alarm to ring. When the alarm rings the native receiver
/// posts the notification and reports the reminder id back to the Dart
/// layer, which has to advance the row to [ReminderState.fired].
///
/// The second part arms a second real alarm for the same reminder id and
/// proves that the repeated report does not write the row a second time.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final gateway = CalendarGateway();

  const reminderId = 'rem:apex:itest:fired';
  const canaryId = 'rem:apex:itest:fired:canary';

  late CountingSqfliteStore store;
  late CalendarService service;

  setUp(() async {
    store = CountingSqfliteStore(databaseName: 'apex_itest_fired.db');
    service = CalendarService(store: store, gateway: gateway);
    await store.open();
  });

  tearDown(() async {
    await gateway.cancelReminders([reminderId, canaryId]);
    await store.close();
  });

  testWidgets(
    '真实闹钟触发后提醒记录写为 fired，重复触发不重复写入',
    (tester) async {
      // The permission dialog needs a human, so the test never asks for it.
      // The fired path does not depend on the permission: the receiver still
      // runs and still reports the reminder id back to the Dart layer.
      final capabilities = await gateway.capabilities();
      // ignore: avoid_print
      print('NOTIFICATIONS_GRANTED: ${capabilities.notificationsGranted}');
      // ignore: avoid_print
      print('EXACT_ALLOWED: ${await gateway.canScheduleExactAlarms()}');

      final now = DateTime.now().toUtc();
      final trigger = now.add(const Duration(seconds: 6)).millisecondsSinceEpoch;

      await _seed(
        store,
        reminderId: reminderId,
        triggerUtcMillis: trigger,
        nowMillis: now.millisecondsSinceEpoch,
      );
      // The write of the seeded row is the baseline of the counter.
      final baseline = store.writes[reminderId] ?? 0;

      final scheduled = await gateway.scheduleReminders([
        ReminderSchedule(
          reminderId: reminderId,
          triggerUtcMillis: trigger,
          title: 'Apex Radio 真机验证',
          body: '真机验证 · fired 状态',
          channelId: 'race_reminders',
        ),
      ]);
      expect(scheduled, hasLength(1));
      expect(scheduled.single.success, isTrue);
      // ignore: avoid_print
      print('SCHEDULED: success=${scheduled.single.success} '
          'exact=${scheduled.single.exact} error=${scheduled.single.error}');

      // The alarm has to ring for real before the row can change.
      final fired = await _waitFor(
        () async => (await store.reminder(reminderId))?.state ==
            ReminderState.fired,
        timeout: const Duration(seconds: 240),
      );
      expect(
        fired,
        isTrue,
        reason: '真实闹钟触发后，reminder 记录没有变为 fired。',
      );

      final afterFirst = (await store.reminder(reminderId))!;
      // ignore: avoid_print
      print('AFTER_FIRST: state=${afterFirst.state} '
          'lastAttempt=${afterFirst.lastAttemptMillis} '
          'updated=${afterFirst.updatedAtMillis} '
          'result=${afterFirst.lastResult} '
          'writes=${store.writes[reminderId]}');
      expect(afterFirst.state, ReminderState.fired);
      expect(afterFirst.lastAttemptMillis, isNotNull);
      expect(store.writes[reminderId], baseline + 1);
      final writesAfterFirst = store.writes[reminderId];

      // Arm a second real alarm for the same reminder id. A second row with
      // its own id proves that the alarm really rang again.
      final secondTrigger = DateTime.now()
          .toUtc()
          .add(const Duration(seconds: 6))
          .millisecondsSinceEpoch;
      await _seed(
        store,
        reminderId: canaryId,
        triggerUtcMillis: secondTrigger,
        nowMillis: DateTime.now().toUtc().millisecondsSinceEpoch,
      );
      final second = await gateway.scheduleReminders([
        ReminderSchedule(
          reminderId: reminderId,
          triggerUtcMillis: secondTrigger,
          title: 'Apex Radio 真机验证',
          body: '真机验证 · 重复触发',
          channelId: 'race_reminders',
        ),
        ReminderSchedule(
          reminderId: canaryId,
          triggerUtcMillis: secondTrigger,
          title: 'Apex Radio 真机验证',
          body: '真机验证 · 第二次闹钟',
          channelId: 'race_reminders',
        ),
      ]);
      expect(second.every((item) => item.success), isTrue);

      final rangAgain = await _waitFor(
        () async => (await store.reminder(canaryId))?.state ==
            ReminderState.fired,
        timeout: const Duration(seconds: 240),
      );
      expect(
        rangAgain,
        isTrue,
        reason: '第二次真实闹钟没有触发，无法验证重复回报。',
      );

      final afterSecond = (await store.reminder(reminderId))!;
      // ignore: avoid_print
      print('AFTER_SECOND: state=${afterSecond.state} '
          'lastAttempt=${afterSecond.lastAttemptMillis} '
          'updated=${afterSecond.updatedAtMillis} '
          'result=${afterSecond.lastResult} '
          'writes=${store.writes[reminderId]} '
          'canaryWrites=${store.writes[canaryId]}');

      expect(afterSecond.state, ReminderState.fired);
      // The repeated report must not write the row again.
      expect(store.writes[reminderId], writesAfterFirst);
      expect(afterSecond.lastAttemptMillis, afterFirst.lastAttemptMillis);
      expect(afterSecond.updatedAtMillis, afterFirst.updatedAtMillis);

      // The service method is idempotent on its own as well: a record that
      // already fired is not advanced and not written again.
      expect(await service.markReminderFired(reminderId), isFalse);
      expect(store.writes[reminderId], writesAfterFirst);
    },
    timeout: const Timeout(Duration(minutes: 8)),
  );
}

/// Writes one scheduled reminder row.
Future<void> _seed(
  CountingSqfliteStore store, {
  required String reminderId,
  required int triggerUtcMillis,
  required int nowMillis,
}) async {
  await store.upsertReminder(
    ReminderRecord(
      reminderId: reminderId,
      internalEventId: 'apex:itest:fired',
      rule: ReminderRule.atStart,
      leadMinutes: 0,
      triggerUtcMillis: triggerUtcMillis,
      scheduleId: reminderId,
      state: ReminderState.scheduled,
      lastResult: '已安排提醒',
      lastAttemptMillis: null,
      updatedAtMillis: nowMillis,
    ),
  );
}

/// Waits until [condition] reports true.
Future<bool> _waitFor(
  Future<bool> Function() condition, {
  required Duration timeout,
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    if (await condition()) return true;
    await Future<void>.delayed(const Duration(milliseconds: 500));
  }
  return false;
}
