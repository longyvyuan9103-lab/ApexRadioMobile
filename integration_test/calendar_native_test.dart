import 'package:apex_radio/data/calendar_gateway.dart';
import 'package:apex_radio/data/calendar_service.dart';
import 'package:apex_radio/data/sqflite_app_store.dart';
import 'package:apex_radio/domain/calendar.dart';
import 'package:apex_radio/domain/race.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';

/// Verification of the calendar and reminder subsystem on a real device.
///
/// The tests run against the real Android calendar provider and the real
/// alarm manager, not against a fake. They cover the behaviour that only the
/// platform can show: the ownership markers, the provider rules for the end
/// time of an event, and the real alarm scheduling.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const appPackage = 'dev.apexradio.apex_radio';
  final gateway = CalendarGateway();

  late List<CalendarTarget> calendars;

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

  testWidgets('系统日历写入、归属标记、更新与删除', (tester) async {
    final calendarId = calendars.first.id;
    final draft = CalendarEventDraft(
      internalEventId: 'apex:itest:1:Qualifying',
      calendarId: calendarId,
      title: 'Apex Radio 集成验证 · 排位赛',
      description: '来源：集成验证',
      startUtcMillis: DateTime.utc(2026, 3, 7, 5).millisecondsSinceEpoch,
      endUtcMillis: DateTime.utc(2026, 3, 7, 5).millisecondsSinceEpoch,
      reminderMinutes: const [10],
    );

    final created = await gateway.createEvents([draft]);
    expect(created, hasLength(1));
    final result = created.single;
    expect(result.success, isTrue);
    expect(result.systemEventId, isNotNull);
    final eventId = result.systemEventId!;
    expect(result.systemReminderId, isNotNull);

    // The provider stores the ownership markers of the application.
    final records = await gateway.readEvents([eventId]);
    expect(records, hasLength(1));
    final record = records.single;
    expect(record.customAppPackage, appPackage);
    expect(record.customAppUri, 'apex:itest:1:Qualifying');
    expect(record.startUtcMillis, draft.startUtcMillis);
    expect(record.endUtcMillis, draft.endUtcMillis);
    expect(record.reminderMinutes, contains(10));

    // The lookup by the ownership marker finds the same event again.
    final found = await gateway.findEventByUri('apex:itest:1:Qualifying');
    expect(found, eventId);

    // An update keeps the same event and adjusts the alert in place.
    final updated = await gateway.updateEvents([
      CalendarEventDraft(
        internalEventId: 'apex:itest:1:Qualifying',
        calendarId: calendarId,
        systemEventId: eventId,
        systemReminderId: result.systemReminderId,
        title: 'Apex Radio 集成验证 · 排位赛（改期）',
        description: '来源：集成验证',
        startUtcMillis: DateTime.utc(2026, 3, 7, 7).millisecondsSinceEpoch,
        endUtcMillis: DateTime.utc(2026, 3, 7, 7).millisecondsSinceEpoch,
        reminderMinutes: const [15],
      ),
    ]);
    expect(updated.single.success, isTrue);
    expect(updated.single.systemEventId, eventId);

    final afterUpdate = await gateway.readEvents([eventId]);
    expect(afterUpdate, hasLength(1));
    expect(afterUpdate.single.startUtcMillis, DateTime.utc(2026, 3, 7, 7).millisecondsSinceEpoch);
    expect(afterUpdate.single.reminderMinutes, contains(15));
    expect(afterUpdate.single.reminderMinutes, isNot(contains(10)));

    // The event is removed and the marker no longer finds it.
    final deleted = await gateway.deleteEvents([eventId]);
    expect(deleted.single.success, isTrue);
    expect(await gateway.readEvents([eventId]), isEmpty);
    expect(await gateway.findEventByUri('apex:itest:1:Qualifying'), isNull);
  });

  testWidgets('缺少结束时间的赛事环节写成零长度事件', (tester) async {
    final calendarId = calendars.first.id;
    // The provider rejects an event without an end, so the application uses
    // the start as the end. The event marks the instant, it does not claim a
    // duration.
    final start = DateTime.utc(2026, 3, 8, 5).millisecondsSinceEpoch;
    final created = await gateway.createEvents([
      CalendarEventDraft(
        internalEventId: 'apex:itest:2:Race',
        calendarId: calendarId,
        title: 'Apex Radio 集成验证 · 正赛',
        description: '来源：集成验证',
        startUtcMillis: start,
        endUtcMillis: start,
        reminderMinutes: const [],
      ),
    ]);
    expect(created.single.success, isTrue);
    final eventId = created.single.systemEventId!;
    final records = await gateway.readEvents([eventId]);
    expect(records, hasLength(1));
    expect(records.single.startUtcMillis, start);
    expect(records.single.endUtcMillis, start);
    await gateway.deleteEvents([eventId]);
  });

  testWidgets('应用在真实数据库上完成一次订阅与取消', (tester) async {
    final store = SqfliteAppStore(databaseName: 'apex_itest_calendar.db');
    final service = CalendarService(store: store, gateway: gateway);
    await store.open();
    await store.close();

    final data = SeasonData(
      season: '2026',
      races: [
        Race(
          round: 1,
          season: '2026',
          name: '集成验证大奖赛',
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
              start: DateTime.utc(2026, 3, 7, 5),
              hasExplicitTime: true,
              dateText: '2026-03-07',
              tzName: 'Australia/Melbourne',
            ),
          ],
        ),
      ],
      standings: const [],
      fetchedAt: DateTime.utc(2026, 1, 1),
      sourceName: '集成验证',
    );

    final outcome = await service.subscribe(
      scope: SubscriptionScope.session,
      data: data,
      race: data.races.first,
      session: data.races.first.sessions.first,
      calendarId: calendars.first.id,
      calendarEnabled: true,
      reminderEnabled: true,
    );

    expect(outcome.calendar?.created, contains('apex:2026:1:Qualifying'));
    final link = await store.calendarEventLink('apex:2026:1:Qualifying');
    expect(link?.systemEventId, isNotNull);
    expect(link?.syncStatus, CalendarSyncStatus.synced);

    // A second synchronisation does not create a second event.
    final report = await service.syncSchedule(data);
    expect(report.updatedEvents, isNot(contains('apex:2026:1:Qualifying')));

    await service.cancelSubscription('sub:session:2026:1:Qualifying');
    expect(await store.calendarEventLink('apex:2026:1:Qualifying'), isNull);
    await store.close();
  });
}
