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
    this.time = '',
    this.qualifyingDate = '',
    this.qualifyingTime = '',
    this.circuitId = '',
    this.circuitLayoutId = '',
    this.placeName = '',
    this.countryName = '',
    this.latitude,
    this.longitude,
    this.turns,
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
  final String time;
  final String qualifyingDate;
  final String qualifyingTime;
  final String circuitId;
  final String circuitLayoutId;
  final String placeName;
  final String countryName;
  final double? latitude;
  final double? longitude;
  final int? turns;

  DateTime? get raceStart => _combineUtc(date, time);

  DateTime? get qualifyingStart => _combineUtc(qualifyingDate, qualifyingTime);

  String get scheduleLabel {
    final start = raceStart;
    if (start == null) return '比赛时间：未查询到具体时刻（F1DB 日期 $date）';
    return '比赛时间：${_utcLabel(start)}';
  }

  String get coordinatesLabel {
    final latitude = this.latitude;
    final longitude = this.longitude;
    if (latitude == null || longitude == null) return '未查询到';
    return '${latitude.toStringAsFixed(5)}°, ${longitude.toStringAsFixed(5)}°';
  }

  Race toRace() {
    final raceStart = this.raceStart;
    final qualifyingStart = this.qualifyingStart;
    return Race(
      round: round,
      name: grandPrixName,
      circuit: circuitName,
      circuitId: circuitId.replaceAll('-', '_'),
      location: placeName,
      country: countryName,
      start: raceStart ?? DateTime.tryParse(date),
      hasExplicitTime: raceStart != null,
      status: RaceStatus.completed,
      latitude: latitude,
      longitude: longitude,
      sessions: [
        RaceSession(
          name: '排位赛',
          start: qualifyingStart,
          hasExplicitTime: qualifyingStart != null,
        ),
        RaceSession(
          name: '正赛',
          start: raceStart ?? DateTime.tryParse(date),
          hasExplicitTime: raceStart != null,
        ),
      ],
    );
  }

  static DateTime? _combineUtc(String date, String time) {
    final dateValue = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$')
        .firstMatch(date.trim());
    final timeValue = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(time.trim());
    if (dateValue == null || timeValue == null) return null;
    final year = int.tryParse(dateValue.group(1)!);
    final month = int.tryParse(dateValue.group(2)!);
    final day = int.tryParse(dateValue.group(3)!);
    final hour = int.tryParse(timeValue.group(1)!);
    final minute = int.tryParse(timeValue.group(2)!);
    if (year == null ||
        month == null ||
        day == null ||
        hour == null ||
        minute == null ||
        hour > 23 ||
        minute > 59) {
      return null;
    }
    return DateTime.utc(year, month, day, hour, minute);
  }

  static String _utcLabel(DateTime value) {
    final date =
        '${value.year.toString().padLeft(4, '0')}-'
        '${value.month.toString().padLeft(2, '0')}-'
        '${value.day.toString().padLeft(2, '0')}';
    final time =
        '${value.hour.toString().padLeft(2, '0')}:'
        '${value.minute.toString().padLeft(2, '0')}';
    return '$date $time UTC';
  }
}
