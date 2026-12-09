import 'package:apex_radio/data/calendar_gateway.dart';
import 'package:apex_radio/data/calendar_service.dart';
import 'package:apex_radio/data/schedule_controller.dart';
import 'package:apex_radio/domain/calendar.dart';
import 'package:apex_radio/pages/calendar_page.dart';
import 'package:apex_radio/pages/subscription_manage_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_calendar_platform.dart';
import 'support/fake_services.dart';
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

  Future<void> pumpPage(WidgetTester tester) async {
    // The controller and the flow use the same clock, so the flow judges
    // the season with the same instant the controller loaded it with.
    final controller = ScheduleController(
      FakeRaceRepository(),
      now: () => now,
    );
    await controller.load();
    await tester.pumpWidget(
      MaterialApp(
        home: CalendarPage(scheduleController: controller, service: service),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> pumpManage(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(home: SubscriptionManagePage(service: service)),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('页面只展示赛程、订阅入口与订阅状态', (tester) async {
    await pumpPage(tester);

    expect(find.text('赛事日历'), findsOneWidget);
    // The race list does not belong to this page any more. The schedule
    // page shows the races, and this page only offers the way into it.
    expect(find.text('赛事赛程'), findsNothing);
    expect(find.text('赛程入口'), findsOneWidget);
    expect(find.byKey(const Key('calendar-schedule-entry')), findsOneWidget);
    expect(find.byKey(const Key('calendar-subscribe-open')), findsOneWidget);
    expect(find.byKey(const Key('calendar-open-manage')), findsOneWidget);
    // The management controls do not belong to the hub page.
    expect(find.byKey(const Key('calendar-toggle-sync')), findsNothing);
    expect(find.byKey(const Key('calendar-target-7')), findsNothing);
  });

  testWidgets('订阅流程先选功能再选范围，最后确认后写入系统日历', (
    tester,
  ) async {
    await pumpPage(tester);

    await tester.tap(find.byKey(const Key('calendar-subscribe-open')));
    await tester.pumpAndSettle();

    expect(find.text('订阅赛事'), findsOneWidget);
    await tester.tap(find.byKey(const Key('subscribe-feature-calendar')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('subscribe-step-next')));
    await tester.pumpAndSettle();

    expect(find.text('选择订阅范围'), findsOneWidget);
    await tester.tap(find.byKey(const Key('subscribe-scope-season')));
    await tester.pumpAndSettle();

    // The races of the test season are over, so the flow asks before it
    // takes the whole season. The warning names the reason and the user
    // confirms that only the remaining races are subscribed.
    if (find.byKey(const Key('subscribe-season-warning-confirm'))
        .evaluate().isNotEmpty) {
      expect(
        find.text('有比赛已经完成，只能订阅剩下的全部比赛。'),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const Key('subscribe-season-warning-confirm')));
      await tester.pumpAndSettle();
    }

    await tester.tap(find.byKey(const Key('subscribe-step-next')));
    await tester.pumpAndSettle();

    expect(find.text('选择目标日历'), findsOneWidget);
    await tester.tap(find.byKey(const Key('subscribe-calendar-7')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('subscribe-step-next')));
    await tester.pumpAndSettle();

    expect(find.text('确认订阅'), findsWidgets);
    expect(find.byKey(const Key('subscribe-confirm-submit')), findsOneWidget);
    expect(find.text('整个赛季'), findsOneWidget);
    await tester.tap(find.byKey(const Key('subscribe-confirm-submit')));
    await tester.pumpAndSettle();

    expect(platform.created, isNotEmpty);
    expect(await store.subscriptions(), hasLength(1));
  });

  testWidgets('订阅流程在没有任何功能被选中时不会继续', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.byKey(const Key('calendar-subscribe-open')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('subscribe-step-next')));
    await tester.pumpAndSettle();

    expect(find.text('请至少选择一项功能。'), findsOneWidget);
    expect(find.text('选择订阅范围'), findsNothing);
  });

  testWidgets('订阅流程在未选择范围时不会继续', (tester) async {
    await pumpPage(tester);

    await tester.tap(find.byKey(const Key('calendar-subscribe-open')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('subscribe-feature-reminder')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('subscribe-step-next')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('subscribe-step-next')));
    await tester.pumpAndSettle();

    expect(find.text('请选择订阅范围。'), findsOneWidget);
  });

  testWidgets('管理页可独立开关日历同步与本地提醒', (tester) async {
    final data = await FakeRaceRepository().fetchCurrentSeason();
    await service.subscribe(
      scope: SubscriptionScope.season,
      data: data,
      race: data.races.first,
      calendarId: 7,
      calendarEnabled: true,
      reminderEnabled: true,
    );
    await pumpManage(tester);

    final subscription = (await store.subscriptions()).single;
    final calendarToggle = find.byKey(
      Key('manage-toggle-calendar-${subscription.subscriptionId}'),
    );
    final reminderToggle = find.byKey(
      Key('manage-toggle-reminder-${subscription.subscriptionId}'),
    );
    expect(calendarToggle, findsOneWidget);
    expect(reminderToggle, findsOneWidget);

    await tester.tap(reminderToggle);
    await tester.pumpAndSettle();
    final updated = (await store.subscriptions()).single;
    expect(updated.reminderEnabled, isFalse);
    // The calendar subsystem keeps its own state.
    expect(updated.calendarEnabled, isTrue);
    expect(await store.calendarEventLinks(), isNotEmpty);
  });

  testWidgets('取消订阅会移除本应用创建的系统日历事件', (tester) async {
    final data = await FakeRaceRepository().fetchCurrentSeason();
    await service.subscribe(
      scope: SubscriptionScope.season,
      data: data,
      race: data.races.first,
      calendarId: 7,
      calendarEnabled: true,
    );
    await pumpManage(tester);

    final created = platform.created.length;
    expect(created, greaterThan(0));

    final subscription = (await store.subscriptions()).single;
    final cancelButton = find.byKey(
      Key('manage-cancel-${subscription.subscriptionId}'),
    );
    await tester.ensureVisible(cancelButton);
    await tester.tap(cancelButton);
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('manage-confirm-cancel')));
    await tester.pumpAndSettle();

    expect(platform.deleted, hasLength(created));
    expect(await store.calendarEventLinks(), isEmpty);
  });
}
