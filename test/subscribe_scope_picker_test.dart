import 'package:apex_radio/data/calendar_gateway.dart';
import 'package:apex_radio/data/calendar_service.dart';
import 'package:apex_radio/domain/race.dart';
import 'package:apex_radio/pages/subscribe_flow_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_calendar_platform.dart';
import 'support/memory_app_store.dart';

/// The scope step of the subscription flow.
///
/// The step shows two choices instead of the whole calendar, and the
/// warning about the races that already started says exactly what the user
/// needs to know before the subscription is written.
void main() {
  late FakeCalendarPlatform platform;
  late MemoryAppStore store;
  late CalendarService service;

  final now = DateTime.utc(2026, 3, 10, 12);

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

  Future<void> pumpFlow(
    WidgetTester tester, {
    required SeasonData data,
    DateTime? clock,
  }) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SubscribeFlowView(
            service: service,
            data: data,
            asSheet: false,
            now: clock == null ? null : () => clock,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  /// Walks to the scope step.
  ///
  /// The flow asks for the features first, so the scope step is only
  /// reached after a feature is turned on.
  Future<void> goToScope(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('subscribe-feature-reminder')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('subscribe-step-next')));
    await tester.pumpAndSettle();
  }

  testWidgets('范围步骤只显示两个入口而不是整张赛程', (tester) async {
    await pumpFlow(tester, data: _season());

    await goToScope(tester);

    expect(find.text('选择订阅范围'), findsOneWidget);
    expect(find.byKey(const Key('subscribe-scope-season')), findsOneWidget);
    expect(find.byKey(const Key('subscribe-scope-race-picker')), findsOneWidget);
    // The races of the season are not listed on the step itself.
    expect(find.byKey(const Key('subscribe-picker-race-1')), findsNothing);
  });

  testWidgets('选择某一站会打开可滚动的分站选择弹窗', (tester) async {
    await pumpFlow(tester, data: _season(), clock: now);

    await goToScope(tester);
    await tester.tap(find.byKey(const Key('subscribe-scope-race-picker')));
    await tester.pumpAndSettle();

    // The weekend that is over is not offered: every one of its sessions
    // has started, so there is nothing left to subscribe.
    expect(find.byKey(const Key('subscribe-picker-race-1')), findsNothing);
    expect(find.byKey(const Key('subscribe-picker-race-2')), findsOneWidget);
    // The left out weekend is counted, so the user learns about it.
    expect(find.byKey(const Key('subscribe-picker-hidden')), findsOneWidget);

    await tester.tap(find.byKey(const Key('subscribe-picker-race-2')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('subscribe-picker-whole-race')), findsOneWidget);
    expect(
      find.byKey(const Key('subscribe-picker-session-2-Qualifying')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('subscribe-picker-whole-race')));
    await tester.pumpAndSettle();

    // The step says what is picked, and the card of the choice is the one
    // that is marked.
    expect(find.byKey(const Key('subscribe-scope-current')), findsOneWidget);
    expect(
      find.textContaining('当前选择：第 2 轮 · 测试大奖赛 2'),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('subscribe-scope-season')),
        matching: find.byIcon(Icons.check_circle_rounded),
      ),
      findsNothing,
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('subscribe-scope-race-picker')),
        matching: find.byIcon(Icons.check_circle_rounded),
      ),
      findsOneWidget,
    );
  });

  testWidgets('整季已有比赛完成时提示只能订阅剩余赛事', (tester) async {
    await pumpFlow(tester, data: _season(), clock: now);

    await goToScope(tester);
    await tester.tap(find.byKey(const Key('subscribe-scope-season')));
    await tester.pumpAndSettle();

    expect(find.text('部分赛事已经结束'), findsOneWidget);
    expect(
      find.text('有比赛已经完成，只能订阅剩下的全部比赛。'),
      findsOneWidget,
    );
    expect(find.textContaining('已完成 1 站'), findsOneWidget);
    expect(find.textContaining('已开赛 1 站'), findsOneWidget);

    await tester.tap(find.byKey(const Key('subscribe-season-warning-confirm')));
    await tester.pumpAndSettle();

    expect(find.text('部分赛事已经结束'), findsNothing);
  });

  testWidgets('用户取消提示后不会选中整季', (tester) async {
    await pumpFlow(tester, data: _season(), clock: now);

    await goToScope(tester);
    await tester.tap(find.byKey(const Key('subscribe-scope-season')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('subscribe-season-warning-cancel')));
    await tester.pumpAndSettle();

    expect(find.text('部分赛事已经结束'), findsNothing);
    expect(find.byKey(const Key('subscribe-scope-change')), findsNothing);
  });

  testWidgets('没有比赛开始时不会弹出整季提示', (tester) async {
    await pumpFlow(
      tester,
      data: _season(),
      clock: DateTime.utc(2026, 1, 1, 12),
    );

    await goToScope(tester);
    await tester.tap(find.byKey(const Key('subscribe-scope-season')));
    await tester.pumpAndSettle();

    expect(find.text('部分赛事已经结束'), findsNothing);
  });
}

/// A season with one race that is over, one that runs and one ahead.
SeasonData _season() {
  Race race({
    required int round,
    required DateTime start,
    required RaceStatus status,
  }) {
    return Race(
      round: round,
      season: '2026',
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
    );
  }

  return SeasonData(
    season: '2026',
    races: [
      race(
        round: 1,
        start: DateTime.utc(2026, 3, 1, 5),
        status: RaceStatus.completed,
      ),
      race(
        round: 2,
        start: DateTime.utc(2026, 3, 11, 5),
        status: RaceStatus.next,
      ),
      race(
        round: 3,
        start: DateTime.utc(2026, 4, 12, 5),
        status: RaceStatus.upcoming,
      ),
    ],
    standings: const [],
    fetchedAt: DateTime.utc(2026, 3, 10, 12),
  );
}