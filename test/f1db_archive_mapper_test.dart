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
      'time': '13:00',
      'qualifying_date': '2024-12-07',
      'qualifying_time': '14:00',
      'circuit_id': 'yas-marina',
      'circuit_layout_id': 'yas-marina-2',
      'grand_prix': 'Abu Dhabi Grand Prix',
      'official_name': 'Formula 1 Etihad Airways Abu Dhabi Grand Prix 2024',
      'circuit': 'Yas Marina Circuit',
      'place_name': 'Abu Dhabi',
      'country': 'United Arab Emirates',
      'latitude': 24.467222,
      'longitude': 54.603056,
      'turns': 16,
      'course_length': 5.281,
      'laps': 58,
      'distance': 306.183,
    });

    expect(race.distanceKm, 306.183);
    expect(race.courseLengthKm * race.laps, isNot(race.distanceKm));
    expect(race.raceStart, DateTime.utc(2024, 12, 8, 13));
    expect(race.qualifyingStart, DateTime.utc(2024, 12, 7, 14));
    expect(race.circuitLayoutId, 'yas-marina-2');
    expect(race.placeName, 'Abu Dhabi');
    expect(race.countryName, 'United Arab Emirates');
    expect(race.turns, 16);
    expect(race.coordinatesLabel, '24.46722°, 54.60306°');
    expect(race.scheduleLabel, contains('2024-12-08 13:00 UTC'));
    expect(race.toRace().sessions, hasLength(2));
    expect(
      race.toRace().sessions.firstWhere((item) => item.name == '正赛').start,
      DateTime.utc(2024, 12, 8, 13),
    );
  });

  test('缺失的比赛时刻明确返回不可用而不推断时间', () {
    final race = F1dbArchiveMapper.race({
      'id': 1,
      'year': 1950,
      'round': 1,
      'date': '1950-05-13',
      'time': null,
      'qualifying_date': null,
      'qualifying_time': null,
      'circuit_id': 'silverstone',
      'circuit_layout_id': 'silverstone-1',
      'grand_prix': 'British Grand Prix',
      'official_name': 'British Grand Prix 1950',
      'circuit': 'Silverstone Circuit',
      'place_name': 'Silverstone',
      'country': 'United Kingdom',
      'latitude': 52.078611,
      'longitude': -1.016944,
      'turns': 18,
      'course_length': 4.649,
      'laps': 70,
      'distance': 325.43,
    });

    expect(race.raceStart, isNull);
    expect(race.qualifyingStart, isNull);
    expect(race.scheduleLabel, contains('未查询到具体时刻'));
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

  test('排位映射保留 Q1、Q2、Q3、圈数与车手身份', () {
    final entry = F1dbArchiveMapper.qualifyingResult({
      'position_number': 1,
      'position_text': '1',
      'driver_number': '4',
      'driver_id': 'lando-norris',
      'constructor_id': 'mclaren',
      'full_name': 'Lando Norris',
      'abbreviation': 'NOR',
      'constructor': 'McLaren Racing',
      'qualifying_laps': 16,
      'qualifying_q1': '1:23.682',
      'qualifying_q2': '1:23.098',
      'qualifying_q3': '1:22.595',
      'qualifying_gap': null,
    });

    expect(entry.driverName, 'Lando Norris');
    expect(entry.driverId, 'lando-norris');
    expect(entry.teamName, 'McLaren Racing');
    expect(entry.laps, 16);
    expect(entry.q1, '1:23.682');
    expect(entry.q2, '1:23.098');
    expect(entry.q3, '1:22.595');
  });

  test('排位被淘汰阶段没有时间时保持为空', () {
    final entry = F1dbArchiveMapper.qualifyingResult({
      'position_number': 16,
      'position_text': '16',
      'driver_number': '14',
      'driver_id': 'fernando-alonso',
      'constructor_id': 'aston-martin',
      'full_name': 'Fernando Alonso',
      'abbreviation': 'ALO',
      'constructor': 'Aston Martin Aramco',
      'qualifying_laps': 11,
      'qualifying_q1': '1:24.420',
      'qualifying_q2': null,
      'qualifying_q3': null,
      'qualifying_gap': null,
    });

    expect(entry.q1, '1:24.420');
    expect(entry.q2, isEmpty);
    expect(entry.q3, isEmpty);
  });
}
