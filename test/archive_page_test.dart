import 'package:apex_radio/data/f1db/f1db_archive_repository.dart';
import 'package:apex_radio/data/f1db/f1db_download_repository.dart';
import 'package:apex_radio/domain/archive.dart';
import 'package:apex_radio/domain/session_result.dart';
import 'package:apex_radio/pages/archive_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeArchiveRepository implements ArchiveRepository {
  _FakeArchiveRepository({this.seasonsResult, this.racesResult, this.error});

  final List<ArchiveSeason>? seasonsResult;
  final List<ArchiveRace>? racesResult;
  Object? error;
  int prepareCalls = 0;
  int closeCalls = 0;
  final List<int> raceQueries = [];
  final List<SessionResultType> resultTypes = [];

  @override
  Future<F1dbDownloadResult> prepare({bool forceDownload = false}) async {
    prepareCalls++;
    final failure = error;
    if (failure != null) throw failure;
    return const F1dbDownloadResult(
      path: 'fixture',
      updated: false,
      downloadMs: 0,
      extractMs: 0,
      totalMs: 1,
      availableBytes: 1,
      backupCreated: false,
      pssSamplesKb: {},
    );
  }

  @override
  Future<List<ArchiveSeason>> seasons() async => seasonsResult ?? [_season2024];

  @override
  Future<List<ArchiveRace>> races(int year) async {
    raceQueries.add(year);
    return racesResult ?? _races2024;
  }

  @override
  Future<SessionResult> fetchResult({
    required String season,
    required int round,
    required SessionResultType type,
    DateTime? sessionStart,
    bool force = false,
  }) async {
    resultTypes.add(type);
    if (type == SessionResultType.qualifying) {
      return SessionResult(
        season: season,
        round: round,
        raceName: 'Abu Dhabi Grand Prix',
        type: type,
        sourceName: F1dbArchiveRepository.sourceName,
        entries: const [
          SessionResultEntry(
            position: 1,
            positionLabel: '1',
            driverName: 'Lando Norris',
            driverId: 'lando-norris',
            driverCode: 'NOR',
            teamName: 'McLaren Racing',
            constructorId: 'mclaren',
            number: '4',
            laps: 16,
            q1: '1:23.682',
            q2: '1:23.098',
            q3: '1:22.595',
          ),
          SessionResultEntry(
            position: 2,
            positionLabel: '2',
            driverName: 'Oscar Piastri',
            driverId: 'oscar-piastri',
            driverCode: 'PIA',
            teamName: 'McLaren Racing',
            constructorId: 'mclaren',
            number: '81',
            laps: 16,
            q1: '1:23.640',
            q2: '1:23.199',
            q3: '1:22.804',
          ),
        ],
      );
    }
    return SessionResult(
      season: season,
      round: round,
      raceName: 'Abu Dhabi Grand Prix',
      type: type,
      sourceName: F1dbArchiveRepository.sourceName,
      entries: const [
        SessionResultEntry(
          position: 1,
          positionLabel: '1',
          driverName: 'Lando Norris',
          driverId: 'lando_norris',
          driverCode: 'NOR',
          teamName: 'McLaren Racing',
          constructorId: 'mclaren',
          number: '4',
          laps: 58,
          status: 'Finished',
          totalTimeMillis: 5193291,
          totalTimeLabel: '1:26:33.291',
          points: 25,
        ),
        SessionResultEntry(
          position: 2,
          positionLabel: '2',
          driverName: 'Carlos Sainz',
          driverId: 'carlos_sainz',
          driverCode: 'SAI',
          teamName: 'Scuderia Ferrari',
          constructorId: 'ferrari',
          number: '55',
          laps: 58,
          status: 'Finished',
          totalTimeMillis: 5199123,
          totalTimeLabel: '1:26:39.123',
          gapToLeaderLabel: '+5.832',
          points: 18,
        ),
        SessionResultEntry(
          position: 3,
          positionLabel: '3',
          driverName: 'Charles Leclerc',
          driverId: 'charles_leclerc',
          driverCode: 'LEC',
          teamName: 'Scuderia Ferrari',
          constructorId: 'ferrari',
          number: '16',
          laps: 58,
          status: 'Finished',
          totalTimeMillis: 5225219,
          totalTimeLabel: '1:27:05.219',
          gapToLeaderLabel: '+31.928',
          points: 15,
        ),
      ],
    );
  }

  @override
  Future<void> close() async {
    closeCalls++;
  }

  @override
  void dispose() {
    closeCalls++;
  }
}

const _season2024 = ArchiveSeason(
  year: 2024,
  raceCount: 24,
  driverChampion: ArchiveChampion(
    id: 'max-verstappen',
    name: 'Max Emilian Verstappen',
    points: 437,
  ),
  constructorChampion: ArchiveChampion(
    id: 'mclaren',
    name: 'McLaren Racing',
    points: 666,
  ),
);

final _races2024 = List<ArchiveRace>.generate(24, (index) {
  final round = index + 1;
  return ArchiveRace(
    id: 1101 + index,
    year: 2024,
    round: round,
    date: round == 24
        ? '2024-12-08'
        : '2024-01-${round.toString().padLeft(2, '0')}',
    time: round == 24 ? '13:00' : '',
    qualifyingDate: round == 24 ? '2024-12-07' : '',
    qualifyingTime: round == 24 ? '14:00' : '',
    circuitId: round == 24 ? 'yas-marina' : '',
    circuitLayoutId: round == 24 ? 'yas-marina-2' : '',
    placeName: round == 24 ? 'Abu Dhabi' : '',
    countryName: round == 24 ? 'United Arab Emirates' : '',
    latitude: round == 24 ? 24.467222 : null,
    longitude: round == 24 ? 54.603056 : null,
    turns: round == 24 ? 16 : null,
    grandPrixName: round == 24 ? 'Abu Dhabi Grand Prix' : 'Grand Prix $round',
    officialName: round == 24
        ? 'Formula 1 Etihad Airways Abu Dhabi Grand Prix 2024'
        : 'Official Grand Prix $round',
    circuitName: round == 24 ? 'Yas Marina Circuit' : 'Circuit $round',
    courseLengthKm: round == 24 ? 5.281 : 5,
    laps: round == 24 ? 58 : 50,
    distanceKm: round == 24 ? 306.183 : 250,
  );
});

Widget _app(ArchiveRepository repository) =>
    MaterialApp(home: ArchivePage(repository: repository));

Future<void> _prepare(WidgetTester tester) async {
  await tester.tap(find.byKey(const Key('archive-prepare')));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('初始页面不自动准备数据库', (tester) async {
    final repository = _FakeArchiveRepository();
    await tester.pumpWidget(_app(repository));
    await tester.pump();

    expect(repository.prepareCalls, 0);
    expect(find.byKey(const Key('archive-prepare')), findsOneWidget);
    expect(find.text('赛季冠军'), findsNothing);
  });

  testWidgets('窄屏准备后显示 2024 冠军与二十四场分站', (tester) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final repository = _FakeArchiveRepository();
    await tester.pumpWidget(_app(repository));
    await _prepare(tester);

    expect(repository.prepareCalls, 1);
    expect(repository.raceQueries, [2024]);
    expect(find.text('Max Emilian Verstappen'), findsOneWidget);
    expect(find.text('马克斯·维斯塔潘'), findsOneWidget);
    expect(find.text('437 分'), findsOneWidget);
    expect(find.text('McLaren Racing'), findsOneWidget);
    expect(find.text('迈凯伦'), findsOneWidget);
    expect(find.text('666 分'), findsOneWidget);
    expect(find.text('阿布扎比大奖赛'), findsOneWidget);
    expect(find.text('亚斯码头赛道'), findsOneWidget);
    expect(find.text('2024 年分站 · 24 场'), findsOneWidget);
    expect(find.text('已复用本地数据库并通过完整性检查'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('分站摘要进入正赛成绩并显示 F1DB 来源', (tester) async {
    final repository = _FakeArchiveRepository();
    await tester.pumpWidget(_app(repository));
    await _prepare(tester);

    final race = find.byKey(const Key('archive-race-2024-24'));
    await tester.ensureVisible(race);
    await tester.tap(race);
    await tester.pumpAndSettle();

    expect(find.text('Yas Marina Circuit'), findsOneWidget);
    expect(find.text('亚斯码头赛道'), findsOneWidget);
    expect(find.text('5.281 km'), findsOneWidget);
    expect(find.text('58 圈'), findsOneWidget);
    expect(find.text('306.183 km'), findsOneWidget);
    expect(find.textContaining('2024-12-08 13:00 UTC'), findsWidgets);
    expect(find.textContaining('2024-12-07 14:00 UTC'), findsWidgets);
    expect(find.textContaining('赛道当地：12月8日 17:00'), findsWidgets);
    expect(find.text('Abu Dhabi · United Arab Emirates'), findsOneWidget);
    expect(find.text('16 个'), findsOneWidget);
    expect(find.text('Formula 1 官方彩色赛道图 · 历史布局以 F1DB 布局编号为准'), findsOneWidget);

    await tester.ensureVisible(
      find.byKey(const Key('archive-open-race-result')),
    );
    await tester.tap(find.byKey(const Key('archive-open-race-result')));
    await tester.pumpAndSettle();

    expect(find.text(F1dbArchiveRepository.sourceName), findsOneWidget);
    expect(find.text('阿布扎比大奖赛'), findsOneWidget);
    expect(find.text('NOR'), findsWidgets);
    expect(find.text('诺里斯'), findsOneWidget);
    expect(find.text('迈凯伦'), findsOneWidget);
    expect(find.text('1:26:33.291'), findsOneWidget);
    expect(find.text('+5.832'), findsOneWidget);
    expect(find.text('+31.928'), findsOneWidget);
    expect(find.textContaining('成绩来源：F1DB v2026.22.0'), findsOneWidget);
    expect(find.text('Jolpica 数据'), findsNothing);
    expect(repository.resultTypes, [SessionResultType.race]);
  });

  testWidgets('分站摘要可进入真实 F1DB 排位赛 Q1、Q2、Q3', (tester) async {
    final repository = _FakeArchiveRepository();
    await tester.pumpWidget(_app(repository));
    await _prepare(tester);

    final race = find.byKey(const Key('archive-race-2024-24'));
    await tester.ensureVisible(race);
    await tester.tap(race);
    await tester.pumpAndSettle();

    await tester.ensureVisible(
      find.byKey(const Key('archive-open-qualifying-result')),
    );
    await tester.tap(find.byKey(const Key('archive-open-qualifying-result')));
    await tester.pumpAndSettle();

    expect(repository.resultTypes, [SessionResultType.qualifying]);
    expect(find.text(F1dbArchiveRepository.sourceName), findsOneWidget);
    expect(find.byKey(const Key('qualifying-table-q1')), findsOneWidget);
    expect(find.text('1:23.682'), findsOneWidget);
    expect(find.text('NOR'), findsWidgets);
    expect(find.textContaining('排位赛来源：F1DB v2026.22.0'), findsOneWidget);

    await tester.tap(find.text('Q3'));
    await tester.pumpAndSettle();

    expect(find.text('1:22.595'), findsOneWidget);
  });

  testWidgets('准备失败保留真实错误并允许重试', (tester) async {
    final repository = _FakeArchiveRepository(
      error: StateError('official download unavailable'),
    );
    await tester.pumpWidget(_app(repository));
    await _prepare(tester);

    expect(find.byKey(const Key('archive-error')), findsOneWidget);
    expect(
      find.textContaining('official download unavailable'),
      findsOneWidget,
    );
    expect(repository.prepareCalls, 1);

    repository.error = null;
    await tester.tap(find.byKey(const Key('archive-retry')));
    await tester.pumpAndSettle();

    expect(repository.prepareCalls, 2);
    expect(find.byKey(const Key('archive-error')), findsNothing);
    expect(find.text('Max Emilian Verstappen'), findsOneWidget);
  });

  testWidgets('页面销毁会关闭 Repository', (tester) async {
    final repository = _FakeArchiveRepository();
    await tester.pumpWidget(_app(repository));

    await tester.pumpWidget(const SizedBox.shrink());

    expect(repository.closeCalls, 1);
  });

  testWidgets('早期赛季无车队冠军时显示明确解释', (tester) async {
    final repository = _FakeArchiveRepository(
      seasonsResult: const [
        ArchiveSeason(
          year: 1950,
          raceCount: 7,
          driverChampion: ArchiveChampion(name: 'Nino Farina', points: 30),
        ),
      ],
      racesResult: const [],
    );
    await tester.pumpWidget(_app(repository));
    await _prepare(tester);

    expect(find.text('该赛季无车队冠军记录'), findsOneWidget);
    expect(find.text('早期赛季可能尚未设立车队锦标赛'), findsOneWidget);
    expect(find.text('暂无分站记录'), findsOneWidget);
  });

  testWidgets('历年比赛时间缺失时明确显示未查询到', (tester) async {
    final repository = _FakeArchiveRepository(
      racesResult: const [
        ArchiveRace(
          id: 1,
          year: 1950,
          round: 1,
          date: '1950-05-13',
          grandPrixName: 'British Grand Prix',
          officialName: 'British Grand Prix 1950',
          circuitName: 'Silverstone Circuit',
          courseLengthKm: 4.649,
          laps: 70,
          distanceKm: 325.43,
          circuitId: 'silverstone',
        ),
      ],
    );
    await tester.pumpWidget(_app(repository));
    await _prepare(tester);

    final race = find.byKey(const Key('archive-race-1950-1'));
    await tester.ensureVisible(race);
    await tester.tap(race);
    await tester.pumpAndSettle();

    expect(find.textContaining('未查询到具体时刻'), findsWidgets);
    expect(find.textContaining('排位赛时间：未查询到'), findsWidgets);
  });
}
