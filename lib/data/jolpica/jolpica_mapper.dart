import '../../domain/race.dart';
import '../circuit_timezones.dart';
import '../race_repository.dart';

abstract final class JolpicaMapper {
  static SeasonData fromResponses({
    required Map<String, dynamic> racesResponse,
    required Map<String, dynamic> standingsResponse,
    Map<String, dynamic>? constructorStandingsResponse,
    DateTime? referenceTime,
    DateTime? fetchedAt,
  }) {
    try {
      final raceTable = _requiredMap(
        _requiredMap(racesResponse['MRData'], 'MRData')['RaceTable'],
        'RaceTable',
      );
      final raceRows = _requiredList(raceTable['Races'], 'Races');
      final season = _requiredString(raceTable['season'], 'season');
      final now = referenceTime ?? DateTime.now();

      final pendingRaces = <_PendingRace>[];
      for (final row in raceRows) {
        final race = _requiredMap(row, 'race');
        final circuit = _requiredMap(race['Circuit'], 'Circuit');
        final location = _requiredMap(circuit['Location'], 'Location');
        final circuitId = circuit['circuitId'] as String? ?? '';
        final circuitZone = circuitTimeZoneFor(circuitId);
        final parsedStart = _parseDateTime(race);
        final sessions =
            <RaceSession>[
              for (final definition in _sessionDefinitions)
                if (race[definition.key] case final Map<String, dynamic> value)
                  _sessionFrom(definition, _parseDateTime(value), circuitZone),
              RaceSession(
                sessionKey: 'Race',
                name: '正赛',
                start: parsedStart.value,
                hasExplicitTime: parsedStart.hasExplicitTime,
                dateText: parsedStart.dateText,
                tzName: circuitZone,
              ),
            ]..sort((a, b) {
              if (a.start == null) return 1;
              if (b.start == null) return -1;
              return a.start!.compareTo(b.start!);
            });

        pendingRaces.add(
          _PendingRace(
            round: _parseInt(race['round'], 'round'),
            name: _requiredString(race['raceName'], 'raceName'),
            circuit: _requiredString(circuit['circuitName'], 'circuitName'),
            circuitId: circuitId,
            location: _requiredString(location['locality'], 'locality'),
            country: _requiredString(location['country'], 'country'),
            latitude: _parseOptionalDouble(location['lat'], 'lat'),
            longitude: _parseOptionalDouble(location['long'], 'long'),
            start: parsedStart.value,
            hasExplicitTime: parsedStart.hasExplicitTime,
            dateText: parsedStart.dateText,
            tzName: circuitZone,
            sessions: sessions,
          ),
        );
      }
      pendingRaces.sort((a, b) => a.round.compareTo(b.round));

      final nextRound = _findNextRound(pendingRaces, now);
      final races = [
        for (final race in pendingRaces)
          Race(
            round: race.round,
            name: race.name,
            circuit: race.circuit,
            circuitId: race.circuitId,
            season: season,
            dateText: race.dateText,
            tzName: race.tzName,
            location: race.location,
            country: race.country,
            latitude: race.latitude,
            longitude: race.longitude,
            start: race.start,
            hasExplicitTime: race.hasExplicitTime,
            status: switch (race.round) {
              _ when nextRound == null => RaceStatus.completed,
              final round when round < nextRound => RaceStatus.completed,
              final round when round == nextRound => RaceStatus.next,
              _ => RaceStatus.upcoming,
            },
            sessions: List.unmodifiable(race.sessions),
          ),
      ];

      return SeasonData(
        season: season,
        races: List.unmodifiable(races),
        standings: List.unmodifiable(_parseStandings(standingsResponse)),
        constructorStandings: List.unmodifiable(
          constructorStandingsResponse == null
              ? const <ConstructorStanding>[]
              : _parseConstructorStandings(constructorStandingsResponse),
        ),
        fetchedAt: fetchedAt ?? DateTime.now(),
      );
    } on RaceDataException {
      rethrow;
    } on Object catch (error) {
      throw RaceDataException('赛事数据格式无法识别。', error);
    }
  }

  static int? _findNextRound(List<_PendingRace> races, DateTime now) {
    for (final race in races) {
      final start = race.start;
      if (start == null) return race.round;
      final localStart = start.toLocal();
      final raceDay = DateTime(
        localStart.year,
        localStart.month,
        localStart.day,
      );
      final localNow = now.toLocal();
      final today = DateTime(localNow.year, localNow.month, localNow.day);
      if (!raceDay.isBefore(today)) return race.round;
    }
    return null;
  }

  static List<DriverStanding> _parseStandings(Map<String, dynamic> response) {
    final list = _firstStandingsList(response);
    if (list == null) return const [];
    final rows = _requiredList(list['DriverStandings'], 'DriverStandings');
    return [
      for (final row in rows)
        _parseStanding(_requiredMap(row, 'DriverStanding')),
    ]..sort((a, b) => a.position.compareTo(b.position));
  }

  static DriverStanding _parseStanding(Map<String, dynamic> row) {
    final driver = _requiredMap(row['Driver'], 'Driver');
    final constructors = _requiredList(row['Constructors'], 'Constructors');
    final constructorRows = [
      for (final constructor in constructors)
        _requiredMap(constructor, 'Constructor'),
    ];
    final teams = [
      for (final constructor in constructorRows)
        _requiredString(constructor['name'], 'Constructor.name'),
    ];
    final givenName = _requiredString(driver['givenName'], 'givenName');
    final familyName = _requiredString(driver['familyName'], 'familyName');
    return DriverStanding(
      position: _parseInt(row['position'], 'position'),
      name: '$givenName $familyName',
      driverId: driver['driverId'] as String? ?? '',
      code: driver['code'] as String? ?? '',
      number: driver['permanentNumber'] as String? ?? '',
      nationality: driver['nationality'] as String? ?? '',
      team: teams.join(' / '),
      constructorId: constructorRows.isEmpty
          ? ''
          : constructorRows.last['constructorId'] as String? ?? '',
      points: _parseDouble(row['points'], 'points'),
      wins: _parseInt(row['wins'] ?? '0', 'wins'),
    );
  }

  static List<ConstructorStanding> _parseConstructorStandings(
    Map<String, dynamic> response,
  ) {
    final list = _firstStandingsList(response);
    if (list == null) return const [];
    final rows = _requiredList(
      list['ConstructorStandings'],
      'ConstructorStandings',
    );
    return [
      for (final row in rows)
        _parseConstructorStanding(_requiredMap(row, 'ConstructorStanding')),
    ]..sort((a, b) => a.position.compareTo(b.position));
  }

  static ConstructorStanding _parseConstructorStanding(
    Map<String, dynamic> row,
  ) {
    final constructor = _requiredMap(row['Constructor'], 'Constructor');
    return ConstructorStanding(
      position: _parseInt(row['position'], 'position'),
      constructorId: _requiredString(
        constructor['constructorId'],
        'Constructor.constructorId',
      ),
      name: _requiredString(constructor['name'], 'Constructor.name'),
      nationality: constructor['nationality'] as String? ?? '',
      points: _parseDouble(row['points'], 'points'),
      wins: _parseInt(row['wins'] ?? '0', 'wins'),
    );
  }

  static Map<String, dynamic>? _firstStandingsList(
    Map<String, dynamic> response,
  ) {
    final standingsTable = _requiredMap(
      _requiredMap(response['MRData'], 'MRData')['StandingsTable'],
      'StandingsTable',
    );
    final lists = _requiredList(
      standingsTable['StandingsLists'],
      'StandingsLists',
    );
    if (lists.isEmpty) return null;
    return _requiredMap(lists.first, 'StandingsLists[0]');
  }

  /// Parses a source date/time pair into a UTC instant.
  ///
  /// When the source publishes no time, [value] stays null and only the raw
  /// date text is kept. A local midnight is never substituted, because that
  /// would present a fabricated instant as a real start time.
  static _ParsedDateTime _parseDateTime(Map<String, dynamic> value) {
    final date = _requiredString(value['date'], 'date');
    final time = value['time'] as String?;
    if (time == null) {
      return _ParsedDateTime(null, date, false);
    }
    final text = '${date}T$time';
    final parsed = DateTime.tryParse(text);
    if (parsed == null) {
      throw RaceDataException('赛事时间格式无法识别：$text');
    }
    return _ParsedDateTime(parsed.toUtc(), date, true);
  }

  static RaceSession _sessionFrom(
    ({String key, String label}) definition,
    _ParsedDateTime parsed,
    String? circuitZone,
  ) {
    return RaceSession(
      sessionKey: definition.key,
      name: definition.label,
      start: parsed.value,
      hasExplicitTime: parsed.hasExplicitTime,
      dateText: parsed.dateText,
      tzName: circuitZone,
    );
  }

  static Map<String, dynamic> _requiredMap(Object? value, String field) {
    if (value is Map<String, dynamic>) return value;
    throw RaceDataException('赛事数据缺少字段：$field');
  }

  static List<dynamic> _requiredList(Object? value, String field) {
    if (value is List<dynamic>) return value;
    throw RaceDataException('赛事数据缺少字段：$field');
  }

  static String _requiredString(Object? value, String field) {
    if (value is String && value.isNotEmpty) return value;
    throw RaceDataException('赛事数据缺少字段：$field');
  }

  static int _parseInt(Object? value, String field) {
    final parsed = int.tryParse(value?.toString() ?? '');
    if (parsed == null) {
      throw RaceDataException('赛事数据数值格式错误：$field');
    }
    return parsed;
  }

  static double _parseDouble(Object? value, String field) {
    final parsed = double.tryParse(value?.toString() ?? '');
    if (parsed == null) {
      throw RaceDataException('赛事数据数值格式错误：$field');
    }
    return parsed;
  }

  static double? _parseOptionalDouble(Object? value, String field) {
    if (value == null) return null;
    final parsed = double.tryParse(value.toString());
    if (parsed == null) {
      throw RaceDataException('赛事数据数值格式错误：$field');
    }
    return parsed;
  }
}

const _sessionDefinitions = [
  (key: 'FirstPractice', label: '第一次练习'),
  (key: 'SecondPractice', label: '第二次练习'),
  (key: 'ThirdPractice', label: '第三次练习'),
  (key: 'SprintQualifying', label: '冲刺排位'),
  (key: 'Sprint', label: '冲刺赛'),
  (key: 'Qualifying', label: '排位赛'),
];

class _PendingRace {
  const _PendingRace({
    required this.round,
    required this.dateText,
    required this.tzName,
    required this.name,
    required this.circuit,
    required this.circuitId,
    required this.location,
    required this.country,
    required this.latitude,
    required this.longitude,
    required this.start,
    required this.hasExplicitTime,
    required this.sessions,
  });

  final int round;
  final String name;
  final String circuit;
  final String circuitId;
  final String location;
  final String country;
  final double? latitude;
  final double? longitude;
  final DateTime? start;
  final bool hasExplicitTime;
  final String dateText;
  final String? tzName;
  final List<RaceSession> sessions;
}

class _ParsedDateTime {
  const _ParsedDateTime(this.value, this.dateText, this.hasExplicitTime);

  /// UTC instant, or null when the source publishes no explicit time.
  final DateTime? value;

  /// Raw `YYYY-MM-DD` date published by the source.
  final String dateText;

  final bool hasExplicitTime;
}
