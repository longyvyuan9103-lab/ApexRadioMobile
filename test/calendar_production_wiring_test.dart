import 'package:apex_radio/data/calendar_gateway.dart';
import 'package:apex_radio/data/calendar_service.dart';
import 'package:apex_radio/data/race_repository.dart';
import 'package:apex_radio/data/schedule_controller.dart';
import 'package:apex_radio/domain/calendar.dart';
import 'package:apex_radio/domain/race.dart';
import 'package:apex_radio/pages/calendar_page.dart';
import 'package:apex_radio/pages/main_shell.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_calendar_platform.dart';
import 'support/memory_app_store.dart';

/// Tests for the production wiring of [CalendarService.syncSchedule].
///
/// The service layer was complete before this wiring existed; what is tested
/// here is the trigger: the schedule fingerprint that decides whether a
/// synchronisation runs, the production entry point that runs it, and the
/// manual entry point on the calendar page.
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

  group('赛程指纹', () {
    test('相同内容的赛程指纹相同', () {
      expect(
        scheduleSyncFingerprint(_season()),
        scheduleSyncFingerprint(_season()),
      );
    });

    test('开赛时间变化时指纹不同', () {
      expect(
        scheduleSyncFingerprint(_season()),
        isNot(
          scheduleSyncFingerprint(
            _season(qualifyingStart: DateTime.utc(2026, 3, 7, 7)),
          ),
        ),
      );
    });

    test('结束时间变化时指纹不同', () {
      // The end time reaches the calendar event, so a change of it must
      // trigger a synchronisation as well.
      expect(
        scheduleSyncFingerprint(_season()),
        isNot(
          scheduleSyncFingerprint(
            _season(qualifyingEnd: DateTime.utc(2026, 3, 7, 6)),
          ),
        ),
      );
    });
  });

  group('生产同步入口', () {
    test('没有订阅时跳过同步，不产生任何安排', () async {
      final outcome = await syncScheduleForProduction(
        service: service,
        data: _season(),
      );

      expect(outcome.skipped, isTrue);
      expect(outcome.error, isNull);
      expect(platform.scheduled, isEmpty);
      expect(await store.reminders(), isEmpty);
    });

    test('赛程改期后提醒按新赛程重排', () async {
      await subscribeSeason(data: _season());
      final before = (await store.reminder(reminderId))!.triggerUtcMillis;

      final outcome = await syncScheduleForProduction(
        service: service,
        data: _season(qualifyingStart: DateTime.utc(2026, 3, 7, 7)),
      );

      expect(outcome.error, isNull);
      expect(outcome.report!.rescheduledReminders, contains(qualifying));
      final after = (await store.reminder(reminderId))!.triggerUtcMillis;
      expect(
        after,
        DateTime.utc(2026, 3, 7, 7).millisecondsSinceEpoch -
            const Duration(minutes: 10).inMilliseconds,
      );
      expect(after, isNot(before));
    });

    test('同步失败时返回错误，而不是抛出异常', () async {
      final broken = CalendarService(
        store: _FailingStore(),
        gateway: CalendarGateway(),
        now: () => now,
      );

      final outcome = await syncScheduleForProduction(
        service: broken,
        data: _season(),
      );

      expect(outcome.ok, isFalse);
      expect(outcome.error, contains('store unavailable'));
    });
  });

  group('日历页的手动同步', () {
    testWidgets('点击检查赛程变更后提示按新赛程重排提醒', (tester) async {
      await subscribeSeason(data: _season());
      final controller = ScheduleController(
        _SeasonRepository(_season(qualifyingStart: DateTime.utc(2026, 3, 7, 7))),
      );
      await controller.load();

      await tester.pumpWidget(
        MaterialApp(
          home: CalendarPage(scheduleController: controller, service: service),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('calendar-check-schedule')));
      await tester.pumpAndSettle();

      expect(find.textContaining('按新赛程重排提醒 1'), findsOneWidget);
      final record = (await store.reminder(reminderId))!;
      expect(
        record.triggerUtcMillis,
        DateTime.utc(2026, 3, 7, 7).millisecondsSinceEpoch -
            const Duration(minutes: 10).inMilliseconds,
      );
    });

    testWidgets('赛程尚未加载时给出提示而不是崩溃', (tester) async {
      final controller = ScheduleController(
        _FailingRaceRepository(),
      );
      await controller.load();

      await tester.pumpWidget(
        MaterialApp(
          home: CalendarPage(scheduleController: controller, service: service),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('calendar-check-schedule')));
      await tester.pumpAndSettle();

      expect(find.text('赛程尚未加载，请先在赛程页刷新。'), findsOneWidget);
    });

    testWidgets('自动同步失败的原因会在页面上显示', (tester) async {
      final controller = ScheduleController(_SeasonRepository(_season()));
      await controller.load();

      await tester.pumpWidget(
        MaterialApp(
          home: CalendarPage(
            scheduleController: controller,
            service: service,
            autoSyncError: '平台拒绝写入',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('自动同步未完成'), findsOneWidget);
      expect(find.text('平台拒绝写入'), findsOneWidget);
    });
  });
}

/// A store that cannot be opened, used for the failure path.
class _FailingStore extends MemoryAppStore {
  @override
  Future<void> open() async {
    throw StateError('store unavailable');
  }
}

/// A repository that always fails, used for the empty schedule.
class _FailingRaceRepository extends RaceRepository {
  @override
  Future<SeasonData> fetchCurrentSeason() async {
    throw StateError('schedule unavailable');
  }
}

/// A repository that returns one fixed season.
class _SeasonRepository extends RaceRepository {
  _SeasonRepository(this.data);

  final SeasonData data;

  @override
  Future<SeasonData> fetchCurrentSeason() async => data;
}

SeasonData _season({
  DateTime? qualifyingStart,
  DateTime? qualifyingEnd,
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
            end: qualifyingEnd,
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