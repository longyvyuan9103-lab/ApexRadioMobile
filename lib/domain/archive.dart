import 'race.dart';

class ArchiveChampion {
  const ArchiveChampion({
    required this.name,
    required this.points,
    this.id = '',
  });

  final String id;
  final String name;
  final double points;

  String get pointsLabel => formatPoints(points);
}

class ArchiveSeason {
  const ArchiveSeason({
    required this.year,
    required this.raceCount,
    this.driverChampion,
    this.constructorChampion,
  });

  final int year;
  final int raceCount;
  final ArchiveChampion? driverChampion;
  final ArchiveChampion? constructorChampion;
}

class ArchiveRace {
  const ArchiveRace({
    required this.id,
    required this.year,
    required this.round,
    required this.date,
    required this.grandPrixName,
    required this.officialName,
    required this.circuitName,
    required this.courseLengthKm,
    required this.laps,
    required this.distanceKm,
  });

  final int id;
  final int year;
  final int round;
  final String date;
  final String grandPrixName;
  final String officialName;
  final String circuitName;
  final double courseLengthKm;
  final int laps;
  final double distanceKm;

  Race toRace() {
    return Race(
      round: round,
      name: grandPrixName,
      circuit: circuitName,
      location: '',
      country: '',
      start: DateTime.tryParse(date),
      hasExplicitTime: false,
      status: RaceStatus.completed,
      sessions: [
        RaceSession(
          name: '正赛',
          start: DateTime.tryParse(date),
          hasExplicitTime: false,
        ),
      ],
    );
  }
}
