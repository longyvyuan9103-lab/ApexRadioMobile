import 'package:apex_radio/data/calendar_gateway.dart';
import 'package:apex_radio/data/calendar_service.dart';
import 'package:apex_radio/data/race_result_repository.dart';
import 'package:apex_radio/data/schedule_controller.dart';
import 'package:apex_radio/data/schedule_source.dart';
import 'package:apex_radio/domain/race.dart';
import 'package:apex_radio/domain/schedule_verification.dart';
import 'package:apex_radio/domain/session_result.dart';
import 'package:apex_radio/domain/source_agreement.dart';
import 'package:apex_radio/pages/schedule_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_services.dart';
import 'support/memory_app_store.dart';

/// The state of the cross-check is a small tag on the page.
///
/// The page used to open a dialog the first time and to keep a banner
/// afterwards. Both are gone: the tag says the same thing in a few
/// characters and the header of the page keeps its room for the races.
void main() {
  final now = DateTime.utc(2026, 12, 8, 12);

  Race finishedRace() => Race(
    round: 23,
    season: '2026',
    name: 'Abu Dhabi Grand Prix',
    circuit: 'Yas Marina Circuit',
    circuitId: 'yas_marina',
    location: 'Abu Dhabi',
    country: 'United Arab Emirates',
    start: DateTime.utc(2026, 12, 6, 5),
    hasExplicitTime: true,
    status: RaceStatus.completed,
    sessions: [
      RaceSession(
        sessionKey: 'Race',
        name: '正赛',
        start: DateTime.utc(2026, 12, 6, 5),
        hasExplicitTime: true,
      ),
    ],
  );

  Race openerRace() => Race(
    round: 1,
    season: '2027',
    name: 'Bahrain Grand Prix',
    circuit: 'Bahrain',
    circuitId: 'bahrain',
    location: 'Sakhir',
    country: 'Bahrain',
    start: DateTime.utc(2027, 3, 14, 15),
    hasExplicitTime: true,
    status: RaceStatus.upcoming,
    sessions: [
      RaceSession(
        sessionKey: 'Race',
        name: '正赛',
        start: DateTime.utc(2027, 3, 14, 15),
        hasExplicitTime: true,
      ),
    ],
  );

  Future<ScheduleController> buildController() async {
    final controller = ScheduleController(
      FakeRaceRepository(
        season: SeasonData(
          season: '2026',
          races: [finishedRace()],
          standings: const [],
          fetchedAt: now,
        ),
      ),
      multiSource: _SoleSourceScheduleSource([openerRace()]),
      now: () => now,
    );
    await controller.load();
    return controller;
  }

  Future<void> pumpSchedule(
    WidgetTester tester,
    ScheduleController controller, {
    bool isActive = true,
  }) async {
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
          isActive: isActive,
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('赛程页不再弹窗，交叉验证状态改成一个小标签', (tester) async {
    final controller = await buildController();
    expect(controller.showsNextSeason, isTrue);
    expect(controller.nextSeasonStatus, NextSeasonStatus.published);
    expect(controller.nextSeason?.soleSource, 'F1 官方');
    await pumpSchedule(tester, controller);

    expect(find.text('赛程交叉验证说明'), findsNothing);
    expect(find.byKey(const Key('cross-check-notice-confirm')), findsNothing);
    expect(find.byKey(const Key('schedule-crosscheck-sole')), findsOneWidget);
    expect(find.text('未交叉验证'), findsOneWidget);
  });

  testWidgets('再次进入赛程页仍然只有标签，没有弹窗', (tester) async {
    final controller = await buildController();
    await pumpSchedule(tester, controller);
    await pumpSchedule(tester, controller);

    expect(find.text('赛程交叉验证说明'), findsNothing);
    expect(find.byKey(const Key('schedule-crosscheck-sole')), findsOneWidget);
  });

  testWidgets('页面不可见时同样只有标签', (tester) async {
    final controller = await buildController();
    await pumpSchedule(tester, controller, isActive: false);

    expect(find.text('赛程交叉验证说明'), findsNothing);
    expect(find.byKey(const Key('schedule-crosscheck-sole')), findsOneWidget);
  });

  testWidgets('赛程小卡片的赛事名称字号不小于标题级别', (tester) async {
    final controller = await buildController();
    await pumpSchedule(tester, controller);

    final name = tester.widget<Text>(
      find.byWidgetPredicate(
        (widget) =>
            widget is Text &&
            widget.textSpan != null &&
            widget.textSpan!.toPlainText().contains('巴林大奖赛'),
      ),
    );
    expect(name.style?.fontSize, greaterThanOrEqualTo(16));
  });
}

/// A source that knows the season of 2027 but is the only one that knows
/// it, which is the state the page has to report.
class _SoleSourceScheduleSource implements ScheduleSource {
  _SoleSourceScheduleSource(this.races);

  final List<Race> races;

  @override
  Future<VerifiedSeason> verifySeason(SeasonData data) async =>
      VerifiedSeason(
        season: data.season,
        races: [
          for (final race in data.races)
            VerifiedRace(
              race: race,
              agreement: SourceAgreement.agreed,
              reportedBy: const ['Jolpica F1', 'F1 官方'],
              disputedBy: const [],
            ),
        ],
        withheldRounds: const [],
        sourceNames: const ['Jolpica F1', 'F1 官方'],
      );

  @override
  Future<VerifiedSeason> fetchSeason(int season) async => VerifiedSeason(
    season: '$season',
    races: [
      for (final race in races)
        VerifiedRace(
          race: race,
          agreement: SourceAgreement.agreed,
          reportedBy: const ['F1 官方'],
          disputedBy: const [],
        ),
    ],
    withheldRounds: const [],
    soleSource: 'F1 官方',
  );

  @override
  Future<List<RaceSession>> fetchSessions(int season, int round) async =>
      const [];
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