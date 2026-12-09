/// Mapping of the official site race paths to the circuits of the app.
///
/// The official site names a race weekend by the slug of its page, for
/// example `great-britain`, while the app names a circuit by the id of its
/// outline, for example `silverstone`. The table below joins the two, so the
/// outline and the header image of a race come from the same circuit.
///
/// The key of the table is the path of the race page exactly as the official
/// calendar writes it, because that is the value the calendar hands to the
/// app. The value is the circuit id of the app.
///
/// A race that the table does not know has no circuit id, and the app shows
/// the generic placeholder instead of the outline of another circuit.
library;

/// The circuit id of the official race path [slug].
///
/// [track] is the name of the track as the official site writes it. It
/// matters for the races that moved: the Bahrain Grand Prix of the season
/// 2026 was held in Malaysia, so the path is the same but the circuit is not.
/// The race of 2027 is back at the Bahrain International Circuit and uses the
/// outline of `bahrain`.
String officialCircuitId(String slug, {String track = ''}) {
  if (slug == 'bahrain') {
    // The 2026 Bahrain Grand Prix was held at Sepang, the 2027 race is
    // back in Bahrain. The track name tells the two apart.
    return track.toLowerCase().contains('kuala lumpur') ? 'sepang' : 'bahrain';
  }
  return _circuitIdsBySlug[slug] ?? '';
}

/// The IANA time zone of the official race path [slug].
///
/// The zone is needed to show a session in the local time of its circuit.
/// A race the table does not know has no zone, and the app says that the
/// local time is not verified instead of guessing an offset.
String? officialTimeZone(String slug) => _zonesBySlug[slug];

/// The circuit id of every race path of the official site.
///
/// The paths are the ones the calendar pages of the seasons 2026 and 2027
/// use. The three circuits that the season 2027 adds are in the table as
/// well: Jeddah, Portimão and Istanbul.
const _circuitIdsBySlug = <String, String>{
  'australia': 'albert_park',
  'china': 'shanghai',
  'japan': 'suzuka',
  'miami': 'miami',
  'canada': 'villeneuve',
  'monaco': 'monaco',
  'barcelona-catalunya': 'catalunya',
  'austria': 'red_bull_ring',
  'great-britain': 'silverstone',
  'belgium': 'spa',
  'hungary': 'hungaroring',
  'netherlands': 'zandvoort',
  'italy': 'monza',
  'spain': 'madring',
  'azerbaijan': 'baku',
  'bahrain': 'bahrain',
  'saudi-arabia': 'jeddah',
  'portugal': 'portimao',
  'turkey': 'istanbul',
  'singapore': 'marina_bay',
  'united-states': 'americas',
  'mexico': 'rodriguez',
  'brazil': 'interlagos',
  'las-vegas': 'vegas',
  'qatar': 'losail',
  'united-arab-emirates': 'yas_marina',
};

const _zonesBySlug = <String, String>{
  'australia': 'Australia/Melbourne',
  'china': 'Asia/Shanghai',
  'japan': 'Asia/Tokyo',
  'miami': 'America/New_York',
  'canada': 'America/Toronto',
  'monaco': 'Europe/Monaco',
  'barcelona-catalunya': 'Europe/Madrid',
  'austria': 'Europe/Vienna',
  'great-britain': 'Europe/London',
  'belgium': 'Europe/Brussels',
  'hungary': 'Europe/Budapest',
  'netherlands': 'Europe/Amsterdam',
  'italy': 'Europe/Rome',
  'spain': 'Europe/Madrid',
  'azerbaijan': 'Asia/Baku',
  'bahrain': 'Asia/Bahrain',
  'saudi-arabia': 'Asia/Riyadh',
  'singapore': 'Asia/Singapore',
  'united-states': 'America/Chicago',
  'mexico': 'America/Mexico_City',
  'brazil': 'America/Sao_Paulo',
  'las-vegas': 'America/Los_Angeles',
  'qatar': 'Asia/Qatar',
  'united-arab-emirates': 'Asia/Dubai',
  'portugal': 'Europe/Lisbon',
  'turkey': 'Europe/Istanbul',
};
