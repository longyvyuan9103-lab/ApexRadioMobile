import 'race_clock.dart';

enum RaceStatus { completed, next, upcoming }

/// A single session of a race weekend.
///
/// [sessionKey] is the data-source field name (`FirstPractice`, `Qualifying`,
/// `SprintQualifying`, `Sprint`, `Race`) and is the only stable identity of a
/// session. [name] is a display label and must never be used as a key.
class RaceSession {
  const RaceSession({
    required this.sessionKey,
    required this.name,
    required this.start,
    required this.hasExplicitTime,
    this.end,
    this.hasExplicitEnd = false,
    this.dateText = '',
    this.tzName,
  });

  /// Data-source field name. Stable across renames of the display label.
  final String sessionKey;

  /// Display label only. Never use it as a key.
  final String name;

  /// UTC instant of the session start. Null when the source publishes only a
  /// calendar date; a fabricated local midnight is never substituted.
  final DateTime? start;

  /// UTC instant of the session end. Only set when the source states one.
  final DateTime? end;

  final bool hasExplicitTime;
  final bool hasExplicitEnd;

  /// Raw `YYYY-MM-DD` date published by the source.
  final String dateText;

  /// IANA zone of the circuit, when the circuit is verified.
  final String? tzName;

  int? get utcStartMillis => start?.toUtc().millisecondsSinceEpoch;

  int? get utcEndMillis => end?.toUtc().millisecondsSinceEpoch;

  String get timeLabel {
    final value = start;
    if (value == null) {
      if (dateText.isEmpty) return '时间待定';
      final parsed = DateTime.tryParse('${dateText}T00:00:00Z');
      if (parsed == null) return '时间待定';
      return '${parsed.month}月${parsed.day}日 时间待定';
    }
    return circuitLocalLabel(value, tzName, hasExplicitTime: hasExplicitTime);
  }
}

class Race {
  const Race({
    required this.round,
    required this.name,
    required this.circuit,
    required this.location,
    required this.country,
    required this.start,
    required this.hasExplicitTime,
    required this.status,
    required this.sessions,
    this.season = '',
    this.circuitId = '',
    this.dateText = '',
    this.tzName,
    this.latitude,
    this.longitude,
    this.weekendText,
    this.weekendStart,
    this.weekendEnd,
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

  /// The weekend of the race as the source publishes it, for example
  /// `12 - 14 Mar`.
  ///
  /// The official calendar page states the days of a weekend but not the start
  /// of the race, so the text is kept as it is and no instant is derived from
  /// it.
  final String? weekendText;

  /// The first day of the weekend, when the source states the weekend as a
  /// range of days.
  ///
  /// The official calendar page states the days of a weekend but not the start
  /// of the race, so the days are kept as they are and no instant is derived
  /// from them.
  final DateTime? weekendStart;

  /// The last day of the weekend, when the source states the weekend as a
  /// range of days.
  final DateTime? weekendEnd;

  /// Season the race belongs to, used to build stable internal event ids.
  final String season;

  /// Raw `YYYY-MM-DD` date published by the source.
  final String dateText;

  /// IANA zone of the circuit, when the circuit is verified.
  final String? tzName;

  final RaceStatus status;
  final List<RaceSession> sessions;

  int? get utcStartMillis => start?.toUtc().millisecondsSinceEpoch;

  String get dateLabel {
    final value = start;
    if (value == null) {
      if (dateText.isEmpty) return '日期待定';
      final parsed = DateTime.tryParse('${dateText}T00:00:00Z');
      if (parsed == null) return '日期待定';
      return '${parsed.month}月${parsed.day}日 日期待定';
    }
    return circuitLocalLabel(value, tzName, hasExplicitTime: hasExplicitTime);
  }

  String get coordinatesLabel {
    final lat = latitude;
    final lng = longitude;
    if (lat == null || lng == null) return '坐标待核验';
    return '${lat.toStringAsFixed(5)}°, ${lng.toStringAsFixed(5)}°';
  }

  /// A copy of this race with some fields replaced.
  ///
  /// The sessions of a race weekend of the next season are read when the
  /// weekend is opened, because the official site publishes them on the page
  /// of that weekend. The copy carries the sessions that were read.
  Race copyWith({List<RaceSession>? sessions, String? weekendText}) {
    return Race(
      round: round,
      name: name,
      circuit: circuit,
      location: location,
      country: country,
      latitude: latitude,
      longitude: longitude,
      start: start,
      hasExplicitTime: hasExplicitTime,
      status: status,
      sessions: sessions ?? this.sessions,
      season: season,
      circuitId: circuitId,
      dateText: dateText,
      tzName: tzName,
      weekendText: weekendText ?? this.weekendText,
      weekendStart: weekendStart,
      weekendEnd: weekendEnd,
    );
  }
}

class DriverStanding {
  const DriverStanding({
    required this.position,
    required this.name,
    required this.code,
    required this.team,
    required this.points,
    this.driverId = '',
    this.number = '',
    this.nationality = '',
    this.wins = 0,
    this.constructorId = '',
  });

  final int position;
  final String name;
  final String driverId;
  final String code;
  final String number;
  final String nationality;
  final String team;
  final String constructorId;
  final double points;
  final int wins;

  String get displayName {
    final parts = name.split(' ');
    if (parts.length < 2 || code.isEmpty) return name;
    return '${parts.first[0]}. ${parts.last}';
  }

  String get pointsLabel => formatPoints(points);
}

class ConstructorStanding {
  const ConstructorStanding({
    required this.position,
    required this.constructorId,
    required this.name,
    required this.nationality,
    required this.points,
    required this.wins,
  });

  final int position;
  final String constructorId;
  final String name;
  final String nationality;
  final double points;
  final int wins;

  String get pointsLabel => formatPoints(points);
}

String formatPoints(double points) {
  if (points == points.roundToDouble()) return points.toInt().toString();
  return points.toStringAsFixed(1);
}

class SeasonData {
  const SeasonData({
    required this.season,
    required this.races,
    required this.standings,
    required this.fetchedAt,
    this.constructorStandings = const [],
    this.sourceName = 'Jolpica F1',
    this.crossCheckSources = const [],
    this.disputedRounds = const {},
    this.withheldRounds = const [],
    this.soleSource,
  });

  final String season;
  final List<Race> races;
  final List<DriverStanding> standings;
  final List<ConstructorStanding> constructorStandings;
  final DateTime fetchedAt;
  final String sourceName;

  /// The names of the sources that reported this season.
  ///
  /// The season is cross-checked, so the application never depends on one
  /// source alone. An empty list means the season was not cross-checked.
  final List<String> crossCheckSources;

  /// The rounds whose sources reported different values.
  ///
  /// The value of the authoritative source is shown and the round is marked,
  /// so a difference is never hidden from the user.
  final Set<int> disputedRounds;

  /// The rounds that only one source reported.
  ///
  /// These races are not published, because a single source can be wrong.
  final List<int> withheldRounds;

  /// The name of the only source that reported this season.
  ///
  /// It is set when the other source has not published the season at all.
  final String? soleSource;

  Race? get nextRace {
    for (final race in races) {
      if (race.status != RaceStatus.completed) return race;
    }
    return null;
  }

  /// A copy of this season with some fields replaced.
  ///
  /// The sessions of the weekends of the next season are read when they are
  /// needed, so the season is copied with the weekends that carry sessions.
  SeasonData copyWith({
    List<Race>? races,
    String? sourceName,
    List<String>? crossCheckSources,
    Set<int>? disputedRounds,
    List<int>? withheldRounds,
    String? soleSource,
  }) {
    return SeasonData(
      season: season,
      races: races ?? this.races,
      standings: standings,
      constructorStandings: constructorStandings,
      fetchedAt: fetchedAt,
      sourceName: sourceName ?? this.sourceName,
      crossCheckSources: crossCheckSources ?? this.crossCheckSources,
      disputedRounds: disputedRounds ?? this.disputedRounds,
      withheldRounds: withheldRounds ?? this.withheldRounds,
      soleSource: soleSource ?? this.soleSource,
    );
  }
}
