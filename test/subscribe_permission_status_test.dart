import 'package:apex_radio/data/calendar_gateway.dart';
import 'package:apex_radio/data/calendar_service.dart';
import 'package:apex_radio/domain/race.dart';
import 'package:apex_radio/pages/subscribe_flow_view.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_calendar_platform.dart';
import 'support/memory_app_store.dart';

/// The permission messages must not survive the permission itself.
///
/// A user can grant a permission in the system settings while the flow is
/// open. The message that reported the missing permission then describes a
/// state that no longer exists, so the flow has to drop it.
void main() {
  late FakeCalendarPlatform platform;
  late MemoryAppStore store;
  late CalendarService service;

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

  Future<void> pumpFlow(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SubscribeFlowView(
            service: service,
            data: _season(),
            asSheet: false,
            now: () => now,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('通知权限被拒时说明原因', (tester) async {
    platform.notifications = false;
    platform.denyNotificationRequest = true;
    await pumpFlow(tester);

    await tester.tap(find.byKey(const Key('subscribe-feature-reminder')));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('未获得通知权限，本地提醒无法弹出通知。'),
      findsOneWidget,
    );
    final tile = tester.widget<SwitchListTile>(
      find.descendant(
        of: find.byKey(const Key('subscribe-feature-reminder')),
        matching: find.byType(SwitchListTile),
      ),
    );
    expect(tile.value, isFalse);
  });

  testWidgets('权限在系统设置里被授予后旧提示自动消失', (tester) async {
    platform.notifications = false;
    platform.denyNotificationRequest = true;
    await pumpFlow(tester);

    await tester.tap(find.byKey(const Key('subscribe-feature-reminder')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('未获得通知权限，本地提醒无法弹出通知。'),
      findsOneWidget,
    );

    // The user grants the permission in the system settings and comes back.
    platform.notifications = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(
      find.textContaining('未获得通知权限，本地提醒无法弹出通知。'),
      findsNothing,
    );
    // The switch follows the permission, because the user asked for it.
    final tile = tester.widget<SwitchListTile>(
      find.descendant(
        of: find.byKey(const Key('subscribe-feature-reminder')),
        matching: find.byType(SwitchListTile),
      ),
    );
    expect(tile.value, isTrue);
  });

  testWidgets('日历权限被拒时说明原因', (tester) async {
    platform.calendarRead = false;
    platform.calendarWrite = false;
    platform.denyCalendarRequest = true;
    await pumpFlow(tester);

    await tester.tap(find.byKey(const Key('subscribe-feature-calendar')));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('未获得系统日历读写权限'),
      findsOneWidget,
    );
  });

  testWidgets('日历权限后来被授予后旧提示自动消失', (tester) async {
    platform.calendarRead = false;
    platform.calendarWrite = false;
    platform.denyCalendarRequest = true;
    await pumpFlow(tester);

    await tester.tap(find.byKey(const Key('subscribe-feature-calendar')));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('未获得系统日历读写权限'),
      findsOneWidget,
    );

    platform.calendarRead = true;
    platform.calendarWrite = true;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(
      find.textContaining('未获得系统日历读写权限'),
      findsNothing,
    );

    // The step that picks the calendar says what every option means, so
    // the user knows what is written where and what it costs.
    await tester.tap(find.byKey(const Key('subscribe-step-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('subscribe-scope-season')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('subscribe-step-next')));
    await tester.pumpAndSettle();

    expect(find.text('选择目标日历'), findsOneWidget);
    expect(find.byKey(const Key('subscribe-calendar-help')), findsOneWidget);
    expect(find.byKey(const Key('subscribe-calendar-manage')), findsOneWidget);
    expect(
      find.textContaining('所属账号：test@example.com'),
      findsOneWidget,
    );
    expect(find.textContaining('将写入 1 个赛事环节'), findsOneWidget);
    expect(find.textContaining('开赛时提醒'), findsOneWidget);
  });
}

/// A season that is still running, so the flow asks for no season.
SeasonData _season() {
  final start = DateTime.utc(2027, 3, 14, 5);
  return SeasonData(
    season: '2027',
    races: [
      Race(
        round: 1,
        season: '2027',
        name: '测试大奖赛',
        circuit: '测试赛道',
        circuitId: 'circuit_1',
        location: '墨尔本',
        country: '澳大利亚',
        start: start,
        hasExplicitTime: true,
        status: RaceStatus.upcoming,
        sessions: [
          RaceSession(
            sessionKey: 'Race',
            name: '正赛',
            start: start,
            hasExplicitTime: true,
          ),
        ],
      ),
    ],
    standings: const [],
    fetchedAt: DateTime.utc(2026, 12, 8, 12),
  );
}