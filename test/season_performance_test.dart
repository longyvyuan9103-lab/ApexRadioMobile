import 'package:apex_radio/data/jolpica/jolpica_season_performance_repository.dart';
import 'package:apex_radio/data/season_performance_repository.dart';
import 'package:apex_radio/domain/season_performance.dart';
import 'package:apex_radio/widgets/season_performance_section.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('赛季表现按真实正赛结果累计出赛、完赛、退赛和领奖台', () {
    final data = JolpicaSeasonPerformanceRepository.fromResponse(_response);

    expect(data.season, '2026');
    final antonelli = data.drivers.singleWhere(
      (entry) => entry.id == 'antonelli',
    );
    expect(antonelli.starts, 2);
    expect(antonelli.finishes, 1);
    expect(antonelli.dnfs, 1);
    expect(antonelli.podiums, 1);
    expect(antonelli.points, 25);
    final mercedes = data.teams.single;
    expect(mercedes.starts, 2);
    expect(mercedes.finishes, 1);
    expect(mercedes.dnfs, 1);
  });

  testWidgets('窄屏赛季表现表通过横向滑动避免溢出', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: SeasonPerformanceSection(
              tab: 0,
              repository: _FakeRepository(),
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byKey(const Key('load-season-performance')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('season-performance-scroll')), findsOneWidget);
    expect(find.text('Andrea Kimi Antonelli\n安德烈亚·基米·安东内利'), findsOneWidget);
    expect(find.text('出赛'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

class _FakeRepository implements SeasonPerformanceRepository {
  @override
  Future<SeasonPerformance> fetchCurrentPerformance() async =>
      JolpicaSeasonPerformanceRepository.fromResponse(_response);

  @override
  void dispose() {}
}

const _response = <String, dynamic>{
  'MRData': {
    'RaceTable': {
      'season': '2026',
      'Races': [
        {
          'Results': [
            {
              'position': '1',
              'points': '25',
              'status': 'Finished',
              'Driver': {
                'driverId': 'antonelli',
                'givenName': 'Andrea Kimi',
                'familyName': 'Antonelli',
              },
              'Constructor': {'constructorId': 'mercedes', 'name': 'Mercedes'},
            },
          ],
        },
        {
          'Results': [
            {
              'position': '20',
              'points': '0',
              'status': 'Retired',
              'Driver': {
                'driverId': 'antonelli',
                'givenName': 'Andrea Kimi',
                'familyName': 'Antonelli',
              },
              'Constructor': {'constructorId': 'mercedes', 'name': 'Mercedes'},
            },
          ],
        },
      ],
    },
  },
};
