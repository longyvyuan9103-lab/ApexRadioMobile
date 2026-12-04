enum RaceStatus { completed, next, upcoming }

class RaceSession {
  const RaceSession({
    required this.name,
    required this.start,
    required this.hasExplicitTime,
  });

  final String name;
  final DateTime? start;
  final bool hasExplicitTime;

  String get timeLabel {
    final value = start;
    if (value == null) return '时间待定';
    final local = value.toLocal();
    final date = '${local.month}月${local.day}日';
    if (!hasExplicitTime) return date;
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$date $hour:$minute';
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
    this.circuitId = '',
    this.latitude,
    this.longitude,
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
  final RaceStatus status;
  final List<RaceSession> sessions;

  String get dateLabel {
    final value = start;
    if (value == null) return '日期待定';
    final local = value.toLocal();
    final date = '${local.month}月${local.day}日';
    if (!hasExplicitTime) return date;
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$date $hour:$minute';
  }

  String get coordinatesLabel {
    final lat = latitude;
    final lng = longitude;
    if (lat == null || lng == null) return '坐标待核验';
    return '${lat.toStringAsFixed(5)}°, ${lng.toStringAsFixed(5)}°';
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
  });

  final String season;
  final List<Race> races;
  final List<DriverStanding> standings;
  final List<ConstructorStanding> constructorStandings;
  final DateTime fetchedAt;
  final String sourceName;

  Race? get nextRace {
    for (final race in races) {
      if (race.status != RaceStatus.completed) return race;
    }
    return null;
  }
}
