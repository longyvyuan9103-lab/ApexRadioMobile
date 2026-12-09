import 'package:apex_radio/data/app_database_schema.dart';
import 'package:apex_radio/data/calendar_gateway.dart';
import 'package:apex_radio/data/calendar_service.dart';
import 'package:apex_radio/data/sqflite_app_store.dart';
import 'package:apex_radio/domain/calendar.dart';
import 'package:apex_radio/domain/race.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_calendar_platform.dart';
import 'support/memory_app_store.dart';

void main() {
  late FakeCalendarPlatform platform;
  late MemoryAppStore store;
  late CalendarService service;
  var now = DateTime.utc(2026, 1, 1, 12);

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

  group('订阅粒度', () {
    test('取消单个阶段订阅只移除该赛事环节的事件', () async {
      final data = _season();
      await service.subscribe(
        scope: SubscriptionScope.session,
        data: data,
        race: data.races.first,
        session: data.races.first.sessions[1],
        calendarId: 7,
        calendarEnabled: true,
        reminderEnabled: true,
      );
      expect(platform.created, hasLength(1));

      final subscription = (await store.subscriptions()).single;
      await service.cancelSubscription(subscription.subscriptionId);

      expect(platform.deleted, hasLength(1));
      expect(await store.calendarEventLinks(), isEmpty);
      expect(await store.reminders(), isEmpty);
    });

    test('取消整季订阅会移除该季全部赛事环节事件', () async {
      final data = _season();
      await service.subscribe(
        scope: SubscriptionScope.season,
        data: data,
        race: data.races.first,
        calendarId: 7,
        calendarEnabled: true,
      );
      expect(platform.created, hasLength(6));

      final subscription = (await store.subscriptions()).single;
      await service.cancelSubscription(subscription.subscriptionId);

      expect(platform.deleted, hasLength(6));
      expect(await store.calendarEventLinks(), isEmpty);
    });
  });

  group('批量失败与恢复', () {
    test('批量写入中途失败时已成功项保留，失败项可重试且不重复', () async {
      final data = _season();
      platform.failCreateFor.add('apex:2026:1:Qualifying');

      final outcome = await service.subscribe(
        scope: SubscriptionScope.season,
        data: data,
        race: data.races.first,
        calendarId: 7,
        calendarEnabled: true,
      );

      expect(outcome.calendar?.failed, contains('apex:2026:1:Qualifying'));
      expect(outcome.calendar?.created, hasLength(5));
      final links = await store.calendarEventLinks();
      expect(links, hasLength(6));
      final failedLink = links.firstWhere(
        (link) => link.internalEventId == 'apex:2026:1:Qualifying',
      );
      expect(failedLink.syncStatus, CalendarSyncStatus.failed);
      final createdBefore = platform.created.length;

      platform.failCreateFor.clear();
      await service.subscribe(
        scope: SubscriptionScope.season,
        data: data,
        race: data.races.first,
        calendarId: 7,
        calendarEnabled: true,
      );

      expect(platform.created, hasLength(createdBefore + 1));
      final events = platform.events.values
          .where(
            (event) =>
                event['customAppUri'] == 'apex:2026:1:Qualifying',
          )
          .length;
      expect(events, 1);
    });
  });

  group('用户已有日历事件保护', () {
    test('归属标记不属于本应用的事件不会被删除', () async {
      final data = _season();
      await service.subscribe(
        scope: SubscriptionScope.session,
        data: data,
        race: data.races.first,
        session: data.races.first.sessions[1],
        calendarId: 7,
        calendarEnabled: true,
      );
      final foreignId = 4242;
      platform.events[foreignId] = <String, Object?>{
        'eventId': foreignId,
        'calendarId': 7,
        'title': '用户自己的安排',
        'startUtcMillis': 0,
        'endUtcMillis': 0,
        'tzName': 'Asia/Shanghai',
        'allDay': false,
        'reminderMinutes': const <int>[],
        'customAppPackage': 'com.example.other',
        'customAppUri': 'other',
      };

      await service.cancelSubscription(
        (await store.subscriptions()).single.subscriptionId,
      );

      expect(platform.deleted, isNot(contains(foreignId)));
      expect(platform.events.containsKey(foreignId), isTrue);
    });

    test('归属标记不匹配时平台拒绝更新，事件内容保持不变', () async {
      final data = _season();
      await service.subscribe(
        scope: SubscriptionScope.session,
        data: data,
        race: data.races.first,
        session: data.races.first.sessions[1],
        calendarId: 7,
        calendarEnabled: true,
      );
      final eventId = platform.createdEventIds.single;
      platform.events[eventId] = <String, Object?>{
        ...platform.events[eventId]!,
        'customAppPackage': 'com.example.other',
        'title': '被别人改写的事件',
      };

      final moved = _season(qualifyingStart: DateTime.utc(2026, 3, 7, 7));
      await service.syncSchedule(moved);

      expect(
        platform.events[eventId]!['title'],
        '被别人改写的事件',
      );
    });
  });

  group('冲突处理', () {
    test('赛程没有变化时也能发现用户手动修改过的事件', () async {
      final data = _season();
      await service.subscribe(
        scope: SubscriptionScope.session,
        data: data,
        race: data.races.first,
        session: data.races.first.sessions[1],
        calendarId: 7,
        calendarEnabled: true,
      );
      final eventId = platform.createdEventIds.single;
      platform.editEvent(eventId, title: '我在日历里改的标题');

      // The schedule itself did not change at all. The event must still be
      // verified, otherwise a manual edit would pass unnoticed.
      final report = await service.syncSchedule(_season());

      expect(report.conflicts, contains('apex:2026:1:Qualifying'));
      final link = await store.calendarEventLink('apex:2026:1:Qualifying');
      expect(link?.syncStatus, CalendarSyncStatus.conflict);
      // The event is never overwritten silently.
      expect(platform.events[eventId]!['title'], '我在日历里改的标题');
    });

    test('赛程没有变化时也能发现用户手动删除过的事件并重建', () async {
      final data = _season();
      await service.subscribe(
        scope: SubscriptionScope.session,
        data: data,
        race: data.races.first,
        session: data.races.first.sessions[1],
        calendarId: 7,
        calendarEnabled: true,
      );
      final eventId = platform.createdEventIds.single;
      platform.events.remove(eventId);

      final report = await service.syncSchedule(_season());

      expect(report.missing, contains('apex:2026:1:Qualifying'));
      final link = await store.calendarEventLink('apex:2026:1:Qualifying');
      expect(link?.syncStatus, CalendarSyncStatus.synced);
      // The event exists again in the system calendar.
      expect(platform.events.containsKey(eventId), isFalse);
      final rebuilt = platform.events.values.where(
        (event) => event['customAppUri'] == 'apex:2026:1:Qualifying',
      );
      expect(rebuilt, hasLength(1));
    });

    test('用户选择保留修改后不会被后续同步覆盖', () async {
      final data = _season();
      await service.subscribe(
        scope: SubscriptionScope.session,
        data: data,
        race: data.races.first,
        session: data.races.first.sessions[1],
        calendarId: 7,
        calendarEnabled: true,
      );
      final eventId = platform.createdEventIds.single;
      platform.editEvent(eventId, title: '我改的标题');

      await service.syncSchedule(_season());
      await service.resolveConflict(
        'apex:2026:1:Qualifying',
        ConflictResolution.keepUserEdit,
      );

      // The schedule moves on, but the user version stays untouched.
      final report = await service.syncSchedule(
        _season(qualifyingStart: DateTime.utc(2026, 3, 7, 9)),
      );
      expect(report.conflicts, isEmpty);
      expect(platform.events[eventId]!['title'], '我改的标题');
      final link = await store.calendarEventLink('apex:2026:1:Qualifying');
      expect(link?.syncStatus, CalendarSyncStatus.edited);
    });

    test('保留我的修改会把用户版本作为新的基线', () async {
      final data = _season();
      await service.subscribe(
        scope: SubscriptionScope.session,
        data: data,
        race: data.races.first,
        session: data.races.first.sessions[1],
        calendarId: 7,
        calendarEnabled: true,
      );
      final eventId = platform.createdEventIds.single;
      platform.editEvent(eventId, title: '我改的标题');

      final moved = _season(qualifyingStart: DateTime.utc(2026, 3, 7, 7));
      final report = await service.syncSchedule(moved);
      expect(report.conflicts, contains('apex:2026:1:Qualifying'));

      await service.resolveConflict(
        'apex:2026:1:Qualifying',
        ConflictResolution.keepUserEdit,
      );

      final link = await store.calendarEventLink('apex:2026:1:Qualifying');
      // The user version becomes the new baseline. The status records that
      // the entry was edited on purpose, so the next synchronisation does
      // not overwrite it.
      expect(link?.syncStatus, CalendarSyncStatus.edited);
      expect(platform.events[eventId]!['title'], '我改的标题');
    });

    test('使用官方赛程覆盖会写回官方时间', () async {
      final data = _season();
      await service.subscribe(
        scope: SubscriptionScope.session,
        data: data,
        race: data.races.first,
        session: data.races.first.sessions[1],
        calendarId: 7,
        calendarEnabled: true,
      );
      final eventId = platform.createdEventIds.single;
      platform.editEvent(eventId, title: '我改的标题');

      final moved = _season(qualifyingStart: DateTime.utc(2026, 3, 7, 7));
      await service.syncSchedule(moved);
      await service.resolveConflict(
        'apex:2026:1:Qualifying',
        ConflictResolution.overwriteWithOfficial,
      );

      expect(
        platform.events[eventId]!['startUtcMillis'],
        DateTime.utc(2026, 3, 7, 7).millisecondsSinceEpoch,
      );
      final link = await store.calendarEventLink('apex:2026:1:Qualifying');
      expect(link?.syncStatus, CalendarSyncStatus.synced);
    });

    test('取消订阅会移除冲突事件本身', () async {
      final data = _season();
      await service.subscribe(
        scope: SubscriptionScope.session,
        data: data,
        race: data.races.first,
        session: data.races.first.sessions[1],
        calendarId: 7,
        calendarEnabled: true,
      );
      final eventId = platform.createdEventIds.single;
      platform.editEvent(eventId, title: '我改的标题');

      final moved = _season(qualifyingStart: DateTime.utc(2026, 3, 7, 7));
      await service.syncSchedule(moved);
      await service.resolveConflict(
        'apex:2026:1:Qualifying',
        ConflictResolution.cancelSubscription,
      );

      expect(platform.events.containsKey(eventId), isFalse);
      expect(await store.calendarEventLinks(), isEmpty);
    });
  });

  group('赛事消失与待核实', () {
    test('消失的赛事环节进入待核实，保留后不再提示', () async {
      final data = _season();
      await service.subscribe(
        scope: SubscriptionScope.season,
        data: data,
        race: data.races.first,
        calendarId: 7,
        calendarEnabled: true,
      );
      final created = platform.created.length;

      final report = await service.syncSchedule(_season(raceCount: 1));
      expect(report.disappeared, isNotEmpty);

      final pending = await service.pendingReviewSessions();
      expect(pending, isNotEmpty);
      for (final snapshot in pending) {
        await service.keepDisappearedSession(snapshot.internalEventId);
      }
      expect(await service.pendingReviewSessions(), isEmpty);
      expect(platform.deleted, isEmpty);
      expect(platform.created, hasLength(created));
    });

    test('确认移除后只删除本应用创建的事件', () async {
      final data = _season();
      await service.subscribe(
        scope: SubscriptionScope.season,
        data: data,
        race: data.races.first,
        calendarId: 7,
        calendarEnabled: true,
        reminderEnabled: true,
      );
      await service.syncSchedule(_season(raceCount: 1));

      final pending = await service.pendingReviewSessions();
      final target = pending.first.internalEventId;
      final link = await store.calendarEventLink(target);
      final eventId = link?.systemEventId;

      await service.confirmDisappearedCancellation(target);

      expect(platform.deleted, contains(eventId));
      expect(await store.calendarEventLink(target), isNull);
    });
  });

  group('时间变化', () {
    test('系统时间变化后未过期的提醒会被重新安排', () async {
      final data = _season();
      await service.subscribe(
        scope: SubscriptionScope.season,
        data: data,
        race: data.races.first,
        reminderEnabled: true,
      );
      final before = platform.scheduled.length;

      now = DateTime.utc(2026, 1, 1, 13);
      final outcome = await service.reschedulePendingReminders();

      expect(outcome.scheduled, isNotEmpty);
      expect(platform.scheduled.length, greaterThan(before));
    });

    test('系统时间变化后已过期的提醒不会被重新安排', () async {
      final data = _season();
      await service.subscribe(
        scope: SubscriptionScope.season,
        data: data,
        race: data.races.first,
        reminderEnabled: true,
      );
      final scheduledBefore = platform.scheduled.length;

      now = DateTime.utc(2027, 1, 1);
      final outcome = await service.reschedulePendingReminders();

      expect(outcome.expired, isNotEmpty);
      expect(platform.scheduled.length, scheduledBefore);
      final states = (await store.reminders())
          .map((item) => item.state)
          .toSet();
      expect(states.contains(ReminderState.expired), isTrue);
    });
  });

  group('数据库结构', () {
    test('建表语句覆盖全部业务表', () {
      final statements = AppDatabaseSchema.createStatements.join('\n');
      for (final table in const [
        'session_snapshot',
        'subscription',
        'calendar_event_link',
        'reminder',
        'sync_run',
      ]) {
        expect(statements, contains('CREATE TABLE $table'));
      }
      expect(statements, contains('review_state'));
    });

    test('从旧版本升级到当前版本会补齐复核状态列', () {
      final statements = AppDatabaseSchema.statementsForUpgrade(1, 2);
      expect(statements, hasLength(1));
      expect(statements.single, contains('review_state'));
      expect(AppDatabaseSchema.version, 3);
      expect(SqfliteAppStore.schemaVersion, AppDatabaseSchema.version);
    });

    test('升级到当前版本会重建事件映射并允许空的事件编号', () {
      final statements = AppDatabaseSchema.statementsForUpgrade(2, 3);
      expect(statements, isNotEmpty);
      expect(statements.join(' '), contains('CREATE TABLE calendar_event_link_v3'));
      expect(statements.join(' '), contains('NULLIF(system_event_id, 0)'));
      expect(statements.join(' '), contains('CREATE TABLE subscription_event'));
    });

    test('已是最新版本时不需要迁移语句', () {
      expect(AppDatabaseSchema.statementsForUpgrade(2, 2), isEmpty);
    });
  });
}

SeasonData _season({
  int raceCount = 2,
  DateTime? qualifyingStart,
}) {
  final races = <Race>[];
  for (var round = 1; round <= raceCount; round++) {
    final qualifying =
        qualifyingStart ?? DateTime.utc(2026, 3, round == 1 ? 7 : 14, 5);
    final race = DateTime.utc(2026, 3, round == 1 ? 8 : 15, 5);
    races.add(
      Race(
        round: round,
        season: '2026',
        name: '测试大奖赛 $round',
        circuit: '测试赛道',
        circuitId: 'albert_park',
        location: '墨尔本',
        country: '澳大利亚',
        start: race,
        hasExplicitTime: true,
        dateText: '2026-03-${round == 1 ? '08' : '15'}',
        tzName: 'Australia/Melbourne',
        status: RaceStatus.upcoming,
        sessions: [
          RaceSession(
            sessionKey: 'FirstPractice',
            name: '第一次练习',
            start: DateTime.utc(2026, 3, round == 1 ? 6 : 13, 1),
            hasExplicitTime: true,
            dateText: '2026-03-${round == 1 ? '06' : '13'}',
            tzName: 'Australia/Melbourne',
          ),
          RaceSession(
            sessionKey: 'Qualifying',
            name: '排位赛',
            start: qualifying,
            hasExplicitTime: true,
            dateText: '2026-03-${round == 1 ? '07' : '14'}',
            tzName: 'Australia/Melbourne',
          ),
          RaceSession(
            sessionKey: 'Race',
            name: '正赛',
            start: race,
            hasExplicitTime: true,
            dateText: '2026-03-${round == 1 ? '08' : '15'}',
            tzName: 'Australia/Melbourne',
          ),
        ],
      ),
    );
  }
  return SeasonData(
    season: '2026',
    races: races,
    standings: const [],
    fetchedAt: DateTime.utc(2026, 1, 1),
    sourceName: 'Jolpica F1',
  );
}
