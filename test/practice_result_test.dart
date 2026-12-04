import 'package:apex_radio/data/openf1/openf1_practice_repository.dart';
import 'package:apex_radio/domain/session_result.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('OpenF1 练习赛映射最佳单圈、头名差距和圈数', () {
    final result = OpenF1PracticeRepository.fromResponses(
      season: '2026',
      round: 22,
      type: SessionResultType.practice1,
      session: const {'meeting_name': 'Qatar Grand Prix'},
      resultsResponse: const [
        {
          'position': 1,
          'driver_number': 12,
          'duration': 83.217,
          'gap_to_leader': 0,
          'number_of_laps': 31,
        },
        {
          'position': 2,
          'driver_number': 63,
          'duration': 83.724,
          'gap_to_leader': 0.507,
          'number_of_laps': 27,
        },
      ],
      driversResponse: const [
        {
          'driver_number': 12,
          'full_name': 'Andrea Kimi Antonelli',
          'name_acronym': 'ANT',
          'team_name': 'Mercedes',
        },
        {
          'driver_number': 63,
          'full_name': 'George Russell',
          'name_acronym': 'RUS',
          'team_name': 'Mercedes',
        },
      ],
    );

    expect(result.sourceName, 'OpenF1');
    expect(result.entries, hasLength(2));
    expect(result.entries.first.fastestLapLabel, '1:23.217');
    expect(result.entries.first.totalTimeMillis, isNull);
    expect(result.entries.first.laps, 31);
    expect(result.entries.first.driverId, 'antonelli');
    expect(result.entries[1].gapToLeaderLabel, '+0.507s');
    expect(result.entries[1].number, '63');
  });

  test('OpenF1 排位赛映射 Q1、Q2、Q3 和车手身份', () {
    final result = OpenF1PracticeRepository.fromResponses(
      season: '2026',
      round: 23,
      type: SessionResultType.qualifying,
      session: const {'meeting_name': 'Qatar Grand Prix'},
      resultsResponse: const [
        {
          'position': 1,
          'driver_number': 63,
          'duration': [82.557, 82.079, 81.695],
          'gap_to_leader': [0.0, 0.0, 0.0],
          'number_of_laps': 18,
        },
      ],
      driversResponse: const [
        {
          'driver_number': 63,
          'full_name': 'George Russell',
          'name_acronym': 'RUS',
          'team_name': 'Mercedes',
        },
      ],
    );

    expect(result.sourceName, 'OpenF1');
    expect(result.entries, hasLength(1));
    final pole = result.entries.single;
    expect(pole.number, '63');
    expect(pole.driverId, 'russell');
    expect(pole.q1, '1:22.557');
    expect(pole.q2, '1:22.079');
    expect(pole.q3, '1:21.695');
    expect(pole.fastestLapLabel, isEmpty);
    expect(pole.totalTimeMillis, isNull);
  });
}
