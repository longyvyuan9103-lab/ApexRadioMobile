import 'package:timezone/timezone.dart' as tz;

import '../data/circuit_timezones.dart';
import '../domain/race_clock.dart';

void initializeRaceTimeZones() {
  initializeRaceClock();
}

/// Label of an event in the local time of its circuit.
String circuitTimeLabel(
  DateTime? value,
  String circuitId, {
  bool hasExplicitTime = true,
  bool includeOffset = true,
}) {
  if (value == null) return '时间待定';
  if (!hasExplicitTime) return _dateLabel(value.toUtc());
  final zoneName = circuitTimeZoneFor(circuitId);
  final local = circuitLocalTime(value, zoneName);
  if (local == null) return '赛道时区待核验';
  final label = _dateTimeLabel(local);
  return includeOffset
      ? '$label · ${_offsetLabel(local.timeZoneOffset)}'
      : label;
}

/// Label of an event in the local time of Beijing.
String beijingTimeLabel(DateTime? value, {bool hasExplicitTime = true}) {
  if (value == null) return '时间待定';
  if (!hasExplicitTime) return _dateLabel(value.toUtc());
  final local = circuitLocalTime(value, 'Asia/Shanghai');
  if (local == null) return '北京时间待核验';
  return _dateTimeLabel(local);
}

String _dateTimeLabel(tz.TZDateTime local) {
  return '${_dateLabel(local)} '
      '${local.hour.toString().padLeft(2, '0')}:'
      '${local.minute.toString().padLeft(2, '0')}';
}

String _dateLabel(DateTime value) => '${value.month}月${value.day}日';

String _offsetLabel(Duration offset) {
  final minutes = offset.inMinutes;
  final sign = minutes < 0 ? '-' : '+';
  final absolute = minutes.abs();
  return 'UTC$sign'
      '${(absolute ~/ 60).toString().padLeft(2, '0')}:'
      '${(absolute % 60).toString().padLeft(2, '0')}';
}
