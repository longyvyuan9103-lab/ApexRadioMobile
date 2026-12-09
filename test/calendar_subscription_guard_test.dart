import 'package:apex_radio/data/calendar_gateway.dart';
import 'package:apex_radio/data/calendar_service.dart';
import 'package:apex_radio/domain/calendar.dart';
import 'package:apex_radio/domain/race.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_calendar_platform.dart';
import 'support/memory_app_store.dart';

/// Guards the subscription flow: a scope that is already subscribed cannot
/// be subscribed a second time, a session that already started is left out,
/// and the result names what did not make it.
void main() {
  late FakeCalendarPlatform platform;
  late MemoryAppStore store;
  late CalendarService service;

  // The clock sits in January 2026, so the December 2025 race is over and
  // the March 2026 race is still ahead.
  final now = DateTime.utc(2026, 1, 1, 12);

  setUp(() {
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

  group('重复订阅防护', () {
    test('订阅后能查到该范围的活动订阅编号', () async {
      final data = _mixedSeason();
      await service.subscribe(
        scope: SubscriptionScope.season,
        data: data,
        race: data.races.first,
        calendarId: 7,
        calendarEnabled: true,
      );

      final ids = await service.activeSubscriptionIds(season: data.season);
      expect(ids, contains('sub:season:2026'));
      expect(
        service.subscriptionIdFor(
          scope: SubscriptionScope.season,
          season: data.season,
          race: data.races.first,
        ),
        'sub:season:2026',
      );
    });

    test('再次订阅同一范围会标记为更新已有订阅', () async {
      final data = _mixedSeason();
      final first = await service.subscribe(
        scope: SubscriptionScope.season,
        data: data,
        race: data.races.first,
        calendarId: 7,
        calendarEnabled: true,
      );
      expect(first.wasExisting, isFalse);

      final second = await service.subscribe(
        scope: SubscriptionScope.season,
        data: data,
        race: data.races.first,
        calendarId: 7,
        calendarEnabled: true,
      );
      expect(second.wasExisting, isTrue);
      expect(second.message, contains('已更新该范围的已有订阅'));
    });

    test('取消订阅后该范围不再算作已订阅', () async {
      final data = _mixedSeason();
      await service.subscribe(
        scope: SubscriptionScope.season,
        data: data,
        race: data.races.first,
        calendarId: 7,
        calendarEnabled: true,
      );
      await service.cancelSubscription('sub:season:2026');

      final ids = await service.activeSubscriptionIds(season: data.season);
      expect(ids, isNot(contains('sub:season:2026')));

      final again = await service.subscribe(
        scope: SubscriptionScope.season,
        data: data,
        race: data.races.first,
        calendarId: 7,
        calendarEnabled: true,
      );
      expect(again.wasExisting, isFalse);
    });
  });

  group('已结束的赛事', () {
    test('已开始的赛事环节不写入系统日历也不安排提醒', () async {
      final data = _mixedSeason();
      final outcome = await service.subscribe(
        scope: SubscriptionScope.season,
        data: data,
        race: data.races.first,
        calendarId: 7,
        calendarEnabled: true,
        reminderEnabled: true,
      );

      expect(outcome.skippedPastTitles, isNotEmpty);
      expect(outcome.calendar?.created, hasLength(2));
      expect(outcome.reminders?.scheduled, hasLength(2));
      expect(outcome.message, contains('已跳过'));
    });

    test('整个范围都已结束时拒绝订阅且不留空订阅', () async {
      final data = _pastSeason();
      await expectLater(
        service.subscribe(
          scope: SubscriptionScope.season,
          data: data,
          race: data.races.first,
          calendarId: 7,
          calendarEnabled: true,
        ),
        throwsA(isA<SubscriptionScopeFinishedException>()),
      );
      expect(await store.subscriptions(), isEmpty);
      expect(platform.created, isEmpty);
    });

    test('已结束的单场赛事同样被拒绝', () async {
      final data = _mixedSeason();
      await expectLater(
        service.subscribe(
          scope: SubscriptionScope.race,
          data: data,
          race: data.races.first,
          calendarId: 7,
          calendarEnabled: true,
        ),
        throwsA(isA<SubscriptionScopeFinishedException>()),
      );
    });
  });

  group('订阅结果反馈', () {
    test('日历写入失败时结果点名失败的赛事环节', () async {
      final data = _mixedSeason();
      platform.failCreateFor.add('apex:2026:2:Qualifying');
      final outcome = await service.subscribe(
        scope: SubscriptionScope.season,
        data: data,
        race: data.races.first,
        calendarId: 7,
        calendarEnabled: true,
      );

      expect(
        outcome.failedCalendarTitles.any((item) => item.contains('排位赛')),
        isTrue,
      );
      expect(outcome.message, contains('写入失败'));
      expect(outcome.message, contains('排位赛'));
    });
  });
}

/// One race that is already over and one that is still ahead.
SeasonData _mixedSeason() => _season(
  starts: [DateTime.utc(2025, 12, 6, 5), DateTime.utc(2026, 3, 8, 5)],
);

/// A season whose only race is already over.
SeasonData _pastSeason() => _season(starts: [DateTime.utc(2025, 12, 6, 5)]);

SeasonData _season({required List<DateTime> starts}) {
  final races = <Race>[];
  for (var i = 0; i < starts.length; i++) {
    final round = i + 1;
    final start = starts[i];
    races.add(
      Race(
        round: round,
        season: '2026',
        name: '测试大奖赛 $round',
        circuit: '测试赛道',
        circuitId: 'circuit_$round',
        location: '墨尔本',
        country: '澳大利亚',
        start: start,
        hasExplicitTime: true,
        status: RaceStatus.upcoming,
        sessions: [
          RaceSession(
            sessionKey: 'Qualifying',
            name: '排位赛',
            start: start.subtract(const Duration(days: 1)),
            hasExplicitTime: true,
          ),
          RaceSession(
            sessionKey: 'Race',
            name: '正赛',
            start: start,
            hasExplicitTime: true,
          ),
        ],
      ),
    );
  }
  return SeasonData(
    season: '2026',
    races: races,
    standings: const [],
    fetchedAt: DateTime.utc(2026, 1, 1, 12),
  );
}