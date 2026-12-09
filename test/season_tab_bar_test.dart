import 'package:apex_radio/data/calendar_gateway.dart';
import 'package:apex_radio/data/calendar_service.dart';
import 'package:apex_radio/data/race_result_repository.dart';
import 'package:apex_radio/data/schedule_controller.dart';
import 'package:apex_radio/domain/race.dart';
import 'package:apex_radio/domain/session_result.dart';
import 'package:apex_radio/pages/schedule_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_calendar_platform.dart';
import 'support/fake_services.dart';
import 'support/memory_app_store.dart';

/// The bar that switches between the two seasons is a switch, not a
/// headline: it stays thin, and it folds away while the reader scrolls
/// down into the list of a season.
void main() {
  late FakeCalendarPlatform platform;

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

  SeasonData finishedSeason({int rounds = 12}) => SeasonData(
    season: '2026',
    races: [
      for (var round = 1; round <= rounds; round++)
        race(
          round: round,
          start: now.subtract(Duration(days: rounds - round + 1)),
          status: RaceStatus.completed,
        ),
    ],
    standings: const [],
    fetchedAt: now,
  );

  SeasonData nextSeason() => SeasonData(
    season: '2027',
    races: [
      for (var round = 1; round <= 12; round++)
        race(
          round: round,
          start: now.add(Duration(days: round * 14)),
          status: RaceStatus.upcoming,
          season: '2027',
        ),
    ],
    standings: const [],
    fetchedAt: now,
  );

  Future<void> pumpSchedule(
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
    await controller.load();
    await tester.pumpWidget(
      MaterialApp(
        home: SchedulePage(
          controller: controller,
          resultRepository: _NoResultRepository(),
          calendarService: CalendarService(
            store: MemoryAppStore(),
            gateway: CalendarGateway(),
            now: () => now,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('赛季切换标签更窄更矮', (tester) async {
    await pumpSchedule(
      tester,
      current: finishedSeason(),
      next: nextSeason(),
    );

    final tab = tester.getSize(find.byKey(const Key('season-tab-0')));
    // The tab hugs its label instead of taking half of the width.
    expect(tab.width, lessThan(120));
    expect(tab.height, lessThanOrEqualTo(32));

    final label = tester.widget<Text>(
      find.descendant(
        of: find.byKey(const Key('season-tab-0')),
        matching: find.text('下赛季'),
      ),
    );
    expect(label.style?.fontSize, lessThanOrEqualTo(13));
  });

  testWidgets('上滑列表时标签隐藏，回到顶部时重新出现', (tester) async {
    await pumpSchedule(
      tester,
      current: finishedSeason(),
      next: nextSeason(),
    );

    final bar = find.byKey(const Key('season-tab-bar'));
    expect(tester.getSize(bar).height, greaterThan(0));

    await tester.drag(
      find.byKey(const Key('race-list-next')),
      const Offset(0, -400),
    );
    await tester.pumpAndSettle();

    expect(tester.getSize(bar).height, 0);

    await tester.drag(
      find.byKey(const Key('race-list-next')),
      const Offset(0, 600),
    );
    await tester.pumpAndSettle();

    expect(tester.getSize(bar).height, greaterThan(0));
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