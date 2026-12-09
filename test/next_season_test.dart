import 'dart:convert';

import 'package:apex_radio/data/circuit_catalog.dart';
import 'package:apex_radio/data/circuit_coordinates.dart';
import 'package:apex_radio/data/circuit_images.dart';
import 'package:apex_radio/data/circuit_records.dart';
import 'package:apex_radio/data/f1official/official_circuit_map.dart';
import 'package:apex_radio/data/news_controller.dart';
import 'package:apex_radio/data/news_localization_controller.dart';
import 'package:apex_radio/data/race_header_images.dart';
import 'package:apex_radio/data/race_result_repository.dart';
import 'package:apex_radio/data/schedule_controller.dart';
import 'package:apex_radio/domain/race.dart';
import 'package:apex_radio/domain/session_result.dart';
import 'package:apex_radio/pages/home_page.dart';
import 'package:apex_radio/pages/race_detail_page.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_services.dart';

/// The season of 2027 is known to the official site only, so every race of
/// it comes from a source that names the circuit by the path of its page.
/// These tests keep that path and the circuit of the app apart, because a
/// wrong circuit id shows the outline of the wrong track and leaves the
/// detail page without its numbers.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final now = DateTime.utc(2026, 12, 8, 12);

  /// The race paths the official calendar of the season of 2027 uses.
  const slugs = <String>[
    'bahrain',
    'saudi-arabia',
    'australia',
    'japan',
    'china',
    'miami',
    'canada',
    'monaco',
    'portugal',
    'great-britain',
    'austria',
    'belgium',
    'hungary',
    'italy',
    'spain',
    'azerbaijan',
    'turkey',
    'singapore',
    'united-states',
    'mexico',
    'brazil',
    'las-vegas',
    'qatar',
    'united-arab-emirates',
  ];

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

  /// The opener of the season of 2027, as the official site describes it.
  Race openerRace() {
    final coordinates = circuitCoordinatesFor('bahrain')!;
    return Race(
      round: 1,
      season: '2027',
      name: 'Bahrain Grand Prix',
      circuit: 'Bahrain',
      circuitId: 'bahrain',
      location: 'Sakhir',
      country: 'Bahrain',
      latitude: coordinates.latitude,
      longitude: coordinates.longitude,
      start: DateTime.utc(2027, 3, 14, 15),
      hasExplicitTime: true,
      status: RaceStatus.upcoming,
      weekendText: '12 - 14 Mar',
      sessions: [
        RaceSession(
          sessionKey: 'Race',
          name: '正赛',
          start: DateTime.utc(2027, 3, 14, 15),
          hasExplicitTime: true,
        ),
      ],
    );
  }

  Future<ScheduleController> finishedController() async {
    final controller = ScheduleController(
      FakeRaceRepository(
        season: SeasonData(
          season: '2026',
          races: [finishedRace()],
          standings: const [],
          fetchedAt: now,
        ),
      ),
      multiSource: FakeScheduleSource(seasons: {2027: [openerRace()]}),
      now: () => now,
    );
    await controller.load();
    return controller;
  }

  test('2027 赛季的每一站都有赛道轮廓、官方参数、背景图、最快圈与经纬度', () async {
    expect(slugs, hasLength(24));
    for (final slug in slugs) {
      final circuitId = officialCircuitId(slug);
      expect(circuitId, isNotEmpty, reason: slug);

      final facts = circuitFactsFor(circuitId, season: '2027');
      expect(facts, isNotNull, reason: slug);
      expect(facts!.lengthKm, greaterThan(0), reason: slug);
      expect(facts.officialUrl, contains('/racing/2027/'), reason: slug);
      expect(facts.lapsLabel, isNotEmpty, reason: slug);
      expect(facts.raceDistanceLabel, isNotEmpty, reason: slug);

      final outline = jsonDecode(
        await rootBundle.loadString(facts.outlineAsset),
      ) as Map<String, dynamic>;
      expect(outline['features'], isNotEmpty, reason: slug);

      expect(
        raceHeaderImage(circuitId),
        startsWith('https://media.formula1.com/'),
        reason: slug,
      );
      expect(
        officialDetailedCircuitImage(circuitId, season: '2027'),
        startsWith('https://media.formula1.com/'),
        reason: slug,
      );
      expect(circuitRaceLapRecord(circuitId), isNotNull, reason: slug);
      expect(circuitCoordinatesFor(circuitId), isNotNull, reason: slug);
    }
  });

  test('赛道位置与官方页一一对应，三套新赛道落在自己的 id 上', () {
    expect(officialCircuitId('saudi-arabia'), 'jeddah');
    expect(officialCircuitId('portugal'), 'portimao');
    expect(officialCircuitId('turkey'), 'istanbul');
    expect(circuitFactsFor('jeddah')!.lengthKm, 6.175);
    expect(circuitFactsFor('portimao')!.lengthKm, 4.653);
    expect(circuitFactsFor('istanbul')!.lengthKm, 5.338);
  });

  testWidgets('赛季结束后首页展示下一站倒计时卡片', (tester) async {
    final controller = await finishedController();
    expect(controller.showsNextSeason, isTrue);

    final newsController = NewsController(FakeNewsRepository());
    await newsController.load();
    final localization = NewsLocalizationController(
      newsController,
      translator: FakeNewsTranslator(),
    );

    await tester.pumpWidget(
      MaterialApp(
        home: HomePage(
          controller: controller,
          newsController: newsController,
          localizationController: localization,
          resultRepository: _NoResultRepository(),
          onOpenSchedule: () {},
        ),
      ),
    );
    await tester.pump();

    expect(find.byKey(const Key('race-countdown')), findsOneWidget);
    expect(find.text('距 巴林大奖赛 还有'), findsOneWidget);
    final days = tester.widget<Text>(
      find.byKey(const Key('race-countdown-days')),
    );
    expect(days.data, matches(RegExp(r'^[0-9]{2}$')));
    expect(days.data, isNot('00'));
    expect(find.byKey(const Key('featured-race-photo')), findsOneWidget);
  });

  testWidgets('2027 赛季的比赛详情展示官方参数、最快圈与经纬度', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: RaceDetailPage(race: openerRace())),
    );
    await tester.pump();

    expect(find.text('5.412 km'), findsOneWidget);
    expect(find.text('57 圈'), findsOneWidget);
    expect(find.text('308.238 km'), findsOneWidget);
    expect(find.byKey(const Key('circuit-race-lap-record')), findsOneWidget);
    expect(find.text('Pedro de la Rosa · 1:31.447 · 2005 年'), findsOneWidget);
    expect(find.text('26.03250°, 50.51060°'), findsOneWidget);
    expect(
      find.byKey(const Key('circuit-laps-distance-source')),
      findsOneWidget,
    );
    expect(
      find.textContaining('圈数与正赛距离取自 2025 赛季官方页公布值'),
      findsOneWidget,
    );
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
