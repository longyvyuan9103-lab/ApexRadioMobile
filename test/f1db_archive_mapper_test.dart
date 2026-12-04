import 'package:apex_radio/data/f1db/f1db_archive_mapper.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('赛季映射保留冠军与比赛数', () {
    final season = F1dbArchiveMapper.season({
      'year': 2024,
      'race_count': 24,
      'driver_champion': 'Max Emilian Verstappen',
      'driver_points': 437,
      'constructor_champion': 'McLaren Racing',
      'constructor_points': 666,
    });

    expect(season.year, 2024);
    expect(season.raceCount, 24);
    expect(season.driverChampion?.name, 'Max Emilian Verstappen');
    expect(season.driverChampion?.pointsLabel, '437');
    expect(season.constructorChampion?.name, 'McLaren Racing');
  });

  test('早期赛季没有车队冠军时保持未知', () {
    final season = F1dbArchiveMapper.season({
      'year': 1950,
      'race_count': 7,
      'driver_champion': 'Nino Farina',
      'driver_points': 30,
      'constructor_champion': null,
      'constructor_points': null,
    });

    expect(season.constructorChampion, isNull);
  });

  test('分站映射保留官方里程而不重新计算', () {
    final race = F1dbArchiveMapper.race({
      'id': 1124,
      'year': 2024,
      'round': 24,
      'date': '2024-12-08',
      'grand_prix': 'Abu Dhabi Grand Prix',
      'official_name': 'Formula 1 Etihad Airways Abu Dhabi Grand Prix 2024',
      'circuit': 'Yas Marina Circuit',
      'course_length': 5.281,
      'laps': 58,
      'distance': 306.183,
    });

    expect(race.distanceKm, 306.183);
    expect(race.courseLengthKm * race.laps, isNot(race.distanceKm));
    expect(race.toRace().sessions.single.name, '正赛');
  });

  test('正赛映射保留绝对时间差距和可空成绩字段', () {
    final entry = F1dbArchiveMapper.raceResult({
      'position_number': 2,
      'position_text': '2',
      'driver_number': '55',
      'driver_id': 'carlos-sainz',
      'constructor_id': 'ferrari',
      'full_name': 'Carlos Sainz',
      'abbreviation': 'SAI',
      'constructor': 'Scuderia Ferrari',
      'race_laps': 58,
      'race_time': '1:26:39.123',
      'race_time_millis': 5199123,
      'race_gap': '+5.832',
      'race_reason_retired': null,
      'race_points': 18,
      'race_grid_position_number': 3,
      'fastest_lap_lap': 44,
      'fastest_lap_time': '1:27.890',
    });

    expect(entry.totalTimeMillis, 5199123);
    expect(entry.gapToLeaderLabel, '+5.832');
    expect(entry.fastestLapLabel, '1:27.890');
    expect(entry.fastestLapNumber, 44);
    expect(entry.status, 'Finished');
  });

  test('退赛原因不被伪造成完赛时间', () {
    final entry = F1dbArchiveMapper.raceResult({
      'position_number': null,
      'position_text': 'NC',
      'driver_number': '7',
      'full_name': 'Test Driver',
      'abbreviation': 'TST',
      'constructor': 'Test Team',
      'race_time': null,
      'race_time_millis': null,
      'race_reason_retired': 'Collision',
    });

    expect(entry.position, 0);
    expect(entry.positionLabel, 'NC');
    expect(entry.totalTimeMillis, isNull);
    expect(entry.totalTimeLabel, 'Collision');
    expect(entry.status, 'Collision');
  });
}
