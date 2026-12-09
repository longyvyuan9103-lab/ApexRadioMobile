import 'package:apex_radio/data/calendar_gateway.dart';
import 'package:apex_radio/data/calendar_service.dart';
import 'package:apex_radio/domain/calendar.dart';
import 'package:apex_radio/domain/race.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_calendar_platform.dart';
import 'support/memory_app_store.dart';

void main() {
  late FakeCalendarPlatform platform;
  late MemoryAppStore store;
  late CalendarService service;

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

  group('同步失败后的重试', () {
    test('写入失败后下一次同步会重新创建事件', () async {
      final data = _season();
      platform.failCreateFor.add('apex:2026:1:Qualifying');

      final outcome = await service.subscribe(
        scope: SubscriptionScope.session,
        data: data,
        race: data.races.first,
        session: data.races.first.sessions[1],
        calendarId: 7,
        calendarEnabled: true,
      );

      expect(outcome.calendar?.failed, contains('apex:2026:1:Qualifying'));
      final failed = await store.calendarEventLink('apex:2026:1:Qualifying');
      // A failed creation has no system event yet, so the id stays null
      // instead of pointing at a row that does not exist.
      expect(failed?.systemEventId, isNull);
      expect(failed?.syncStatus, CalendarSyncStatus.failed);

      platform.failCreateFor.clear();
      final report = await service.syncSchedule(data);

      expect(report.retried, isEmpty);
      final recovered = await store.calendarEventLink('apex:2026:1:Qualifying');
      expect(recovered?.systemEventId, isNotNull);
      expect(recovered?.syncStatus, CalendarSyncStatus.synced);
    });

    test('赛程没有变化时失败的事件同样会被重试', () async {
      final data = _season();
      platform.failCreateFor.add('apex:2026:1:Qualifying');
      await service.subscribe(
        scope: SubscriptionScope.session,
        data: data,
        race: data.races.first,
        session: data.races.first.sessions[1],
        calendarId: 7,
        calendarEnabled: true,
      );
      expect(
        (await store.calendarEventLink('apex:2026:1:Qualifying'))?.syncStatus,
        CalendarSyncStatus.failed,
      );

      platform.failCreateFor.clear();
      // The schedule did not change at all, so a diff based implementation
      // would never retry the failed event.
      final report = await service.syncSchedule(data);

      expect(report.updatedEvents, contains('apex:2026:1:Qualifying'));
      expect(
        (await store.calendarEventLink('apex:2026:1:Qualifying'))?.syncStatus,
        CalendarSyncStatus.synced,
      );
    });

    test('更新失败后下一次同步会再次更新同一个事件', () async {
      final data = _season();
      await service.subscribe(
        scope: SubscriptionScope.session,
        data: data,
        race: data.races.first,
        session: data.races.first.sessions[1],
        calendarId: 7,
        calendarEnabled: true,
      );
      final created = platform.created.length;

      platform.failUpdateFor.add('apex:2026:1:Qualifying');
      final moved = _season(qualifyingStart: DateTime.utc(2026, 3, 7, 7));
      await service.syncSchedule(moved);
      expect(
        (await store.calendarEventLink('apex:2026:1:Qualifying'))?.syncStatus,
        CalendarSyncStatus.failed,
      );

      platform.failUpdateFor.clear();
      final report = await service.syncSchedule(moved);

      expect(report.updatedEvents, contains('apex:2026:1:Qualifying'));
      // The failed update must not create a second event.
      expect(platform.created, hasLength(created));
      expect(
        (await store.calendarEventLink('apex:2026:1:Qualifying'))?.syncStatus,
        CalendarSyncStatus.synced,
      );
    });
  });

  group('中断恢复', () {
    test('映射丢失时按归属标记找回已有事件，不重复创建', () async {
      final data = _season();
      await service.subscribe(
        scope: SubscriptionScope.session,
        data: data,
        race: data.races.first,
        session: data.races.first.sessions[1],
        calendarId: 7,
        calendarEnabled: true,
      );
      final created = platform.created.length;
      final eventId = platform.createdEventIds.single;

      // The process stopped after the provider accepted the event but
      // before the mapping reached the database.
      await store.deleteCalendarEventLink('apex:2026:1:Qualifying');

      final moved = _season(qualifyingStart: DateTime.utc(2026, 3, 7, 7));
      await service.syncSchedule(moved);

      expect(platform.created, hasLength(created));
      final link = await store.calendarEventLink('apex:2026:1:Qualifying');
      expect(link?.systemEventId, eventId);
      expect(link?.syncStatus, CalendarSyncStatus.synced);
    });
  });

  group('赛事阶段标识', () {
    test('单个赛事环节订阅与赛程快照使用同一个标识', () async {
      final data = _season();
      await service.subscribe(
        scope: SubscriptionScope.session,
        data: data,
        race: data.races.first,
        session: data.races.first.sessions[1],
        calendarId: 7,
        calendarEnabled: true,
      );

      final subscription = (await store.subscriptions()).single;
      final snapshot = await store.sessionSnapshot('apex:2026:1:Qualifying');
      expect(subscription.internalEventId, snapshot?.internalEventId);
      expect(subscription.internalEventId, 'apex:2026:1:Qualifying');
    });

    test('赛程对象缺少赛季时订阅仍然使用赛程数据的赛季', () async {
      final data = _season(raceSeason: '');
      await service.subscribe(
        scope: SubscriptionScope.session,
        data: data,
        race: data.races.first,
        session: data.races.first.sessions[1],
        calendarId: 7,
        calendarEnabled: true,
      );

      final subscription = (await store.subscriptions()).single;
      expect(subscription.internalEventId, 'apex:2026:1:Qualifying');
      expect(subscription.season, '2026');
    });
  });

  group('取消订阅', () {
    test('取消整季订阅时保留其他订阅仍然需要的事件', () async {
      final data = _season();
      await service.subscribe(
        scope: SubscriptionScope.season,
        data: data,
        race: data.races.first,
        calendarId: 7,
        calendarEnabled: true,
      );
      await service.subscribe(
        scope: SubscriptionScope.session,
        data: data,
        race: data.races.first,
        session: data.races.first.sessions[1],
        calendarId: 7,
        calendarEnabled: true,
      );

      final seasonSubscription = (await store.subscriptions())
          .firstWhere((item) => item.scope == SubscriptionScope.season);
      await service.cancelSubscription(seasonSubscription.subscriptionId);

      // The single session subscription still requires its event.
      expect(
        await store.calendarEventLink('apex:2026:1:Qualifying'),
        isNotNull,
      );
      expect(
        await store.calendarEventLink('apex:2026:1:Race'),
        isNull,
      );
    });
  });
}

SeasonData _season({
  DateTime? qualifyingStart,
  String raceSeason = '2026',
}) {
  final qualifying = qualifyingStart ?? DateTime.utc(2026, 3, 7, 5);
  return SeasonData(
    season: '2026',
    races: [
      Race(
        round: 1,
        season: raceSeason,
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
