import 'package:apex_radio/data/app_store.dart';
import 'package:apex_radio/data/calendar_gateway.dart';
import 'package:apex_radio/data/calendar_service.dart';
import 'package:apex_radio/domain/calendar.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_calendar_platform.dart';
import 'support/memory_app_store.dart';

/// Counts the reminder writes so the tests can prove that a repeated report
/// does not touch the row a second time.
class CountingAppStore extends MemoryAppStore {
  int reminderWrites = 0;

  @override
  Future<void> upsertReminder(ReminderRecord reminder) {
    reminderWrites++;
    return super.upsertReminder(reminder);
  }
}

/// Tests for the state transition a fired reminder causes.
///
/// The native layer posts the notification and then reports the reminder id
/// back to the Dart layer. The service advances the reminder row from
/// `scheduled` to `fired`, so a reminder that really rang is no longer
/// mistaken for one that never fired.
void main() {
  late FakeCalendarPlatform platform;
  late CountingAppStore store;
  late CalendarService service;

  var now = DateTime.utc(2026, 3, 7, 5);

  setUp(() {
    now = DateTime.utc(2026, 3, 7, 5);
    platform = FakeCalendarPlatform();
    platform.install();
    store = CountingAppStore();
    service = CalendarService(
      store: store,
      gateway: CalendarGateway(),
      now: () => now,
    );
  });

  tearDown(() {
    platform.dispose();
  });

  const internalEventId = 'apex:2026:1:Qualifying';
  const reminderId = 'rem:apex:2026:1:Qualifying';

  Future<void> seedReminder({
    ReminderState state = ReminderState.scheduled,
    int? triggerUtcMillis,
  }) async {
    await store.upsertReminder(
      ReminderRecord(
        reminderId: reminderId,
        internalEventId: internalEventId,
        rule: ReminderRule.leadMinutes,
        leadMinutes: 10,
        triggerUtcMillis:
            triggerUtcMillis ?? now.toUtc().millisecondsSinceEpoch,
        scheduleId: reminderId,
        state: state,
        lastResult: '已安排提醒',
        lastAttemptMillis: null,
        updatedAtMillis: now.toUtc().millisecondsSinceEpoch,
      ),
    );
    // Only the writes caused by the report are counted.
    store.reminderWrites = 0;
  }

  /// Simulates the native layer reporting a fired reminder.
  Future<void> reportFired(String id) async {
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
      CalendarGateway.reminderChannelName,
      const StandardMethodCodec().encodeMethodCall(
        MethodCall('onReminderFired', <String, Object?>{'reminderId': id}),
      ),
      (ByteData? _) {},
    );
  }

  group('提醒触发后的状态推进', () {
    test('原生回报触发后，提醒记录从 scheduled 变为 fired', () async {
      await seedReminder();

      await reportFired(reminderId);

      final record = await store.reminder(reminderId);
      expect(record, isNotNull);
      expect(record!.state, ReminderState.fired);
      expect(record.lastAttemptMillis, now.toUtc().millisecondsSinceEpoch);
    });

    test('对同一提醒连续回报两次，状态仍是 fired 且只写入一次', () async {
      await seedReminder();

      await reportFired(reminderId);
      await reportFired(reminderId);

      expect((await store.reminder(reminderId))!.state, ReminderState.fired);
      expect(store.reminderWrites, 1);
    });

    test('记录不存在时回报不产生任何写入', () async {
      await reportFired('rem:apex:2026:1:Missing');

      expect(await store.reminder('rem:apex:2026:1:Missing'), isNull);
      expect(store.reminderWrites, 0);
    });

    test('已取消的记录不会被回报改写', () async {
      await seedReminder(state: ReminderState.cancelled);

      await reportFired(reminderId);

      expect((await store.reminder(reminderId))!.state, ReminderState.cancelled);
      expect(store.reminderWrites, 0);
    });

    test('已触发的提醒不会再被重排逻辑标记为 expired', () async {
      await seedReminder(
        triggerUtcMillis: now.toUtc().millisecondsSinceEpoch -
            const Duration(hours: 1).inMilliseconds,
      );

      await reportFired(reminderId);
      await service.reschedulePendingReminders();

      expect((await store.reminder(reminderId))!.state, ReminderState.fired);
      expect(store.reminderWrites, 1);
    });
  });
}
