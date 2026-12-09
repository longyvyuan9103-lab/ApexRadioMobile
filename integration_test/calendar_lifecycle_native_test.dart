import 'package:apex_radio/data/calendar_gateway.dart';
import 'package:apex_radio/data/calendar_service.dart';
import 'package:apex_radio/data/sqflite_app_store.dart';
import 'package:apex_radio/domain/calendar.dart';
import 'package:apex_radio/domain/race.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// Lifecycle of a calendar event against the real Android calendar provider.
///
/// The tests wait for a change that is made outside the application, exactly
/// like a change the user makes in the calendar application. The change is
/// applied by the test host with the `content` command of the platform, so
/// the application never performs the write itself.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  final gateway = CalendarGateway();

  late List<CalendarTarget> calendars;
  late SqfliteAppStore store;
  late CalendarService service;

  const editedEventId = 'apex:2026:901:Qualifying';
  const deletedEventId = 'apex:2026:902:Qualifying';

  setUpAll(() async {
    final capabilities = await gateway.capabilities();
    if (!capabilities.canWriteCalendar) {
      final result = await gateway.requestCalendarPermission();
      if (!result.granted) {
        fail('日历权限未获得，无法验证原生日历行为。');
      }
    }
    calendars = (await gateway.listCalendars()).where((item) => item.canWrite).toList();
    if (calendars.isEmpty) {
      fail('设备上没有可写的系统日历，无法验证原生日历行为。');
    }
  });

  setUp(() async {
    store = SqfliteAppStore(databaseName: 'apex_itest_lifecycle.db');
    service = CalendarService(store: store, gateway: gateway);
    await store.open();
  });

  tearDown(() async {
    await store.close();
  });

  testWidgets('用户手动修改事件后识别冲突且不静默覆盖', (tester) async {
    final data = _season(round: 901);
    await service.subscribe(
      scope: SubscriptionScope.session,
      data: data,
      race: data.races.first,
      session: data.races.first.sessions.first,
      calendarId: calendars.first.id,
      calendarEnabled: true,
    );
    final link = await store.calendarEventLink(editedEventId);
    expect(link?.systemEventId, isNotNull);
    final eventId = link!.systemEventId!;

    // The host edits the event in the system calendar. The application only
    // reads, so the change is exactly the one a user would make.
    final changed = await _waitFor(
      () async {
        final records = await gateway.readEvents([eventId]);
        if (records.isEmpty) return false;
        return records.single.title == '用户在日历里改过的标题';
      },
      timeout: const Duration(seconds: 180),
    );
    expect(changed, isTrue, reason: '宿主没有在超时时间内修改系统日历事件。');

    final report = await service.syncSchedule(_season(round: 901));
    expect(report.conflicts, contains(editedEventId));
    final after = await store.calendarEventLink(editedEventId);
    expect(after?.syncStatus, CalendarSyncStatus.conflict);

    // The manual version is still there, nothing was overwritten.
    final records = await gateway.readEvents([eventId]);
    expect(records.single.title, '用户在日历里改过的标题');
  });

  testWidgets('用户手动删除事件后识别缺失并重建', (tester) async {
    final data = _season(round: 902);
    await service.subscribe(
      scope: SubscriptionScope.session,
      data: data,
      race: data.races.first,
      session: data.races.first.sessions.first,
      calendarId: calendars.first.id,
      calendarEnabled: true,
    );
    final link = await store.calendarEventLink(deletedEventId);
    expect(link?.systemEventId, isNotNull);
    final eventId = link!.systemEventId!;

    final gone = await _waitFor(
      () async => (await gateway.readEvents([eventId])).isEmpty,
      timeout: const Duration(seconds: 180),
    );
    expect(gone, isTrue, reason: '宿主没有在超时时间内删除系统日历事件。');

    final report = await service.syncSchedule(_season(round: 902));
    expect(report.missing, contains(deletedEventId));

    final rebuilt = await store.calendarEventLink(deletedEventId);
    expect(rebuilt?.syncStatus, CalendarSyncStatus.synced);
    expect(rebuilt?.systemEventId, isNotNull);
    final records = await gateway.readEvents([rebuilt!.systemEventId!]);
    expect(records, hasLength(1));
  });

  testWidgets('取消订阅只删除本应用创建的事件', (tester) async {
    const foreignEventId = int.fromEnvironment('FOREIGN_EVENT_ID');
    final data = _season(round: 903);
    await service.subscribe(
      scope: SubscriptionScope.session,
      data: data,
      race: data.races.first,
      session: data.races.first.sessions.first,
      calendarId: calendars.first.id,
      calendarEnabled: true,
    );
    final own = await store.calendarEventLink('apex:2026:903:Qualifying');
    expect(own?.systemEventId, isNotNull);

    await service.cancelSubscription(
      'sub:session:2026:903:Qualifying',
    );

    expect(await gateway.readEvents([own!.systemEventId!]), isEmpty);
    if (foreignEventId > 0) {
      // The event of another application is never touched.
      final foreign = await gateway.readEvents([foreignEventId]);
      expect(foreign, hasLength(1));
      final refused = await gateway.deleteEvents([foreignEventId]);
      expect(refused.single.success, isFalse);
      expect(await gateway.readEvents([foreignEventId]), hasLength(1));
    } else {
      // ignore: avoid_print
      print('未提供 FOREIGN_EVENT_ID，跳过他人事件校验。');
    }
  });
}

/// Waits until [condition] reports true.
Future<bool> _waitFor(
  Future<bool> Function() condition, {
  required Duration timeout,
}) async {
  final deadline = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(deadline)) {
    if (await condition()) return true;
    await Future<void>.delayed(const Duration(milliseconds: 800));
  }
  return false;
}

/// Builds a season with a single race and a single qualifying session.
SeasonData _season({required int round}) {
  final qualifying = DateTime.utc(2026, 3, 7, 5);
  final race = Race(
    round: round,
    season: '2026',
    name: '集成验证大奖赛 $round',
    circuit: '墨尔本赛道',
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
        sessionKey: 'Qualifying',
        name: '排位赛',
        start: qualifying,
        hasExplicitTime: true,
        dateText: '2026-03-07',
        tzName: 'Australia/Melbourne',
      ),
    ],
  );
  return SeasonData(
    season: '2026',
    races: [race],
    standings: const [],
    fetchedAt: DateTime.utc(2026, 1, 1),
    sourceName: '集成验证',
  );
}
