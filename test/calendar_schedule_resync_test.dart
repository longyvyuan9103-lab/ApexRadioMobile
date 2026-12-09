import 'package:apex_radio/data/calendar_gateway.dart';
import 'package:apex_radio/data/calendar_service.dart';
import 'package:apex_radio/domain/calendar.dart';
import 'package:apex_radio/domain/race.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_calendar_platform.dart';
import 'support/memory_app_store.dart';

/// Tests for the reconciliation of the local reminders with a schedule that
/// moved.
///
/// A session that changes its start must move the alarm with it, otherwise
/// the reminder fires at the moment of the previous start.
void main() {
  late FakeCalendarPlatform platform;
  late MemoryAppStore store;
  late CalendarService service;

  var now = DateTime.utc(2026, 1, 1, 12);

  setUp(() {
    now = DateTime.utc(2026, 1, 1, 12);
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

  const qualifying = 'apex:2026:1:Qualifying';
  const reminderId = 'rem:apex:2026:1:Qualifying';

  Future<void> subscribeSeason({
    required SeasonData data,
    bool calendarEnabled = false,
    bool reminderEnabled = true,
    ReminderRule rule = ReminderRule.leadMinutes,
    int leadMinutes = 10,
  }) async {
    await service.subscribe(
      scope: SubscriptionScope.season,
      data: data,
      race: data.races.first,
      calendarId: 7,
      calendarEnabled: calendarEnabled,
      reminderEnabled: reminderEnabled,
      rule: rule,
      leadMinutes: leadMinutes,
    );
  }

  group('赛程改期后的提醒重算', () {
    test('赛程改期后提醒触发时间按新赛程重算', () async {
      final data = _season();
      await subscribeSeason(data: data);

      final before = (await store.reminder(reminderId))!.triggerUtcMillis;
      expect(
        before,
        DateTime.utc(2026, 3, 7, 5).millisecondsSinceEpoch -
            const Duration(minutes: 10).inMilliseconds,
      );

      final moved = _season(qualifyingStart: DateTime.utc(2026, 3, 7, 7));
      final report = await service.syncSchedule(moved);

      expect(report.rescheduledReminders, contains(qualifying));
      final after = (await store.reminder(reminderId))!.triggerUtcMillis;
      expect(
        after,
        DateTime.utc(2026, 3, 7, 7).millisecondsSinceEpoch -
            const Duration(minutes: 10).inMilliseconds,
      );
      expect(after, isNot(before));
      final record = (await store.reminder(reminderId))!;
      expect(record.state, ReminderState.scheduled);
      expect(record.lastResult, contains('新赛程'));
      // The platform received the new trigger time.
      final last = platform.scheduled.last;
      expect(last['reminderId'], reminderId);
      expect(last['triggerUtcMillis'], after);
    });

    test('用户选定的提前量在改期后保持不变', () async {
      final data = _season();
      await subscribeSeason(data: data, leadMinutes: 30);

      final moved = _season(qualifyingStart: DateTime.utc(2026, 3, 7, 7));
      await service.syncSchedule(moved);

      final record = (await store.reminder(reminderId))!;
      expect(record.rule, ReminderRule.leadMinutes);
      expect(record.leadMinutes, 30);
      expect(
        record.triggerUtcMillis,
        DateTime.utc(2026, 3, 7, 7).millisecondsSinceEpoch -
            const Duration(minutes: 30).inMilliseconds,
      );
    });

    test('重复同步不会重复安排提醒', () async {
      final data = _season();
      await subscribeSeason(data: data);
      final moved = _season(qualifyingStart: DateTime.utc(2026, 3, 7, 7));

      await service.syncSchedule(moved);
      final scheduledCount = platform.scheduled.length;
      final report = await service.syncSchedule(moved);

      expect(platform.scheduled.length, scheduledCount);
      expect(report.rescheduledReminders, isEmpty);
    });

    test('改期后新触发时间已过期则取消旧闹钟并标记过期', () async {
      final data = _season(qualifyingStart: DateTime.utc(2026, 3, 10, 5));
      await subscribeSeason(data: data);
      expect((await store.reminder(reminderId))!.state, ReminderState.scheduled);

      // The session moves to a moment that has already passed.
      now = DateTime.utc(2026, 3, 8);
      final moved = _season(qualifyingStart: DateTime.utc(2026, 3, 7, 5));
      final report = await service.syncSchedule(moved);

      expect(report.expiredReminders, contains(qualifying));
      expect(platform.cancelled, contains(reminderId));
      final record = (await store.reminder(reminderId))!;
      expect(record.state, ReminderState.expired);
      expect(record.triggerUtcMillis, lessThan(now.millisecondsSinceEpoch));
    });

    test('关闭提醒的订阅不会生成提醒', () async {
      final data = _season();
      await subscribeSeason(data: data, reminderEnabled: false);

      final report = await service.syncSchedule(
        _season(qualifyingStart: DateTime.utc(2026, 3, 7, 7)),
      );

      expect(report.rescheduledReminders, isEmpty);
      expect(await store.reminders(), isEmpty);
      expect(platform.scheduled, isEmpty);
    });
  });

  group('日历订阅与提醒订阅相互独立', () {
    test('只开提醒的订阅不会写入系统日历事件', () async {
      final data = _season();
      await subscribeSeason(data: data, calendarEnabled: false);

      await service.syncSchedule(
        _season(qualifyingStart: DateTime.utc(2026, 3, 7, 7)),
      );

      expect(platform.created, isEmpty);
      expect(await store.calendarEventLinks(), isEmpty);
      // The reminder still follows the schedule.
      expect(await store.reminders(), isNotEmpty);
    });

    test('只开日历的订阅不会生成提醒', () async {
      final data = _season();
      await subscribeSeason(data: data, reminderEnabled: false);

      await service.syncSchedule(
        _season(qualifyingStart: DateTime.utc(2026, 3, 7, 7)),
      );

      expect(await store.reminders(), isEmpty);
      expect(platform.scheduled, isEmpty);
    });
  });

  group('单个赛事环节失败不中断整轮同步', () {
    test('日历读取失败时提醒仍然按新赛程重算', () async {
      final data = _season();
      await subscribeSeason(data: data, calendarEnabled: true);

      platform.calendarRead = false;
      platform.calendarWrite = false;
      final moved = _season(qualifyingStart: DateTime.utc(2026, 3, 7, 7));
      final report = await service.syncSchedule(moved);

      expect(report.retried, contains(qualifying));
      expect(report.rescheduledReminders, contains(qualifying));
      final record = (await store.reminder(reminderId))!;
      expect(record.state, ReminderState.scheduled);
    });
  });
}

SeasonData _season({
  DateTime? qualifyingStart,
}) {
  final qualifying = qualifyingStart ?? DateTime.utc(2026, 3, 7, 5);
  return SeasonData(
    season: '2026',
    races: [
      Race(
        round: 1,
        season: '2026',
        name: '测试大奖赛',
        circuit: '测试赛道',
        circuitId: 'albert_park',
        location: '墨尔本',
        country: '澳大利亚',
        start: DateTime.utc(2026, 3, 7, 8),
        hasExplicitTime: true,
        dateText: '2026-03-07',
        tzName: 'Australia/Melbourne',
        status: RaceStatus.upcoming,
        sessions: [
          RaceSession(
            sessionKey: 'FirstPractice',
            name: '第一次练习',
            start: DateTime.utc(2026, 3, 6, 23),
            hasExplicitTime: true,
            dateText: '2026-03-07',
            tzName: 'Australia/Melbourne',
          ),
          RaceSession(
            sessionKey: 'Qualifying',
            name: '排位赛',
            start: qualifying,
            hasExplicitTime: true,
            dateText: '2026-03-07',
            tzName: 'Australia/Melbourne',
          ),
          RaceSession(
            sessionKey: 'Race',
            name: '正赛',
            start: DateTime.utc(2026, 3, 7, 8),
            hasExplicitTime: true,
            dateText: '2026-03-07',
            tzName: 'Australia/Melbourne',
          ),
        ],
      ),
    ],
    standings: const [],
    fetchedAt: DateTime.utc(2026, 1, 1),
    sourceName: 'Jolpica F1',
  );
}
