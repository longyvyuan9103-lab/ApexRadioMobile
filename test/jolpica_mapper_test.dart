import 'package:apex_radio/data/jolpica/jolpica_mapper.dart';
import 'package:apex_radio/data/race_repository.dart';
import 'package:apex_radio/domain/race.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Jolpica 响应映射为独立 Domain，并计算下一站和积分榜', () {
    final result = JolpicaMapper.fromResponses(
      racesResponse: _racesResponse,
      standingsResponse: _standingsResponse,
      referenceTime: DateTime.utc(2026, 12, 2),
      fetchedAt: DateTime.utc(2026, 12, 2, 12),
    );

    expect(result.season, '2026');
    expect(result.races, hasLength(2));
    expect(result.races.first.status, RaceStatus.completed);
    expect(result.nextRace?.round, 23);
    expect(result.nextRace?.name, 'Abu Dhabi Grand Prix');
    // Times are kept as UTC instants so calendar and reminder code never
    // depends on the device time zone.
    expect(result.nextRace?.start, DateTime.utc(2026, 12, 6, 13));
    expect(result.nextRace?.utcStartMillis, DateTime.utc(2026, 12, 6, 13).millisecondsSinceEpoch);
    expect(result.nextRace?.season, '2026');
    expect(result.nextRace?.sessions.map((item) => item.name), contains('排位赛'));
    expect(
      result.nextRace?.sessions.map((item) => item.sessionKey),
      contains('Qualifying'),
    );
    expect(
      result.nextRace?.sessions
          .firstWhere((item) => item.sessionKey == 'Qualifying')
          .utcStartMillis,
      isNotNull,
    );
    expect(result.standings, hasLength(1));
    expect(result.standings.single.displayName, 'M. Verstappen');
    expect(result.standings.single.pointsLabel, '316');
  });

  test('没有积分榜时保留赛程并返回空列表', () {
    final response = <String, dynamic>{
      'MRData': <String, dynamic>{
        'StandingsTable': <String, dynamic>{'StandingsLists': <dynamic>[]},
      },
    };
    final result = JolpicaMapper.fromResponses(
      racesResponse: _racesResponse,
      standingsResponse: response,
      referenceTime: DateTime.utc(2026, 12, 2),
    );

    expect(result.races, hasLength(2));
    expect(result.standings, isEmpty);
  });

  test('缺少必要字段时抛出明确的数据异常', () {
    expect(
      () => JolpicaMapper.fromResponses(
        racesResponse: const <String, dynamic>{},
        standingsResponse: _standingsResponse,
      ),
      throwsA(isA<RaceDataException>()),
    );
  });
}

const _racesResponse = <String, dynamic>{
  'MRData': <String, dynamic>{
    'RaceTable': <String, dynamic>{
      'season': '2026',
      'Races': <dynamic>[
        <String, dynamic>{
          'round': '1',
          'raceName': 'Australian Grand Prix',
          'Circuit': <String, dynamic>{
            'circuitName': 'Albert Park Grand Prix Circuit',
            'Location': <String, dynamic>{
              'locality': 'Melbourne',
              'country': 'Australia',
            },
          },
          'date': '2026-03-08',
          'time': '04:00:00Z',
          'FirstPractice': <String, dynamic>{
            'date': '2026-03-06',
            'time': '01:30:00Z',
          },
        },
        <String, dynamic>{
          'round': '23',
          'raceName': 'Abu Dhabi Grand Prix',
          'Circuit': <String, dynamic>{
            'circuitName': 'Yas Marina Circuit',
            'Location': <String, dynamic>{
              'locality': 'Abu Dhabi',
              'country': 'UAE',
            },
          },
          'date': '2026-12-06',
          'time': '13:00:00Z',
          'Qualifying': <String, dynamic>{
            'date': '2026-12-05',
            'time': '14:00:00Z',
          },
        },
      ],
    },
  },
};

const _standingsResponse = <String, dynamic>{
  'MRData': <String, dynamic>{
    'StandingsTable': <String, dynamic>{
      'StandingsLists': <dynamic>[
        <String, dynamic>{
          'DriverStandings': <dynamic>[
            <String, dynamic>{
              'position': '1',
              'points': '316',
              'Driver': <String, dynamic>{
                'givenName': 'Max',
                'familyName': 'Verstappen',
                'code': 'VER',
              },
              'Constructors': <dynamic>[
                <String, dynamic>{'name': 'Red Bull Racing'},
              ],
            },
          ],
        },
      ],
    },
  },
};
