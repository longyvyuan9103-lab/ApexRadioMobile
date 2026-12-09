/// Remote detailed circuit images discovered on the linked official race
/// pages on 2026-12-03 and re-read on 2026-12-08 for the season of 2027.
/// They are references, not bundled or relicensed assets.
///
/// The 2026 Bahrain page exposes a Kuala Lumpur image while Jolpica labels
/// the circuit "sepang"; that conflicting mapping is intentionally not shown.
/// The race of 2027 is back at Sakhir, and its own page carries the image of
/// that circuit, which is registered under the circuit id `bahrain`.
///
/// The official site publishes a picture per season, so the image of the
/// season of the race is used when the season is known.
String? officialDetailedCircuitImage(String circuitId, {String season = ''}) {
  final id = circuitId.replaceAll('-', '_');
  final bySeason = _imagesBySeason[season];
  if (bySeason != null) {
    final exact = bySeason[circuitId] ?? bySeason[id];
    if (exact != null) return exact;
  }
  return _images[circuitId] ?? _images[id];
}

const _images = <String, String>{
  'albert_park': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackmelbournedetailed.webp',
  'shanghai': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackshanghaidetailed.webp',
  'suzuka': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026tracksuzukadetailed.webp',
  'miami': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackmiamidetailed.webp',
  'villeneuve': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackmontrealdetailed.webp',
  'monaco': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackmontecarlodetailed.webp',
  'catalunya': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackcatalunyadetailed.webp',
  'red_bull_ring': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackspielbergdetailed.webp',
  'silverstone': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026tracksilverstonedetailed.webp',
  'spa': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackspafrancorchampsdetailed.webp',
  'hungaroring': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackhungaroringdetailed.webp',
  'zandvoort': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackzandvoortdetailed.webp',
  'monza': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackmonzadetailed.webp',
  'madring': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackmadringdetailed.webp',
  'baku': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackbakudetailed.webp',
  'marina_bay': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026tracksingaporedetailed.webp',
  'americas': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackaustindetailed.webp',
  'rodriguez': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackmexicocitydetailed.webp',
  'interlagos': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackinterlagosdetailed.webp',
  'vegas': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026tracklasvegasdetailed.webp',
  'losail': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026tracklusaildetailed.webp',
  'yas_marina': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2026/track/2026trackyasmarinacircuitdetailed.webp',
  'bahrain': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2027/track/2027tracksakhirdetailed.webp',
  'jeddah': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2027/track/2027trackjeddahdetailed.webp',
  'portimao': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2027/track/2027trackalgarveinternationalcircuitdetailed.webp',
  'istanbul': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2027/track/2027trackistanbuldetailed.webp',
};

/// The detailed circuit pictures of the races of the season of 2027.
///
/// The official site publishes one picture per race per season. The season
/// of 2027 races in twenty-four circuits, and every one of them carries a
/// picture of its own circuit.
const _imagesBySeason = <String, Map<String, String>>{
  '2027': {
    'bahrain': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2027/track/2027tracksakhirdetailed.webp',
    'jeddah': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2027/track/2027trackjeddahdetailed.webp',
    'albert_park': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2027/track/2027trackmelbournedetailed.webp',
    'suzuka': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2027/track/2027tracksuzukadetailed.webp',
    'shanghai': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2027/track/2027trackshanghaidetailed.webp',
    'miami': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2027/track/2027trackmiamidetailed.webp',
    'villeneuve': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2027/track/2027trackmontrealdetailed.webp',
    'monaco': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2027/track/2027trackmontecarlodetailed.webp',
    'portimao': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2027/track/2027trackalgarveinternationalcircuitdetailed.webp',
    'silverstone': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2027/track/2027tracksilverstonedetailed.webp',
    'red_bull_ring': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2027/track/2027trackspielbergdetailed.webp',
    'spa': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2027/track/2027trackspafrancorchampsdetailed.webp',
    'hungaroring': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2027/track/2027trackhungaroringdetailed.webp',
    'monza': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2027/track/2027trackmonzadetailed.webp',
    'madring': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2027/track/2027trackmadringdetailed.webp',
    'baku': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2027/track/2027trackbakudetailed.webp',
    'istanbul': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2027/track/2027trackistanbuldetailed.webp',
    'marina_bay': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2027/track/2027tracksingaporedetailed.webp',
    'americas': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2027/track/2027trackaustindetailed.webp',
    'rodriguez': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2027/track/2027trackmexicocitydetailed.webp',
    'interlagos': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2027/track/2027trackinterlagosdetailed.webp',
    'vegas': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2027/track/2027tracklasvegasdetailed.webp',
    'losail': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2027/track/2027tracklusaildetailed.webp',
    'yas_marina': 'https://media.formula1.com/image/upload/c_fit,h_704/q_auto/v1740000001/common/f1/2027/track/2027trackyasmarinadetailed.webp',
  },
};
