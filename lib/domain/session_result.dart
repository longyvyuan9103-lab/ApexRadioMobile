import '../core/time_format.dart';

enum SessionResultType {
  race,
  qualifying,
  sprint,
  practice1,
  practice2,
  practice3;

  bool get isPractice => index >= practice1.index;
}

class SessionResultEntry {
  const SessionResultEntry({
    required this.position,
    required this.positionLabel,
    required this.driverName,
    required this.driverCode,
    required this.teamName,
    required this.constructorId,
    this.driverId = '',
    this.number = '',
    this.grid,
    this.points,
    this.laps,
    this.status = '',
    this.totalTimeMillis,
    this.totalTimeLabel = '',
    this.gapToLeaderLabel = '',
    this.fastestLapLabel = '',
    this.fastestLapNumber,
    this.q1 = '',
    this.q2 = '',
    this.q3 = '',
  });

  final int position;
  final String positionLabel;
  final String driverName;
  final String driverCode;
  final String teamName;
  final String constructorId;
  final String driverId;
  final String number;
  final int? grid;
  final double? points;
  final int? laps;
  final String status;
  final int? totalTimeMillis;
  final String totalTimeLabel;
  final String gapToLeaderLabel;
  final String fastestLapLabel;
  final int? fastestLapNumber;
  final String q1;
  final String q2;
  final String q3;

  String get displayCode => driverCode.isEmpty ? driverName : driverCode;
}

class SessionResult {
  const SessionResult({
    required this.season,
    required this.round,
    required this.raceName,
    required this.type,
    required this.entries,
    this.sourceName = 'Jolpica F1',
  });

  final String season;
  final int round;
  final String raceName;
  final SessionResultType type;
  final List<SessionResultEntry> entries;
  final String sourceName;
}

/// A previous-car gap is meaningful only for cars on the same lap with
/// comparable absolute race times. Lapped and retired cars return null.
String? gapToPrevious(
  SessionResultEntry current,
  SessionResultEntry? previous,
) {
  if (previous == null ||
      current.laps == null ||
      current.laps != previous.laps) {
    return null;
  }
  final currentTime = current.totalTimeMillis;
  final previousTime = previous.totalTimeMillis;
  if (currentTime == null || previousTime == null) return null;
  final difference = currentTime - previousTime;
  if (difference < 0) return null;
  return '+${(difference / 1000).toStringAsFixed(3)}s';
}

String formatRaceDuration(int milliseconds) {
  final hours = milliseconds ~/ Duration.millisecondsPerHour;
  final minutes =
      (milliseconds % Duration.millisecondsPerHour) ~/
      Duration.millisecondsPerMinute;
  final seconds =
      (milliseconds % Duration.millisecondsPerMinute) ~/
      Duration.millisecondsPerSecond;
  final millis = milliseconds % Duration.millisecondsPerSecond;
  final minuteText = hours > 0 ? formatTwoDigits(minutes) : minutes.toString();
  return '$hours:$minuteText:${formatTwoDigits(seconds)}.'
      '${millis.toString().padLeft(3, '0')}';
}
