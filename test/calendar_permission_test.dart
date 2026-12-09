import 'package:apex_radio/data/calendar_gateway.dart';
import 'package:apex_radio/data/calendar_service.dart';
import 'package:apex_radio/data/schedule_controller.dart';
import 'package:apex_radio/pages/calendar_page.dart';
import 'package:apex_radio/pages/permission_settings_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_calendar_platform.dart';
import 'support/fake_services.dart';
import 'support/memory_app_store.dart';

void main() {
  late FakeCalendarPlatform platform;
  late MemoryAppStore store;
  late CalendarService service;

  setUp(() {
    platform = FakeCalendarPlatform();
    // Start from a fresh install where no permission was granted yet.
    platform.calendarRead = false;
    platform.calendarWrite = false;
    platform.notifications = false;
    platform.exactAlarms = false;
    platform.install();
    store = MemoryAppStore();
    service = CalendarService(
      store: store,
      gateway: CalendarGateway(),
      now: () => DateTime.utc(2026, 1, 1, 12),
    );
  });

  tearDown(() {
    platform.dispose();
  });

  Future<void> pumpCalendarPage(WidgetTester tester) async {
    final controller = ScheduleController(FakeRaceRepository());
    await controller.load();
    await tester.pumpWidget(
      MaterialApp(
        home: CalendarPage(scheduleController: controller, service: service),
      ),
    );
    await tester.pumpAndSettle();
  }

  Future<void> openSubscribeFlow(WidgetTester tester) async {
    await pumpCalendarPage(tester);
    await tester.tap(find.byKey(const Key('calendar-subscribe-open')));
    await tester.pumpAndSettle();
  }

  testWidgets('打开页面不会申请任何权限', (tester) async {
    await pumpCalendarPage(tester);

    expect(platform.requested, isEmpty);
  });

  testWidgets('打开订阅流程不会申请任何权限', (tester) async {
    await openSubscribeFlow(tester);

    expect(platform.requested, isEmpty);
  });

  testWidgets('开启系统日历同步时才申请日历权限', (tester) async {
    await openSubscribeFlow(tester);

    await tester.tap(find.byKey(const Key('subscribe-feature-calendar')));
    await tester.pumpAndSettle();

    expect(platform.requested, contains('calendarRead'));
    expect(platform.requested, contains('calendarWrite'));
    expect(platform.requested, isNot(contains('notifications')));
  });

  testWidgets('开启本地提醒时才申请通知权限', (tester) async {
    await openSubscribeFlow(tester);

    await tester.tap(find.byKey(const Key('subscribe-feature-reminder')));
    await tester.pumpAndSettle();

    expect(platform.requested, contains('notifications'));
    expect(platform.requested, isNot(contains('calendarRead')));
  });

  testWidgets('权限被拒绝时功能保持关闭并说明原因', (tester) async {
    platform.denyCalendarRequest = true;
    await openSubscribeFlow(tester);

    await tester.tap(find.byKey(const Key('subscribe-feature-calendar')));
    await tester.pumpAndSettle();

    expect(find.textContaining('未获得系统日历读写权限'), findsOneWidget);
    final tile = tester.widget<SwitchListTile>(
      find.descendant(
        of: find.byKey(const Key('subscribe-feature-calendar')),
        matching: find.byType(SwitchListTile),
      ),
    );
    expect(tile.value, isFalse);
  });

  testWidgets('永久拒绝后不再弹系统对话框而是引导到设置', (tester) async {
    platform.calendarRead = false;
    platform.calendarWrite = false;
    platform.permanentlyDenied.add('calendarRead');
    platform.requested.add('calendarRead');
    await openSubscribeFlow(tester);

    await tester.tap(find.byKey(const Key('subscribe-feature-calendar')));
    await tester.pumpAndSettle();

    expect(find.textContaining('永久拒绝'), findsWidgets);
  });

  testWidgets('从系统设置返回后会重新检查权限状态', (tester) async {
    platform.calendarRead = false;
    platform.calendarWrite = false;
    platform.denied.add('calendarRead');
    platform.requested.add('calendarRead');
    await tester.pumpWidget(
      MaterialApp(home: PermissionSettingsPage(service: service)),
    );
    await tester.pumpAndSettle();
    final calendarRow = find.byKey(const Key('permission-row-系统日历（读取）'));
    expect(
      find.descendant(of: calendarRow, matching: find.text('已拒绝')),
      findsOneWidget,
    );

    // The user grants the permission in the system settings and comes back.
    platform.calendarRead = true;
    platform.calendarWrite = true;
    platform.denied.remove('calendarRead');
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(
      find.descendant(of: calendarRow, matching: find.text('已授权')),
      findsOneWidget,
    );
  });

  testWidgets('权限管理页列出全部权限并可跳转系统设置', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: PermissionSettingsPage(service: service)),
    );
    await tester.pumpAndSettle();

    expect(find.text('系统日历（读取）'), findsOneWidget);
    expect(find.text('系统日历（写入）'), findsOneWidget);
    expect(find.text('发送通知'), findsOneWidget);
    expect(find.text('精确闹钟'), findsOneWidget);

    await tester.tap(find.byKey(const Key('permission-open-app-settings')));
    await tester.pumpAndSettle();
    expect(platform.settingsOpened, 1);
  });

  testWidgets('权限管理页在授权后更新状态', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: PermissionSettingsPage(service: service)),
    );
    await tester.pumpAndSettle();
    expect(find.textContaining('未申请'), findsWidgets);

    final notificationRow = find.byKey(const Key('permission-row-发送通知'));
    await tester.tap(
      find.descendant(of: notificationRow, matching: find.text('授权')),
    );
    await tester.pumpAndSettle();

    expect(platform.notifications, isTrue);
    expect(find.textContaining('已授权'), findsWidgets);
  });
}
