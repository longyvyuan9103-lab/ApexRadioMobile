import 'package:apex_radio/data/calendar_gateway.dart';
import 'package:apex_radio/data/calendar_service.dart';
import 'package:apex_radio/domain/calendar.dart';
import 'package:apex_radio/domain/race.dart';
import 'package:apex_radio/pages/subscribe_flow_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_calendar_platform.dart';
import 'support/memory_app_store.dart';

/// A season that has run every race of its calendar has nothing left to
/// subscribe, so the flow asks about the season that comes next as soon as
/// it opens, before it asks for anything else.
void main() {
  late FakeCalendarPlatform platform;
  late MemoryAppStore store;
  late CalendarService service;

  // The clock sits after the end of the 2026 season.
  final now = DateTime.utc(2026, 12, 8, 12);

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

  Future<SubscribeFlowResult?> pumpFlow(
    WidgetTester tester, {
    required SeasonData data,
    SeasonData? next,
    Future<SeasonData?> Function()? prepare,
    VoidCallback? cancelled,
    Key? flowKey,
  }) async {
    SubscribeFlowResult? result;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SubscribeFlowView(
            key: flowKey,
            service: service,
            data: data,
            asSheet: false,
            now: () => now,
            nextSeason: next,
            onPrepareNextSeason: prepare,
            onCompleted: (value) async => result = value,
            onCancelled: cancelled,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return result;
  }

  Future<void> goToScope(WidgetTester tester) async {
    await tester.tap(find.byKey(const Key('subscribe-feature-reminder')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('subscribe-step-next')));
    await tester.pumpAndSettle();
  }

  testWidgets('进入订阅流程即提示当前赛季已完结', (tester) async {
    await pumpFlow(tester, data: _finishedSeason(), next: _nextSeason());

    // The question comes before the flow asks for the features.
    expect(find.text('当前赛季所有赛程均已完结'), findsOneWidget);
    expect(
      find.text('2026 赛季的所有赛事环节都已结束，无法再订阅本季赛程。'),
      findsOneWidget,
    );
    expect(
      find.text('是否改为订阅 2027 赛季的全部赛程？'),
      findsOneWidget,
    );
  });

  testWidgets('确认后进入范围选择页并切换到下一赛季', (tester) async {
    await pumpFlow(tester, data: _finishedSeason(), next: _nextSeason());

    await tester.tap(find.byKey(const Key('subscribe-season-completed-next')));
    await tester.pumpAndSettle();

    expect(find.text('当前赛季所有赛程均已完结'), findsNothing);
    expect(find.text('选择订阅范围'), findsOneWidget);
    expect(
      find.textContaining('已切换到 2027 赛季'),
      findsOneWidget,
    );
    // The scope step belongs to the season that comes next.
    expect(
      find.textContaining('2027 赛季 · 按整个赛季或某一站赛事订阅。'),
      findsOneWidget,
    );
    expect(
      find.text('24 场赛事的所有赛事环节。'),
      findsOneWidget,
    );
    // The step says what is picked, so the user knows what will be
    // subscribed and in which season.
    expect(
      find.textContaining('当前选择：整个赛季'),
      findsOneWidget,
    );
    expect(
      find.textContaining('2027 赛季 · 48 个赛事环节'),
      findsOneWidget,
    );
  });

  testWidgets('选择下一赛季后可以在该赛季里选整季或分站', (tester) async {
    await pumpFlow(tester, data: _finishedSeason(), next: _nextSeason());

    await tester.tap(find.byKey(const Key('subscribe-season-completed-next')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('subscribe-scope-season')), findsOneWidget);
    expect(find.byKey(const Key('subscribe-scope-race-picker')), findsOneWidget);

    // The picker lists the weekends of the season that comes next.
    await tester.tap(find.byKey(const Key('subscribe-scope-race-picker')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('subscribe-picker-race-1')), findsOneWidget);
  });

  testWidgets('暂不订阅时直接退回', (tester) async {
    var cancelled = false;
    await pumpFlow(
      tester,
      data: _finishedSeason(),
      next: _nextSeason(),
      cancelled: () => cancelled = true,
    );

    await tester.tap(find.byKey(const Key('subscribe-season-completed-cancel')));
    await tester.pumpAndSettle();

    expect(cancelled, isTrue);
    expect(find.text('当前赛季所有赛程均已完结'), findsNothing);
    expect(find.text('选择订阅范围'), findsNothing);
  });

  testWidgets('没有下一赛季时说明本季已无可订阅赛程', (tester) async {
    var cancelled = false;
    await pumpFlow(
      tester,
      data: _finishedSeason(),
      cancelled: () => cancelled = true,
    );

    expect(
      find.text('2026 赛季所有赛程均已完结，下一赛季赛程尚未公布。'),
      findsOneWidget,
    );
    // The flow stays open, so the user can read the page and leave it
    // with the back button.
    expect(cancelled, isFalse);
    expect(find.text('当前赛季所有赛程均已完结'), findsNothing);
    // The flow does not move on to the scope step of the season that is
    // over: nothing in that season can be subscribed any more.
    expect(find.text('选择订阅范围'), findsNothing);

    // The season that comes next is not published, so the flow does not
    // ask for it at the start.
    await pumpFlow(
      tester,
      data: _finishedSeason(),
      prepare: () async => null,
      flowKey: const Key('flow-without-next-season'),
    );
    expect(find.text('选择订阅范围'), findsNothing);

    // The user asks for the next season on the scope step. The read
    // fails, so the flow says so and stays where it is instead of
    // showing a scope of the season that is over.
    await tester.tap(find.byKey(const Key('subscribe-feature-reminder')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('subscribe-step-next')));
    await tester.pumpAndSettle();
    expect(find.text('选择订阅范围'), findsOneWidget);

    await tester.tap(find.byKey(const Key('subscribe-scope-season')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('subscribe-season-switch-next')), findsOneWidget);

    await tester.tap(find.byKey(const Key('subscribe-season-switch-next')));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('下一赛季赛程暂不可用'),
      findsOneWidget,
    );
    expect(find.text('选择订阅范围'), findsOneWidget);
  });

  testWidgets('结果携带的是改订后的下一赛季', (tester) async {
    SubscribeFlowResult? confirmed;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SubscribeFlowView(
            service: service,
            data: _finishedSeason(),
            asSheet: false,
            now: () => now,
            nextSeason: _nextSeason(),
            onCompleted: (value) async => confirmed = value,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('subscribe-season-completed-next')));
    await tester.pumpAndSettle();

    // The scope step comes first, and it asks for the features when none
    // is chosen yet.
    await tester.tap(find.byKey(const Key('subscribe-step-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('subscribe-feature-reminder')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('subscribe-step-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('subscribe-step-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('subscribe-step-next')));
    await tester.pumpAndSettle();

    expect(find.text('确认订阅'), findsWidgets);
    expect(find.text('2027'), findsOneWidget);

    await tester.tap(find.byKey(const Key('subscribe-confirm-submit')));
    await tester.pumpAndSettle();

    expect(confirmed, isNotNull);
    expect(confirmed!.season.season, '2027');
    expect(confirmed!.selection.scope, SubscriptionScope.season);

    // The page writes the subscription with the season the result carries,
    // so the subscription lands in the season that comes next.
    await service.subscribe(
      scope: confirmed!.selection.scope,
      data: confirmed!.season,
      race: confirmed!.selection.race,
      calendarId: 7,
      calendarEnabled: true,
    );
    final subscriptions = await store.subscriptions();
    expect(subscriptions, hasLength(1));
    expect(subscriptions.single.season, '2027');
    expect(subscriptions.single.scope, SubscriptionScope.season);
  });

  testWidgets('赛季仍在进行时不弹出完结提示', (tester) async {
    await pumpFlow(tester, data: _runningSeason(), next: _nextSeason());

    expect(find.text('当前赛季所有赛程均已完结'), findsNothing);
    expect(find.text('选择订阅范围'), findsNothing);

    await goToScope(tester);
    expect(find.text('选择订阅范围'), findsOneWidget);
  });
}

/// The 2026 season, with every race already over.
SeasonData _finishedSeason() => _season(
  season: '2026',
  start: DateTime.utc(2026, 3, 8, 5),
);

/// The season that comes next.
SeasonData _nextSeason() => _season(
  season: '2027',
  start: DateTime.utc(2027, 3, 14, 5),
);

/// A season that is still running.
SeasonData _runningSeason() => _season(
  season: '2026',
  start: DateTime.utc(2027, 3, 14, 5),
);

SeasonData _season({required String season, required DateTime start}) {
  final races = <Race>[];
  final count = season == '2027' ? 24 : 1;
  for (var i = 0; i < count; i++) {
    final index = i + 1;
    races.add(
      Race(
        round: i + 1,
        season: season,
        name: '测试大奖赛 $index',
        circuit: '测试赛道',
        circuitId: 'circuit_$index',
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
    season: season,
    races: races,
    standings: const [],
    fetchedAt: DateTime.utc(2026, 12, 8, 12),
  );
}