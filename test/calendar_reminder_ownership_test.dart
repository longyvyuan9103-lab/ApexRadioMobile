import 'package:apex_radio/data/calendar_gateway.dart';
import 'package:apex_radio/data/calendar_service.dart';
import 'package:apex_radio/domain/calendar.dart';
import 'package:apex_radio/domain/race.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_calendar_platform.dart';
import 'support/memory_app_store.dart';

/// Tests for the ownership of a local alarm when several subscriptions
/// cover the same session.
///
/// A session can be required by more than one subscription: a season
/// subscription covers every session of the season, and the user may also
/// subscribe to a single session. The alarm of that session belongs to the
/// user as long as at least one subscription that keeps the local reminder
/// still requires it. A subscription that only mirrors the schedule into the
/// system calendar owns no alarm, so it must not keep one alive.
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
  const seasonSubscriptionId = 'sub:season:2026';
  const sessionSubscriptionId = 'sub:session:2026:1:Qualifying';

  Future<void> subscribeSession({
    required SeasonData data,
    bool calendarEnabled = false,
    bool reminderEnabled = true,
  }) async {
    final race = data.races.first;
    final session = race.sessions.firstWhere(
      (item) => item.sessionKey == 'Qualifying',
    );
    await service.subscribe(
      scope: SubscriptionScope.session,
      data: data,
      race: race,
      session: session,
      calendarId: 7,
      calendarEnabled: calendarEnabled,
      reminderEnabled: reminderEnabled,
      rule: ReminderRule.leadMinutes,
      leadMinutes: 10,
    );
  }

  Future<void> subscribeSeason({
    required SeasonData data,
    bool calendarEnabled = false,
    bool reminderEnabled = false,
  }) async {
    await service.subscribe(
      scope: SubscriptionScope.season,
      data: data,
      race: data.races.first,
      calendarId: 7,
      calendarEnabled: calendarEnabled,
      reminderEnabled: reminderEnabled,
      rule: ReminderRule.leadMinutes,
      leadMinutes: 10,
    );
  }

  group('取消订阅时的闹钟归属', () {
    test('赛事环节只被一个只开日历的订阅覆盖时，取消提醒订阅会取消闹钟', () async {
      final data = _season();
      await subscribeSession(data: data, reminderEnabled: true);
      await subscribeSeason(data: data, calendarEnabled: true);

      // The season subscription requires the same session but keeps no
      // local reminder of its own.
      expect((await store.reminder(reminderId))!.state, ReminderState.scheduled);
      expect(
        await store.subscriptionsRequiring(qualifying),
        containsAll(<String>[seasonSubscriptionId, sessionSubscriptionId]),
      );

      await service.cancelSubscription(sessionSubscriptionId);

      // The alarm must not survive the cancellation.
      expect(platform.cancelled, contains(reminderId));
      expect(await store.reminder(reminderId), isNull);

      // The calendar event of the season subscription stays untouched.
      expect(platform.deleted, isEmpty);
    });

    test('赛事环节仍被另一个开启提醒的订阅覆盖时，取消提醒订阅会保留闹钟', () async {
      final data = _season();
      await subscribeSession(data: data, reminderEnabled: true);
      await subscribeSeason(data: data, reminderEnabled: true);

      expect((await store.reminder(reminderId))!.state, ReminderState.scheduled);

      await service.cancelSubscription(sessionSubscriptionId);

      // The season subscription still wants the reminder, so the alarm
      // must stay.
      expect(platform.cancelled, isNot(contains(reminderId)));
      expect(await store.reminder(reminderId), isNotNull);
    });
  });

  group('关闭提醒开关时的闹钟归属', () {
    test('赛事环节只被一个只开日历的订阅覆盖时，关闭提醒会取消闹钟', () async {
      final data = _season();
      await subscribeSession(data: data, reminderEnabled: true);
      await subscribeSeason(data: data, calendarEnabled: true);

      await service.setReminderEnabled(sessionSubscriptionId, enabled: false);

      expect(platform.cancelled, contains(reminderId));
      expect(await store.reminder(reminderId), isNull);
    });

    test('赛事环节仍被另一个开启提醒的订阅覆盖时，关闭提醒会保留闹钟', () async {
      final data = _season();
      await subscribeSession(data: data, reminderEnabled: true);
      await subscribeSeason(data: data, reminderEnabled: true);

      await service.setReminderEnabled(sessionSubscriptionId, enabled: false);

      expect(platform.cancelled, isNot(contains(reminderId)));
      expect(await store.reminder(reminderId), isNotNull);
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