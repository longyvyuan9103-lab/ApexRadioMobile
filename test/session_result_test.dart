import 'package:apex_radio/data/jolpica/jolpica_race_result_repository.dart';
import 'package:apex_radio/data/race_result_repository.dart';
import 'package:apex_radio/domain/session_result.dart';
import 'package:apex_radio/pages/race_detail_page.dart';
import 'package:apex_radio/pages/session_result_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_services.dart';

void main() {
  test('正赛映射保留总时间、领先差距、圈数和最快圈', () {
    final result = JolpicaRaceResultRepository.fromResponse(
      _raceResponse,
      SessionResultType.race,
    );

    expect(result.entries, hasLength(3));
    final winner = result.entries[0];
    expect(winner.driverName, 'Andrea Kimi Antonelli');
    expect(winner.totalTimeMillis, 5038209);
    expect(formatRaceDuration(winner.totalTimeMillis!), '1:23:58.209');
    expect(winner.fastestLapLabel, '1:25.407');
    expect(winner.fastestLapNumber, 37);
    expect(result.entries[1].gapToLeaderLabel, '+31.476');
    expect(gapToPrevious(result.entries[1], winner), '+31.476s');
    expect(gapToPrevious(result.entries[2], result.entries[1]), isNull);
    expect(result.entries[2].status, 'Retired');
  });

  test('排位空时间保持为空，由界面显示待发布', () {
    final result = JolpicaRaceResultRepository.fromResponse(
      _qualifyingResponse,
      SessionResultType.qualifying,
    );
    expect(result.entries.single.position, 1);
    expect(result.entries.single.q1, isEmpty);
    expect(result.entries.single.q2, isEmpty);
    expect(result.entries.single.q3, isEmpty);
  });

  test('无成绩响应返回空记录而不是模拟排名', () {
    final result = JolpicaRaceResultRepository.fromResponse(const {
      'MRData': {
        'RaceTable': {'season': '2026', 'round': '23', 'Races': <dynamic>[]},
      },
    }, SessionResultType.race);
    expect(result.entries, isEmpty);
  });

  testWidgets('大奖赛详情可打开正赛成绩并显示可比较差距', (tester) async {
    final race = buildTestSeason().races.first;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: true, brightness: Brightness.dark),
        home: RaceDetailPage(
          race: race,
          season: '2026',
          resultRepository: FakeRaceResultRepository(),
        ),
      ),
    );
    await tester.pump();
    expect(find.byKey(const Key('race-session-shortcuts')), findsOneWidget);
    expect(find.byKey(const Key('race-session-shortcut-排位赛')), findsOneWidget);
    expect(find.byKey(const Key('race-session-shortcut-正赛')), findsOneWidget);
    expect(find.byKey(const Key('race-session-shortcut-第一次练习')), findsNothing);
    await tester.tap(find.byKey(const Key('race-session-shortcut-正赛')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('session-result-published')), findsOneWidget);
    expect(find.byKey(const Key('race-results-table')), findsOneWidget);
    expect(find.text('1:23:58.209'), findsOneWidget);
    expect(find.text('+31.476'), findsOneWidget);
    expect(find.text('+31.476s'), findsOneWidget);
    expect(find.text('1:25.407\nLap 37'), findsOneWidget);
    expect(find.text('退赛'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('排位缺失时间明确显示待发布', (tester) async {
    final race = buildTestSeason().races.first;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: true, brightness: Brightness.dark),
        home: RaceDetailPage(
          race: race,
          season: '2026',
          resultRepository: FakeRaceResultRepository(),
        ),
      ),
    );
    await tester.pump();
    await tester.ensureVisible(find.byKey(const Key('race-session-排位赛')));
    final qualifyingTile = find.byKey(const Key('race-session-排位赛'));
    expect(
      find.descendant(
        of: qualifyingTile,
        matching: find.textContaining('北京时间'),
      ),
      findsOneWidget,
    );
    expect(
      find.descendant(
        of: qualifyingTile,
        matching: find.textContaining('UTC+'),
      ),
      findsNothing,
    );
    await tester.tap(find.byKey(const Key('race-session-排位赛')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('qualifying-table-q1')), findsOneWidget);
    expect(find.text('时间待发布'), findsOneWidget);
    expect(find.text('1:25.400'), findsNothing);
    await tester.tap(find.text('Q2'));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('qualifying-table-q2')), findsOneWidget);
    expect(find.text('这一阶段没有已发布的成绩。'), findsOneWidget);
  });

  testWidgets('Q1 按阶段时间排序并使用阶段名次而不是最终名次', (tester) async {
    final race = buildTestSeason().races.first;
    final session = race.sessions.firstWhere((item) => item.name == '排位赛');
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: true, brightness: Brightness.dark),
        home: SessionResultPage(
          race: race,
          session: session,
          type: SessionResultType.qualifying,
          season: '2026',
          resultRepository: _StageQualifyingRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final table = find.byKey(const Key('qualifying-table-q1'));
    expect(table, findsOneWidget);
    expect(find.text('1:22.000'), findsOneWidget);
    expect(find.text('1:23.000'), findsOneWidget);
    expect(find.text('+1.000s'), findsOneWidget);
    expect(
      tester.getTopLeft(find.byKey(const Key('sticky-driver-0'))).dy,
      lessThan(tester.getTopLeft(find.byKey(const Key('sticky-driver-1'))).dy),
    );
    expect(find.text('FAS'), findsWidgets);
    expect(find.text('SLO'), findsWidgets);
    expect(find.byKey(const Key('team-color-band-0')), findsOneWidget);
    expect(
      tester.getTopLeft(find.text('1')).dy,
      lessThan(tester.getTopLeft(find.text('2')).dy),
    );
  });

  testWidgets('排位记录数随 Q1、Q2、Q3 当前阶段变化', (tester) async {
    final race = buildTestSeason().races.first;
    final session = race.sessions.firstWhere((item) => item.name == '排位赛');
    await tester.pumpWidget(
      MaterialApp(
        home: SessionResultPage(
          race: race,
          session: session,
          type: SessionResultType.qualifying,
          season: '2026',
          resultRepository: _AllStageQualifyingRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Q1 阶段 · 3 条记录 · 整场 3 条'), findsOneWidget);
    await tester.tap(find.text('Q2'));
    await tester.pumpAndSettle();
    expect(find.text('Q2 阶段 · 2 条记录 · 整场 3 条'), findsOneWidget);
    await tester.tap(find.text('Q3'));
    await tester.pumpAndSettle();
    expect(find.text('Q3 阶段 · 1 条记录 · 整场 3 条'), findsOneWidget);
  });

  testWidgets('窄屏横向滑动成绩时固定车手列保持不动', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final race = buildTestSeason().races.first;
    final session = race.sessions.firstWhere((item) => item.name == '排位赛');
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(useMaterial3: true, brightness: Brightness.dark),
        home: SessionResultPage(
          race: race,
          session: session,
          type: SessionResultType.qualifying,
          season: '2026',
          resultRepository: _StageQualifyingRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('session-results-scroll-hint')),
      findsOneWidget,
    );
    final driver = find.byKey(const Key('sticky-driver-0'));
    final team = find.byKey(const Key('session-results-team-0'));
    final driverBefore = tester.getTopLeft(driver).dx;
    final teamBefore = tester.getTopLeft(team).dx;
    await tester.drag(
      find.byKey(const Key('session-results-scroll')),
      const Offset(-120, 0),
    );
    await tester.pumpAndSettle();

    expect(tester.getTopLeft(driver).dx, driverBefore);
    expect(tester.getTopLeft(team).dx, lessThan(teamBefore - 60));
    expect(find.text('FAS'), findsWidgets);
    expect(tester.getSize(find.byKey(const Key('sticky-driver-0'))).width, 152);
    expect(tester.takeException(), isNull);
  });

  testWidgets('成绩表在 320 宽与 1.4 倍字号下保持逐行对齐', (tester) async {
    tester.view.physicalSize = const Size(320, 800);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 1.4;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final race = buildTestSeason().races.first;
    final session = race.sessions.firstWhere((item) => item.name == '排位赛');
    await tester.pumpWidget(
      MaterialApp(
        home: SessionResultPage(
          race: race,
          session: session,
          type: SessionResultType.qualifying,
          season: '2026',
          resultRepository: _StageQualifyingRepository(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final driver = find.byKey(const Key('sticky-driver-0'));
    final team = find.byKey(const Key('session-results-team-0'));
    expect(tester.getSize(driver).height, greaterThan(64));
    expect(tester.getTopLeft(driver).dy, tester.getTopLeft(team).dy);
    expect(tester.takeException(), isNull);
  });
}

class _AllStageQualifyingRepository extends RaceResultRepository {
  @override
  Future<SessionResult> fetchResult({
    required String season,
    required int round,
    required SessionResultType type,
    DateTime? sessionStart,
    bool force = false,
  }) async {
    return const SessionResult(
      season: '2026',
      round: 22,
      raceName: 'Qatar Grand Prix',
      type: SessionResultType.qualifying,
      sourceName: 'OpenF1',
      entries: [
        SessionResultEntry(
          position: 1,
          positionLabel: '1',
          driverName: 'Driver One',
          driverCode: 'ONE',
          teamName: 'Team A',
          constructorId: 'a',
          number: '1',
          q1: '1:22.000',
          q2: '1:21.500',
          q3: '1:21.000',
        ),
        SessionResultEntry(
          position: 2,
          positionLabel: '2',
          driverName: 'Driver Two',
          driverCode: 'TWO',
          teamName: 'Team B',
          constructorId: 'b',
          number: '2',
          q1: '1:22.500',
          q2: '1:21.800',
        ),
        SessionResultEntry(
          position: 3,
          positionLabel: '3',
          driverName: 'Driver Three',
          driverCode: 'THR',
          teamName: 'Team C',
          constructorId: 'c',
          number: '3',
          q1: '1:23.000',
        ),
      ],
    );
  }
}

class _StageQualifyingRepository extends RaceResultRepository {
  @override
  Future<SessionResult> fetchResult({
    required String season,
    required int round,
    required SessionResultType type,
    DateTime? sessionStart,
    bool force = false,
  }) async {
    return const SessionResult(
      season: '2026',
      round: 22,
      raceName: 'Qatar Grand Prix',
      type: SessionResultType.qualifying,
      sourceName: 'OpenF1',
      entries: [
        SessionResultEntry(
          position: 1,
          positionLabel: '1',
          driverName: 'Slower',
          driverCode: 'SLO',
          teamName: 'Team A',
          constructorId: 'a',
          number: '63',
          q1: '1:23.000',
        ),
        SessionResultEntry(
          position: 2,
          positionLabel: '2',
          driverName: 'Faster',
          driverCode: 'FAS',
          teamName: 'Team B',
          constructorId: 'b',
          number: '12',
          q1: '1:22.000',
        ),
      ],
    );
  }
}

class FakeRaceResultRepository extends RaceResultRepository {
  @override
  Future<SessionResult> fetchResult({
    required String season,
    required int round,
    required SessionResultType type,
    DateTime? sessionStart,
    bool force = false,
  }) async {
    final response = type == SessionResultType.qualifying
        ? _qualifyingResponse
        : _raceResponse;
    return JolpicaRaceResultRepository.fromResponse(response, type);
  }
}

const _raceResponse = <String, dynamic>{
  'MRData': <String, dynamic>{
    'RaceTable': <String, dynamic>{
      'season': '2026',
      'round': '22',
      'Races': <dynamic>[
        <String, dynamic>{
          'raceName': 'Abu Dhabi Grand Prix',
          'Results': <dynamic>[
            <String, dynamic>{
              'position': '1',
              'positionText': '1',
              'points': '25',
              'Driver': <String, dynamic>{
                'givenName': 'Andrea Kimi',
                'familyName': 'Antonelli',
                'code': 'ANT',
              },
              'Constructor': <String, dynamic>{
                'constructorId': 'mercedes',
                'name': 'Mercedes',
              },
              'grid': '2',
              'laps': '57',
              'status': 'Finished',
              'Time': <String, dynamic>{
                'millis': '5038209',
                'time': '1:23:58.209',
              },
              'FastestLap': <String, dynamic>{
                'lap': '37',
                'Time': <String, dynamic>{'time': '1:25.407'},
              },
            },
            <String, dynamic>{
              'position': '2',
              'positionText': '2',
              'points': '18',
              'Driver': <String, dynamic>{
                'givenName': 'George',
                'familyName': 'Russell',
                'code': 'RUS',
              },
              'Constructor': <String, dynamic>{
                'constructorId': 'mercedes',
                'name': 'Mercedes',
              },
              'grid': '1',
              'laps': '57',
              'status': 'Finished',
              'Time': <String, dynamic>{'millis': '5069685', 'time': '+31.476'},
            },
            <String, dynamic>{
              'position': '3',
              'positionText': 'R',
              'points': '0',
              'Driver': <String, dynamic>{
                'givenName': 'Arvid',
                'familyName': 'Lindblad',
                'code': 'LIN',
              },
              'Constructor': <String, dynamic>{
                'constructorId': 'rb',
                'name': 'Racing Bulls',
              },
              'grid': '8',
              'laps': '12',
              'status': 'Retired',
            },
          ],
        },
      ],
    },
  },
};

const _qualifyingResponse = <String, dynamic>{
  'MRData': <String, dynamic>{
    'RaceTable': <String, dynamic>{
      'season': '2026',
      'round': '22',
      'Races': <dynamic>[
        <String, dynamic>{
          'raceName': 'Abu Dhabi Grand Prix',
          'QualifyingResults': <dynamic>[
            <String, dynamic>{
              'position': '1',
              'Driver': <String, dynamic>{
                'givenName': 'George',
                'familyName': 'Russell',
                'code': 'RUS',
              },
              'Constructor': <String, dynamic>{
                'constructorId': 'mercedes',
                'name': 'Mercedes',
              },
              'Q1': '',
              'Q2': '',
              'Q3': '',
            },
          ],
        },
      ],
    },
  },
};
