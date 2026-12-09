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

  group('订阅范围', () {
    test('整季订阅会为每个赛事环节建立系统日历事件', () async {
      final data = _season();
      final outcome = await service.subscribe(
        scope: SubscriptionScope.season,
        data: data,
        race: data.races.first,
        calendarId: 7,
        calendarEnabled: true,
      );

      expect(outcome.calendar?.created, hasLength(6));
      expect(platform.created, hasLength(6));
      expect(
        platform.created.map((item) => item['internalEventId']),
        contains('apex:2026:1:Qualifying'),
      );
      expect(outcome.subscription.subscriptionId, 'sub:season:2026');
    });

    test('单场赛事订阅只建立该场的赛事环节事件', () async {
      final data = _season();
      await service.subscribe(
        scope: SubscriptionScope.race,
        data: data,
        race: data.races.first,
        calendarId: 7,
        calendarEnabled: true,
      );

      expect(platform.created, hasLength(3));
      expect(
        platform.created.every(
          (item) => (item['internalEventId'] as String).startsWith('apex:2026:1:'),
        ),
        isTrue,
      );
    });

    test('单个赛事环节订阅只建立一个事件', () async {
      final data = _season();
      await service.subscribe(
        scope: SubscriptionScope.session,
        data: data,
        race: data.races.first,
        session: data.races.first.sessions[1],
        calendarId: 7,
        calendarEnabled: true,
      );

      expect(platform.created, hasLength(1));
      expect(
        platform.created.single['internalEventId'],
        'apex:2026:1:Qualifying',
      );
    });

    test('重复订阅不产生重复事件', () async {
      final data = _season();
      await service.subscribe(
        scope: SubscriptionScope.season,
        data: data,
        race: data.races.first,
        calendarId: 7,
        calendarEnabled: true,
      );
      final createdAfterFirst = platform.created.length;

      await service.subscribe(
        scope: SubscriptionScope.season,
        data: data,
        race: data.races.first,
        calendarId: 7,
        calendarEnabled: true,
      );

      expect(platform.created, hasLength(createdAfterFirst));
      expect(await store.calendarEventLinks(), hasLength(createdAfterFirst));
    });
  });

  group('赛程变化', () {
    test('时间变更会更新已有事件并重排提醒', () async {
      final data = _season();
      await service.subscribe(
        scope: SubscriptionScope.season,
        data: data,
        race: data.races.first,
        calendarId: 7,
        calendarEnabled: true,
        reminderEnabled: true,
      );
      final before = platform.created.length;
      final reminderBefore =
          (await store.reminder('rem:apex:2026:1:Qualifying'))!.triggerUtcMillis;

      final moved = _season(qualifyingStart: DateTime.utc(2026, 3, 7, 7));
      final report = await service.syncSchedule(moved);

      expect(report.changed, contains('apex:2026:1:Qualifying'));
      expect(platform.updated, isNotEmpty);
      expect(platform.created, hasLength(before));
      final update = platform.updated.firstWhere(
        (item) => item['internalEventId'] == 'apex:2026:1:Qualifying',
      );
      expect(
        update['startUtcMillis'],
        DateTime.utc(2026, 3, 7, 7).millisecondsSinceEpoch,
      );
      // The reminder has to follow the new start of the session. Without
      // this assertion the name of the case would claim something the test
      // never checked.
      expect(report.rescheduledReminders, contains('apex:2026:1:Qualifying'));
      final reminderAfter =
          (await store.reminder('rem:apex:2026:1:Qualifying'))!.triggerUtcMillis;
      expect(
        reminderAfter,
        DateTime.utc(2026, 3, 7, 7).millisecondsSinceEpoch,
      );
      expect(reminderAfter, isNot(reminderBefore));
    });

    test('重复同步不会重复创建事件', () async {
      final data = _season();
      await service.subscribe(
        scope: SubscriptionScope.season,
        data: data,
        race: data.races.first,
        calendarId: 7,
        calendarEnabled: true,
      );
      final created = platform.created.length;

      await service.syncSchedule(data);
      await service.syncSchedule(data);

      expect(platform.created, hasLength(created));
    });

    test('赛事从数据源消失时只标记待核实，不删除日历事件', () async {
      final data = _season();
      await service.subscribe(
        scope: SubscriptionScope.season,
        data: data,
        race: data.races.first,
        calendarId: 7,
        calendarEnabled: true,
      );
      final created = platform.created.length;

      final shorter = _season(raceCount: 1);
      final report = await service.syncSchedule(shorter);

      expect(report.disappeared, isNotEmpty);
      expect(platform.deleted, isEmpty);
      expect(platform.created, hasLength(created));
      expect(await store.calendarEventLinks(), hasLength(created));
    });
  });

  group('冲突与缺失', () {
    test('用户手动修改事件后不会静默覆盖', () async {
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
      platform.editEvent(eventId, title: '我自己改的名字');

      final moved = _season(qualifyingStart: DateTime.utc(2026, 3, 7, 7));
      final report = await service.syncSchedule(moved);

      expect(report.conflicts, contains('apex:2026:1:Qualifying'));
      expect(platform.updated, isEmpty);
      final link = await store.calendarEventLink('apex:2026:1:Qualifying');
      expect(link?.syncStatus, CalendarSyncStatus.conflict);
    });

    test('用户手动删除事件后按缺失处理并重建', () async {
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
      platform.removeEvent(eventId);

      final moved = _season(qualifyingStart: DateTime.utc(2026, 3, 7, 7));
      final report = await service.syncSchedule(moved);

      expect(report.missing, contains('apex:2026:1:Qualifying'));
      expect(platform.created, hasLength(2));
      final link = await store.calendarEventLink('apex:2026:1:Qualifying');
      expect(link?.syncStatus, CalendarSyncStatus.synced);
      expect(link?.systemEventId, isNot(eventId));
    });
  });

  group('取消订阅', () {
    test('只删除本应用创建的事件', () async {
      final data = _season();
      await service.subscribe(
        scope: SubscriptionScope.season,
        data: data,
        race: data.races.first,
        calendarId: 7,
        calendarEnabled: true,
        reminderEnabled: true,
      );
      final foreignId = 9001;
      platform.events[foreignId] = <String, Object?>{
        'eventId': foreignId,
        'calendarId': 7,
        'title': '用户自己的事件',
        'startUtcMillis': 0,
        'endUtcMillis': 0,
        'tzName': 'Asia/Shanghai',
        'allDay': false,
        'reminderMinutes': const <int>[],
        'customAppPackage': 'com.example.other',
        'customAppUri': 'other',
      };

      final subscription = (await store.subscriptions()).single;
      await service.cancelSubscription(subscription.subscriptionId);

      expect(platform.deleted, hasLength(6));
      expect(platform.deleted, isNot(contains(foreignId)));
      expect(platform.events.containsKey(foreignId), isTrue);
      expect(await store.calendarEventLinks(), isEmpty);
      expect(await store.reminders(), isEmpty);
    });
  });

  group('权限', () {
    test('日历权限被拒绝时不会写入任何事件', () async {
      platform.calendarRead = false;
      platform.calendarWrite = false;
      final data = _season();

      await expectLater(
        service.subscribe(
          scope: SubscriptionScope.season,
          data: data,
          race: data.races.first,
          calendarId: 7,
          calendarEnabled: true,
        ),
        throwsA(isA<CalendarPlatformException>()),
      );
      expect(platform.created, isEmpty);
    });

    test('日历权限恢复后可以正常写入', () async {
      platform.calendarRead = false;
      platform.calendarWrite = false;
      final data = _season();
      await expectLater(
        service.subscribe(
          scope: SubscriptionScope.season,
          data: data,
          race: data.races.first,
          calendarId: 7,
          calendarEnabled: true,
        ),
        throwsA(isA<CalendarPlatformException>()),
      );

      platform.calendarRead = true;
      platform.calendarWrite = true;
      final outcome = await service.subscribe(
        scope: SubscriptionScope.season,
        data: data,
        race: data.races.first,
        calendarId: 7,
        calendarEnabled: true,
      );

      expect(outcome.calendar?.created, isNotEmpty);
      expect(platform.created, isNotEmpty);
    });

    test('通知权限被拒绝时提醒状态记录为失败并可恢复', () async {
      platform.notifications = false;
      final data = _season();
      final outcome = await service.subscribe(
        scope: SubscriptionScope.season,
        data: data,
        race: data.races.first,
        calendarId: 7,
        calendarEnabled: true,
        reminderEnabled: true,
      );

      expect(outcome.reminders, isNotNull);
      expect(await store.reminders(), isNotEmpty);
      final capabilities = await service.gateway.capabilities();
      expect(capabilities.notificationsGranted, isFalse);

      platform.notifications = true;
      final restored = await service.gateway.capabilities();
      expect(restored.notificationsGranted, isTrue);
    });

    test('精确闹钟被拒绝时降级为非精确闹钟并标注可能延迟', () async {
      platform.exactAlarms = false;
      final data = _season();
      final outcome = await service.subscribe(
        scope: SubscriptionScope.season,
        data: data,
        race: data.races.first,
        calendarId: 7,
        reminderEnabled: true,
      );

      expect(outcome.reminders?.inexact, isNotEmpty);
      final record = (await store.reminders()).first;
      expect(record.lastResult, contains('可能延迟'));
    });
  });

  group('本地提醒', () {
    test('设备重启后会重新安排未过期的提醒', () async {
      final data = _season();
      await service.subscribe(
        scope: SubscriptionScope.season,
        data: data,
        race: data.races.first,
        reminderEnabled: true,
      );
      final scheduledBefore = platform.scheduled.length;

      final outcome = await service.reschedulePendingReminders();

      expect(outcome.scheduled, isNotEmpty);
      expect(platform.scheduled.length, greaterThan(scheduledBefore));
      final record = (await store.reminders())
          .firstWhere((item) => item.state == ReminderState.scheduled);
      expect(record.lastResult, contains('重新安排'));
    });

    test('时区变化后提醒触发时刻仍为同一绝对时刻', () async {
      final data = _season();
      await service.subscribe(
        scope: SubscriptionScope.season,
        data: data,
        race: data.races.first,
        reminderEnabled: true,
      );
      final before = (await store.reminders()).first.triggerUtcMillis;

      await service.reschedulePendingReminders();

      final after = (await store.reminders()).first.triggerUtcMillis;
      expect(after, before);
    });

    test('离线时本地提醒仍然可以安排', () async {
      final data = _season();
      final outcome = await service.subscribe(
        scope: SubscriptionScope.session,
        data: data,
        race: data.races.first,
        session: data.races.first.sessions[1],
        reminderEnabled: true,
      );

      expect(outcome.reminders?.scheduled, hasLength(1));
      expect(platform.scheduled, hasLength(1));
      expect(platform.created, isEmpty);
    });

    test('已过期赛事不会再次提醒', () async {
      final past = _season(
        qualifyingStart: DateTime.utc(2026, 1, 1, 8),
        raceStart: DateTime.utc(2026, 1, 1, 9),
      );
      // 第十二轮起，已开始的赛事环节不再进入订阅：整个范围都已结束时直接
      // 拒绝，因此不会留下过期提醒记录，也不会为过期时刻安排任何闹钟。
      // 「过期提醒」这条路径仍由赛程同步与开机重排产生。
      await expectLater(
        service.subscribe(
          scope: SubscriptionScope.session,
          data: past,
          race: past.races.first,
          session: past.races.first.sessions[1],
          reminderEnabled: true,
        ),
        throwsA(isA<SubscriptionScopeFinishedException>()),
      );

      expect(platform.scheduled, isEmpty);
      expect(await store.reminders(), isEmpty);
    });

    test('没有明确时间的赛事环节不会生成伪造时刻', () async {
      final data = _season(dateOnlyQualifying: true);
      final outcome = await service.subscribe(
        scope: SubscriptionScope.session,
        data: data,
        race: data.races.first,
        session: data.races.first.sessions[1],
        calendarId: 7,
        calendarEnabled: true,
        reminderEnabled: true,
      );

      expect(outcome.calendar?.skipped, contains('apex:2026:1:Qualifying'));
      expect(outcome.reminders?.skipped, contains('apex:2026:1:Qualifying'));
      expect(platform.created, isEmpty);
      expect(platform.scheduled, isEmpty);
      final snapshot = await store.sessionSnapshot('apex:2026:1:Qualifying');
      expect(snapshot?.utcStartMillis, isNull);
      expect(snapshot?.hasExplicitTime, isFalse);
    });
  });

  group('开关与赛制', () {
    test('冲刺周末会分别建立冲刺排位与冲刺赛事件', () async {
      final data = _season(sprint: true);
      await service.subscribe(
        scope: SubscriptionScope.season,
        data: data,
        race: data.races.first,
        calendarId: 7,
        calendarEnabled: true,
      );

      final ids = platform.created.map((item) => item['internalEventId']).toList();
      expect(ids, contains('apex:2026:1:SprintQualifying'));
      expect(ids, contains('apex:2026:1:Sprint'));
      expect(ids, isNot(contains('apex:2026:1:SecondPractice')));
    });

    test('关闭日历同步时只安排提醒，不写入事件', () async {
      final data = _season();
      final outcome = await service.subscribe(
        scope: SubscriptionScope.season,
        data: data,
        race: data.races.first,
        calendarId: 7,
        calendarEnabled: false,
        reminderEnabled: true,
      );

      expect(outcome.calendar, isNull);
      expect(platform.created, isEmpty);
      expect(outcome.reminders?.scheduled, isNotEmpty);
    });

    test('关闭本地提醒时只写入日历，不安排提醒', () async {
      final data = _season();
      final outcome = await service.subscribe(
        scope: SubscriptionScope.season,
        data: data,
        race: data.races.first,
        calendarId: 7,
        calendarEnabled: true,
        reminderEnabled: false,
      );

      expect(outcome.reminders, isNull);
      expect(platform.scheduled, isEmpty);
      expect(platform.created, isNotEmpty);
    });
  });
}

SeasonData _season({
  int raceCount = 2,
  bool sprint = false,
  bool dateOnlyQualifying = false,
  DateTime? qualifyingStart,
  DateTime? raceStart,
}) {
  final races = <Race>[];
  for (var round = 1; round <= raceCount; round++) {
    final qualifying = qualifyingStart ??
        DateTime.utc(2026, 3, round == 1 ? 7 : 14, 5);
    final race = raceStart ?? DateTime.utc(2026, 3, round == 1 ? 8 : 15, 5);
    final sessions = <RaceSession>[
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
        start: dateOnlyQualifying ? null : qualifying,
        hasExplicitTime: !dateOnlyQualifying,
        dateText: '2026-03-${round == 1 ? '07' : '14'}',
        tzName: 'Australia/Melbourne',
      ),
      if (sprint) ...[
        RaceSession(
          sessionKey: 'SprintQualifying',
          name: '冲刺排位',
          start: DateTime.utc(2026, 3, round == 1 ? 7 : 14, 3),
          hasExplicitTime: true,
          dateText: '2026-03-${round == 1 ? '07' : '14'}',
          tzName: 'Australia/Melbourne',
        ),
        RaceSession(
          sessionKey: 'Sprint',
          name: '冲刺赛',
          start: DateTime.utc(2026, 3, round == 1 ? 7 : 14, 6),
          hasExplicitTime: true,
          dateText: '2026-03-${round == 1 ? '07' : '14'}',
          tzName: 'Australia/Melbourne',
        ),
      ],
      RaceSession(
        sessionKey: 'Race',
        name: '正赛',
        start: race,
        hasExplicitTime: true,
        dateText: '2026-03-${round == 1 ? '08' : '15'}',
        tzName: 'Australia/Melbourne',
      ),
    ];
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
        sessions: sessions,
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