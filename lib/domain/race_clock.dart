/// Formats a session in the local time of its circuit.
///
/// The schedule source publishes absolute UTC instants. The event display
/// shows the local time of the track, so a reader sees the session as it
/// happens at the circuit. When the zone of the circuit is not verified the
/// label says so instead of silently using the zone of the device.
library;

import 'package:timezone/data/latest_all.dart' as timezone_data;
import 'package:timezone/timezone.dart' as tz;

import '../core/time_format.dart';

bool _initialized = false;

/// Loads the IANA time zone database once.
void initializeRaceClock() {
  if (_initialized) return;
  timezone_data.initializeTimeZones();
  _initialized = true;
}

/// The local time of [value] in [zoneName].
///
/// Returns null when the zone is unknown or the database has no such zone,
/// so callers can show an explicit unknown state instead of a wrong time.
tz.TZDateTime? circuitLocalTime(DateTime value, String? zoneName) {
  if (zoneName == null || zoneName.isEmpty) return null;
  initializeRaceClock();
  try {
    return tz.TZDateTime.from(value.toUtc(), tz.getLocation(zoneName));
  } on Object {
    return null;
  }
}

/// Label of a session in the local time of its circuit.
String circuitLocalLabel(
  DateTime? value,
  String? zoneName, {
  required bool hasExplicitTime,
}) {
  if (value == null) return '时间待定';
  if (!hasExplicitTime) {
    final utc = value.toUtc();
    return '${utc.month}月${utc.day}日';
  }
  final local = circuitLocalTime(value, zoneName);
  if (local == null) return '赛道当地时间待核验';
  return '${local.month}月${local.day}日 ${formatClockTime(local)}';
}
