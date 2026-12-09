import 'package:apex_radio/data/calendar_gateway.dart';
import 'package:apex_radio/data/calendar_service.dart';
import 'package:apex_radio/data/race_result_repository.dart';
import 'package:apex_radio/data/schedule_controller.dart';
import 'package:apex_radio/domain/calendar.dart';
import 'package:apex_radio/domain/race.dart';
import 'package:apex_radio/domain/session_result.dart';
import 'package:apex_radio/pages/schedule_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_calendar_platform.dart';
import 'support/fake_services.dart';
import 'support/memory_app_store.dart';

/// The schedule page shows one season, or two when the season is over.
///
/// The switch between the two seasons is the shape of the page the user
/// asked for, and the subscription of a single weekend starts from the
/// card of that weekend.
void main() {
  late FakeCalendarPlatform platform;
  late CalendarService service;

  final now = DateTime.utc(2026, 12, 8, 12);

  setUp(() {
    platform = FakeCalendarPlatform();
    platform.install();
  });

  tearDown(() {
    platform.dispose();
  });

  Race race({
    required int round,
    required DateTime start,
    required RaceStatus status,
    String season = '2026',
  }) {
    return Race(
      round: round,
      season: season,
      name: '测试大奖赛 $round',
      circuit: '测试赛道',
      circuitId: 'circuit_$round',
      location: '墨尔本',
      country: '澳大利亚',
      start: start,
      hasExplicitTime: true,
      status: status,
      sessions: [
        RaceSession(
          sessionKey: 'Race',
          name: '正赛',
          start: start,
          hasExplicitTime: true,
        ),
      ],
    );
  }

  SeasonData finishedSeason() => SeasonData(
    season: '2026',
    races: [
      race(
        round: 1,
        start: DateTime.utc(2026, 3, 8, 5),
        status: RaceStatus.completed,
      ),
      race(
        round: 2,
        start: DateTime.utc(2026, 12, 6, 5),
        status: RaceStatus.completed,
      ),
    ],
    standings: const [],
    fetchedAt: now,
  );

  SeasonData nextSeason() => SeasonData(
    season: '2027',
    races: [
      race(
        round: 1,
        start: DateTime.utc(2027, 3, 14, 5),
        status: RaceStatus.upcoming,
        season: '2027',
      ),
    ],
    standings: const [],
    fetchedAt: now,
  );

  Future<ScheduleController> pumpSchedule(
    WidgetTester tester, {
    required SeasonData current,
    SeasonData? next,
  }) async {
    final source = FakeScheduleSource(
      seasons: next == null ? const {} : {2027: next.races},
    );
    final controller = ScheduleController(
      FakeRaceRepository(season: current),
      multiSource: source,
      now: () => now,
    );
    service = CalendarService(
      store: MemoryAppStore(),
      gateway: CalendarGateway(),
      now: () => now,
    );
    await controller.load();
    await tester.pumpWidget(
      MaterialApp(
        home: SchedulePage(
          controller: controller,
          resultRepository: _NoResultRepository(),
          calendarService: service,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return controller;
  }

  testWidgets('赛季结束后出现下赛季与本赛季两个标签', (tester) async {
    await pumpSchedule(
      tester,
      current: finishedSeason(),
      next: nextSeason(),
    );

    expect(find.text('下赛季'), findsOneWidget);
    expect(find.text('本赛季（已完成）'), findsOneWidget);
    expect(find.byKey(const Key('season-tab-0')), findsOneWidget);
    expect(find.byKey(const Key('season-tab-1')), findsOneWidget);
  });

  testWidgets('两个赛季各自保留筛选与列表', (tester) async {
    await pumpSchedule(
      tester,
      current: finishedSeason(),
      next: nextSeason(),
    );

    // The next season is the page that opens first.
    expect(find.byKey(const Key('race-list-next')), findsOneWidget);

    await tester.tap(find.byKey(const Key('season-tab-1')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('race-list')), findsOneWidget);
    expect(find.text('2026 赛季'), findsOneWidget);
  });

  testWidgets('赛程页打开时显示下赛季，并高亮下赛季标签', (tester) async {
    await pumpSchedule(
      tester,
      current: finishedSeason(),
      next: nextSeason(),
    );

    // The page opens on the season that comes next, and the label of that
    // season is the one the tab bar marks.
    expect(find.text('2027 赛季'), findsOneWidget);
    expect(find.text('2026 赛季'), findsNothing);
    expect(find.byKey(const Key('race-list-next')), findsOneWidget);

    final theme = Theme.of(tester.element(find.byType(SchedulePage)));
    final nextLabel = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const Key('season-tab-0')),
        matching: find.text('下赛季'),
      ),
    );
    expect(nextLabel.style?.color, theme.colorScheme.primary);
  });

  testWidgets('赛季还在进行时只显示一个赛季', (tester) async {
    final current = SeasonData(
      season: '2026',
      races: [
        race(
          round: 1,
          start: DateTime.utc(2026, 3, 8, 5),
          status: RaceStatus.completed,
        ),
        race(
          round: 2,
          start: DateTime.utc(2027, 3, 14, 5),
          status: RaceStatus.upcoming,
        ),
      ],
      standings: const [],
      fetchedAt: now,
    );
    await pumpSchedule(tester, current: current, next: nextSeason());

    expect(find.text('下赛季'), findsNothing);
    expect(find.byKey(const Key('race-list')), findsOneWidget);
  });

  testWidgets('右上角可以进入订阅赛程页面', (tester) async {
    final controller = await pumpSchedule(
      tester,
      current: finishedSeason(),
      next: nextSeason(),
    );

    expect(find.byKey(const Key('schedule-open-subscribe')), findsOneWidget);
    // The season on screen is not subscribed, so the bell opens the flow.
    final open = tester.widget<IconButton>(
      find.byKey(const Key('schedule-open-subscribe')),
    );
    expect(open.onPressed, isNotNull);

    await tester.tap(find.byKey(const Key('schedule-open-subscribe')));
    await tester.pumpAndSettle();

    expect(find.text('订阅赛程'), findsOneWidget);
    expect(find.byKey(const Key('subscribe-page-back')), findsOneWidget);

    Navigator.of(
      tester.element(find.byKey(const Key('subscribe-page-back'))),
    ).pop();
    await tester.pumpAndSettle();
    expect(find.text('订阅赛程'), findsNothing);

    // After the subscription the bell is marked and cannot be pressed
    // any more, so the user does not walk into the flow again.
    final season = nextSeason();
    await service.subscribe(
      scope: SubscriptionScope.season,
      data: season,
      race: season.races.first,
      calendarId: 7,
      calendarEnabled: true,
    );
    await controller.refresh();
    await tester.pumpAndSettle();

    final subscribed = tester.widget<IconButton>(
      find.byKey(const Key('schedule-open-subscribe')),
    );
    expect(subscribed.onPressed, isNull);
    expect(
      find.descendant(
        of: find.byKey(const Key('schedule-open-subscribe')),
        matching: find.byIcon(Icons.notifications_active_rounded),
      ),
      findsOneWidget,
    );
  });

  testWidgets('每张分站卡片提供订阅本站入口', (tester) async {
    await pumpSchedule(
      tester,
      current: finishedSeason(),
      next: nextSeason(),
    );

    expect(find.byKey(const Key('race-subscribe-1')), findsOneWidget);
  });
}

/// A repository that has no result, so the page never asks for one.
class _NoResultRepository implements RaceResultRepository {
  @override
  Future<SessionResult> fetchResult({
    required String season,
    required int round,
    required SessionResultType type,
    DateTime? sessionStart,
    bool force = false,
  }) async {
    throw UnimplementedError();
  }

  @override
  void dispose() {}
}