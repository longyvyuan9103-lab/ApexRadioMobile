/// IANA time zone names for the verified circuits of the current calendar.
///
/// This mapping lives in the data layer so schedule, calendar and reminder
/// code can resolve a circuit zone without depending on a widget. IANA names
/// are used instead of fixed offsets so daylight-saving changes are applied
/// to the actual session instant.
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
/// Returns the IANA zone for [circuitId], accepting both `albert_park` and
/// `albert-park` spellings. Returns null when the circuit is not verified so
/// callers can degrade instead of guessing an offset.
String? circuitTimeZoneFor(String circuitId) {
  if (circuitId.isEmpty) return null;
  return circuitTimeZoneNames[circuitId] ??
      circuitTimeZoneNames[circuitId.replaceAll('-', '_')];
}