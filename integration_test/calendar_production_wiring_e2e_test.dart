import 'package:apex_radio/app.dart';
import 'package:apex_radio/data/calendar_gateway.dart';
import 'package:apex_radio/data/calendar_service.dart';
import 'package:apex_radio/data/race_repository.dart';
import 'package:apex_radio/data/sqflite_app_store.dart';
import 'package:apex_radio/domain/calendar.dart';
import 'package:apex_radio/domain/race.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:integration_test/integration_test.dart';

import '../test/support/fake_services.dart';

/// End to end check of the production wiring of [CalendarService.syncSchedule]
/// on a real Android device.
///
/// The whole production path runs here: the shell listens to the schedule
/// controller, the content fingerprint changes, the synchronisation runs and
/// the local reminder moves to the new session time through the real
/// platform channel.
void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  const reminderId = 'rem:apex:2026:1:Qualifying';
  const lead = Duration(minutes: 10);

  testWidgets('赛程改期后生产同步把提醒重排到新赛程', (tester) async {
    // The session is in the future of the device clock, otherwise the
    // service marks the reminder as expired instead of scheduling it.
    final baseStart = DateTime.now().toUtc().add(const Duration(days: 30));
    final base = _season(qualifyingStart: baseStart);
    final moved = _season(qualifyingStart: baseStart.add(const Duration(hours: 2)));
    final repository = _SwitchableRepository(base, moved);

    final store = SqfliteAppStore();
    final service = CalendarService(store: store, gateway: CalendarGateway());
    await store.open();

    // The user subscribes to the season with the local reminder switched on.
    await service.subscribe(
      scope: SubscriptionScope.season,
      data: base,
      race: base.races.first,
      reminderEnabled: true,
      rule: ReminderRule.leadMinutes,
      leadMinutes: lead.inMinutes,
    );
    final before = (await store.reminder(reminderId))!;
    expect(
      before.triggerUtcMillis,
      baseStart.millisecondsSinceEpoch - lead.inMilliseconds,
    );

    // The application starts with the unchanged schedule.
    await tester.pumpWidget(
      ApexRadioApp(
        raceRepository: repository,
        newsRepository: FakeNewsRepository(),
        newsTranslator: FakeNewsTranslator(),
        mediaPicker: FakeMediaPicker(),
        showBrandSplash: false,
      ),
    );
    await tester.pumpAndSettle();
    await tester.pump(const Duration(milliseconds: 500));

    // The upstream schedule moves the qualifying session by two hours.
    repository.movedMode = true;

    // The user refreshes the schedule on the schedule page. The shell
    // reacts to the new content on its own; nothing calls the service
    // directly.
    await tester.tap(find.text('赛程'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('schedule-refresh')));

    final rescheduled = await _waitFor(tester, () async {
      final record = await store.reminder(reminderId);
      return record != null &&
          record.triggerUtcMillis ==
              baseStart.add(const Duration(hours: 2)).millisecondsSinceEpoch -
                  lead.inMilliseconds;
    });

    expect(rescheduled, isTrue);
    final after = (await store.reminder(reminderId))!;
    expect(
      after.triggerUtcMillis,
      baseStart.add(const Duration(hours: 2)).millisecondsSinceEpoch -
          lead.inMilliseconds,
    );
    expect(after.triggerUtcMillis, isNot(before.triggerUtcMillis));
    expect(after.lastResult, contains('新赛程'));

    // The synchronisation itself is recorded in the local store.
    final runs = await store.syncRuns();
    expect(runs, isNotEmpty);
    expect(runs.first.note, contains('提醒重排'));

    debugPrint('E2E_REMINDER_STATE=${after.state}');
    debugPrint('E2E_REMINDER_TRIGGER=${after.triggerUtcMillis}');
    debugPrint('E2E_SYNC_NOTE=${runs.first.note}');

    await store.close();
  });
}

/// Pumps the application until [predicate] holds or the budget runs out.
Future<bool> _waitFor(
  WidgetTester tester,
  Future<bool> Function() predicate,
) async {
  for (var attempt = 0; attempt < 60; attempt++) {
    await tester.pump(const Duration(milliseconds: 250));
    if (await predicate()) return true;
  }
  return false;
}

/// A repository that returns one season until it is switched to the next one.
class _SwitchableRepository extends RaceRepository {
  _SwitchableRepository(this.base, this.moved);

  final SeasonData base;
  final SeasonData moved;

  bool movedMode = false;

  @override
  Future<SeasonData> fetchCurrentSeason() async => movedMode ? moved : base;
}

SeasonData _season({
  required DateTime qualifyingStart,
}) {
  final qualifying = qualifyingStart;
  final dateText =
      '${qualifying.year.toString().padLeft(4, '0')}-'
      '${qualifying.month.toString().padLeft(2, '0')}-'
      '${qualifying.day.toString().padLeft(2, '0')}';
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
        start: qualifying.add(const Duration(hours: 3)),
        hasExplicitTime: true,
        dateText: dateText,
        tzName: 'Australia/Melbourne',
        status: RaceStatus.upcoming,
        sessions: [
          RaceSession(
            sessionKey: 'FirstPractice',
            name: '第一次练习',
            start: qualifying.subtract(const Duration(days: 2)),
            hasExplicitTime: true,
            dateText: dateText,
            tzName: 'Australia/Melbourne',
          ),
          RaceSession(
            sessionKey: 'Qualifying',
            name: '排位赛',
            start: qualifying,
            hasExplicitTime: true,
            dateText: dateText,
            tzName: 'Australia/Melbourne',
          ),
          RaceSession(
            sessionKey: 'Race',
            name: '正赛',
            start: qualifying.add(const Duration(hours: 3)),
            hasExplicitTime: true,
            dateText: dateText,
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