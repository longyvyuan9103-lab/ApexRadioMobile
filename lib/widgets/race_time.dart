import 'package:timezone/data/latest_all.dart' as timezone_data;
import 'package:timezone/timezone.dart' as tz;

bool _initialized = false;

void initializeRaceTimeZones() {
  if (_initialized) return;
  timezone_data.initializeTimeZones();
  _initialized = true;
}

String circuitTimeLabel(
  DateTime? value,
  String circuitId, {
  bool hasExplicitTime = true,
  bool includeOffset = true,
}) {
  if (value == null) return '时间待定';
  if (!hasExplicitTime) return _dateLabel(value);
  final zoneName = circuitTimeZoneNames[circuitId];
  if (zoneName == null) return '赛道时区待核验';
  initializeRaceTimeZones();
  final local = tz.TZDateTime.from(value.toUtc(), tz.getLocation(zoneName));
  final label = _dateTimeLabel(local);
  return includeOffset
      ? '$label · ${_offsetLabel(local.timeZoneOffset)}'
      : label;
}

String beijingTimeLabel(DateTime? value, {bool hasExplicitTime = true}) {
  if (value == null) return '时间待定';
  if (!hasExplicitTime) return _dateLabel(value);
  initializeRaceTimeZones();
  final local = tz.TZDateTime.from(
    value.toUtc(),
    tz.getLocation('Asia/Shanghai'),
  );
  return _dateTimeLabel(local);
}

String _dateTimeLabel(tz.TZDateTime value) {
  return '${_dateLabel(value)} '
      '${value.hour.toString().padLeft(2, '0')}:'
      '${value.minute.toString().padLeft(2, '0')}';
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

/// IANA names are used instead of fixed offsets so daylight-saving changes
/// are applied to the actual session instant. Weather must use the same zone.
const circuitTimeZoneNames = <String, String>{
  'albert_park': 'Australia/Melbourne',
  'shanghai': 'Asia/Shanghai',
  'suzuka': 'Asia/Tokyo',
  'miami': 'America/New_York',
  'villeneuve': 'America/Toronto',
  'monaco': 'Europe/Monaco',
  'catalunya': 'Europe/Madrid',
  'red_bull_ring': 'Europe/Vienna',
  'silverstone': 'Europe/London',
  'spa': 'Europe/Brussels',
  'hungaroring': 'Europe/Budapest',
  'zandvoort': 'Europe/Amsterdam',
  'monza': 'Europe/Rome',
  'madring': 'Europe/Madrid',
  'baku': 'Asia/Baku',
  'sepang': 'Asia/Kuala_Lumpur',
  'marina_bay': 'Asia/Singapore',
  'americas': 'America/Chicago',
  'rodriguez': 'America/Mexico_City',
  'interlagos': 'America/Sao_Paulo',
  'vegas': 'America/Los_Angeles',
  'losail': 'Asia/Qatar',
  'yas_marina': 'Asia/Dubai',
};
