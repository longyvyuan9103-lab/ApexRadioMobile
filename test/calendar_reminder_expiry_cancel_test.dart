import 'package:apex_radio/data/app_store.dart';
import 'package:apex_radio/data/calendar_gateway.dart';
import 'package:apex_radio/data/calendar_service.dart';
import 'package:apex_radio/domain/calendar.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_calendar_platform.dart';
import 'support/memory_app_store.dart';

/// Tests for the alarms of reminders whose trigger time has passed.
///
/// A reminder that was armed earlier must not keep its alarm when its
/// trigger time has passed: the platform fires such an alarm right away,
/// so the user would see a reminder for a session that is already over.
void main() {
  late FakeCalendarPlatform platform;
  late MemoryAppStore store;
  late CalendarService service;

  var now = DateTime.utc(2026, 3, 7, 5);

  setUp(() {
    now = DateTime.utc(2026, 3, 7, 5);
    platform = FakeCalendarPlatform();
    platform.install();
    store = MemoryAppStore();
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

  /// One snapshot of the session the reminders belong to.
  SessionSnapshot snapshotAt(DateTime start) => SessionSnapshot(
    internalEventId: internalEventId,
    season: '2026',
    round: 1,
    sessionKey: 'Qualifying',
    sessionLabel: '排位赛',
    raceName: '测试大奖赛',
    circuitId: 'albert_park',
    utcStartMillis: start.toUtc().millisecondsSinceEpoch,
    hasExplicitTime: true,
    utcEndMillis: start.toUtc().millisecondsSinceEpoch +
        const Duration(hours: 1).inMilliseconds,
    hasExplicitEnd: true,
    tzName: 'Australia/Melbourne',
    dateText: '2026-03-07',
    sourceName: 'Jolpica F1',
    dataVersion: 'v1',
    fetchedAtMillis: now.toUtc().millisecondsSinceEpoch,
  );

  /// Stores a reminder row in the state the test needs.
  Future<void> seedReminder({
    ReminderState state = ReminderState.scheduled,
    int? triggerUtcMillis,
  }) async {
    await store.upsertReminder(
      ReminderRecord(
        reminderId: reminderId,
        internalEventId: internalEventId,
        rule: ReminderRule.atStart,
        leadMinutes: 0,
        triggerUtcMillis: triggerUtcMillis ??
            now.toUtc().millisecondsSinceEpoch +
                const Duration(hours: 1).inMilliseconds,
        scheduleId: reminderId,
        state: state,
        lastResult: '已安排提醒',
        lastAttemptMillis: null,
        updatedAtMillis: now.toUtc().millisecondsSinceEpoch,
      ),
    );
  }

  group('批量排期时的过期提醒', () {
    test('此前已排期的提醒在触发时刻已过时会被取消', () async {
      await seedReminder();

      final outcome = await service.scheduleReminders(
        [snapshotAt(now.subtract(const Duration(hours: 2)))],
        rule: ReminderRule.atStart,
        leadMinutes: 0,
      );

      expect(outcome.expired, contains(internalEventId));
      expect(platform.cancelled, contains(reminderId));
      final record = (await store.reminder(reminderId))!;
      expect(record.state, ReminderState.expired);
    });

    test('没有已排期的记录时不会请求取消', () async {
      final outcome = await service.scheduleReminders(
        [snapshotAt(now.subtract(const Duration(hours: 2)))],
        rule: ReminderRule.atStart,
        leadMinutes: 0,
      );

      expect(outcome.expired, contains(internalEventId));
      expect(platform.cancelled, isEmpty);
      final record = (await store.reminder(reminderId))!;
      expect(record.state, ReminderState.expired);
    });

    test('已经失败或已经过期的记录不会被重复取消', () async {
      await seedReminder(state: ReminderState.failed);
      await service.scheduleReminders(
        [snapshotAt(now.subtract(const Duration(hours: 2)))],
        rule: ReminderRule.atStart,
        leadMinutes: 0,
      );

      expect(platform.cancelled, isEmpty);

      await seedReminder(state: ReminderState.expired);
      await service.scheduleReminders(
        [snapshotAt(now.subtract(const Duration(hours: 3)))],
        rule: ReminderRule.atStart,
        leadMinutes: 0,
      );

      expect(platform.cancelled, isEmpty);
    });

    test('平台拒绝取消时记录仍然标记为过期', () async {
      await seedReminder();
      platform.failCancelReminders.add(reminderId);

      final outcome = await service.scheduleReminders(
        [snapshotAt(now.subtract(const Duration(hours: 2)))],
        rule: ReminderRule.atStart,
        leadMinutes: 0,
      );

      expect(outcome.expired, contains(internalEventId));
      final record = (await store.reminder(reminderId))!;
      expect(record.state, ReminderState.expired);
    });

    test('平台拒绝取消后后续同步不会再次尝试取消', () async {
      await seedReminder();
      platform.failCancelReminders.add(reminderId);

      await service.scheduleReminders(
        [snapshotAt(now.subtract(const Duration(hours: 2)))],
        rule: ReminderRule.atStart,
        leadMinutes: 0,
      );

      // The cancellation was requested once and the platform refused it.
      expect(platform.cancelled, contains(reminderId));
      expect((await store.reminder(reminderId))!.state,
          ReminderState.expired);

      // The record is no longer scheduled, so the guard of the cancellation
      // skips it and the next synchronisation does not try again. The alarm
      // can therefore stay armed on the platform. This is the known limit of
      // the current state mapping and is registered as a remaining item.
      await service.scheduleReminders(
        [snapshotAt(now.subtract(const Duration(hours: 2)))],
        rule: ReminderRule.atStart,
        leadMinutes: 0,
      );

      expect(platform.cancelled, hasLength(1));
    });
  });

  group('系统时间变化后的过期提醒', () {
    test('已过期的已排期提醒会被取消并标记为过期', () async {
      await seedReminder(
        triggerUtcMillis: now.toUtc().millisecondsSinceEpoch -
            const Duration(hours: 1).inMilliseconds,
      );

      final outcome = await service.reschedulePendingReminders();

      expect(outcome.expired, contains(internalEventId));
      expect(platform.cancelled, contains(reminderId));
      final record = (await store.reminder(reminderId))!;
      expect(record.state, ReminderState.expired);
    });

    test('未来时间的提醒不会被取消而是被重新安排', () async {
      await seedReminder();

      final outcome = await service.reschedulePendingReminders();

      expect(outcome.expired, isEmpty);
      expect(platform.cancelled, isEmpty);
      expect(platform.scheduled, isNotEmpty);
      final record = (await store.reminder(reminderId))!;
      expect(record.state, ReminderState.scheduled);
    });
  });
}
