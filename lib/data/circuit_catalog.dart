class CircuitFacts {
  const CircuitFacts({
    required this.circuitId,
    required this.lengthKm,
    required this.laps,
    required this.raceDistanceKm,
    required this.officialUrl,
    this.lapsDistanceSeason = 0,
  });

  final String circuitId;

  /// The length of the circuit, in kilometres.
  final double lengthKm;

  /// The number of laps of the race, when the official page states it.
  final int? laps;

  /// The distance of the race, in kilometres, when the official page states
  /// it. The value is kept verbatim and is never length multiplied by laps.
  final double? raceDistanceKm;

  /// The page of the official site that carries the values.
  final String officialUrl;

  /// The season whose official page published [laps] and [raceDistanceKm].
  ///
  /// It is the season of [officialUrl] when that page states both. When the
  /// page of the season does not state them yet, it is the season of the
  /// last race held on this circuit, and the app says so below the values.
  final int lapsDistanceSeason;

  String get outlineAsset => 'assets/circuits/$circuitId.json';
  String get lengthLabel => '${lengthKm.toStringAsFixed(3)} km';

  /// The laps of the race, or the note that the official site has not
  /// published them yet.
  String get lapsLabel => laps == null ? '官方未公布' : '$laps 圈';

  /// The distance of the race, or the note that the official site has not
  /// published it yet.
  String get raceDistanceLabel =>
      raceDistanceKm == null
      ? '官方未公布'
      : '${raceDistanceKm!.toStringAsFixed(3)} km';

  CircuitFacts copyWith({String? officialUrl}) => CircuitFacts(
    circuitId: circuitId,
    lengthKm: lengthKm,
    laps: laps,
    raceDistanceKm: raceDistanceKm,
    officialUrl: officialUrl ?? this.officialUrl,
    lapsDistanceSeason: lapsDistanceSeason,
  );
}

/// The facts of the circuit [circuitId].
///
/// [season] is the season of the race the facts are shown for. The official
/// site publishes a separate page per season, and the page of the season of
/// the race is the one the app links to.
///
/// The facts themselves are read from each linked Formula 1 page on
/// 2026-12-02 and re-read on 2026-12-08 for the season of 2027. The race
/// distance is kept verbatim and is deliberately not length multiplied by
/// laps.
///
/// `bahrain` is the one entry that is not read from a 2026 page: the 2027
/// season page publishes the circuit length but not the lap count and the
/// race distance yet (both are null on 2026-12-08), so the values of the last
/// race held on this circuit are used, the 2025 Bahrain Grand Prix at Sakhir,
/// read from its own official page.
///
/// The same rule applies to the three circuits that the season of 2027 adds
/// and to every circuit whose page of 2027 does not publish the lap count
/// yet. [CircuitFacts.lapsDistanceSeason] names the season the values come
/// from, so the app can show where they were read.
CircuitFacts? circuitFactsFor(String circuitId, {String season = ''}) {
  final base = _circuitFacts[circuitId];
  if (base == null) return null;
  final url = _officialUrlsBySeason[season]?[circuitId];
  if (url == null || url == base.officialUrl) return base;
  return base.copyWith(officialUrl: url);
}

const _circuitFacts = <String, CircuitFacts>{
  'albert_park': CircuitFacts(
    circuitId: 'albert_park',
    lengthKm: 5.278,
    laps: 58,
    raceDistanceKm: 306.124,
    officialUrl: 'https://www.formula1.com/en/racing/2026/australia',
    lapsDistanceSeason: 2026,
  ),
  'shanghai': CircuitFacts(
    circuitId: 'shanghai',
    lengthKm: 5.451,
    laps: 56,
    raceDistanceKm: 305.066,
    officialUrl: 'https://www.formula1.com/en/racing/2026/china',
    lapsDistanceSeason: 2026,
  ),
  'suzuka': CircuitFacts(
    circuitId: 'suzuka',
    lengthKm: 5.807,
    laps: 53,
    raceDistanceKm: 307.471,
    officialUrl: 'https://www.formula1.com/en/racing/2026/japan',
    lapsDistanceSeason: 2026,
  ),
  'miami': CircuitFacts(
    circuitId: 'miami',
    lengthKm: 5.412,
    laps: 57,
    raceDistanceKm: 308.326,
    officialUrl: 'https://www.formula1.com/en/racing/2026/miami',
    lapsDistanceSeason: 2026,
  ),
  'villeneuve': CircuitFacts(
    circuitId: 'villeneuve',
    lengthKm: 4.361,
    laps: 70,
    raceDistanceKm: 305.27,
    officialUrl: 'https://www.formula1.com/en/racing/2026/canada',
    lapsDistanceSeason: 2026,
  ),
  'monaco': CircuitFacts(
    circuitId: 'monaco',
    lengthKm: 3.337,
    laps: 78,
    raceDistanceKm: 260.286,
    officialUrl: 'https://www.formula1.com/en/racing/2026/monaco',
    lapsDistanceSeason: 2026,
  ),
  'catalunya': CircuitFacts(
    circuitId: 'catalunya',
    lengthKm: 4.657,
    laps: 66,
    raceDistanceKm: 307.236,
    officialUrl: 'https://www.formula1.com/en/racing/2026/barcelona-catalunya',
    lapsDistanceSeason: 2026,
  ),
  'red_bull_ring': CircuitFacts(
    circuitId: 'red_bull_ring',
    lengthKm: 4.326,
    laps: 71,
    raceDistanceKm: 307.026,
    officialUrl: 'https://www.formula1.com/en/racing/2026/austria',
    lapsDistanceSeason: 2026,
  ),
  'silverstone': CircuitFacts(
    circuitId: 'silverstone',
    lengthKm: 5.891,
    laps: 52,
    raceDistanceKm: 306.198,
    officialUrl: 'https://www.formula1.com/en/racing/2026/great-britain',
    lapsDistanceSeason: 2026,
  ),
  'spa': CircuitFacts(
    circuitId: 'spa',
    lengthKm: 7.004,
    laps: 44,
    raceDistanceKm: 308.054,
    officialUrl: 'https://www.formula1.com/en/racing/2026/belgium',
    lapsDistanceSeason: 2026,
  ),
  'hungaroring': CircuitFacts(
    circuitId: 'hungaroring',
    lengthKm: 4.381,
    laps: 70,
    raceDistanceKm: 306.63,
    officialUrl: 'https://www.formula1.com/en/racing/2026/hungary',
    lapsDistanceSeason: 2026,
  ),
  'zandvoort': CircuitFacts(
    circuitId: 'zandvoort',
    lengthKm: 4.259,
    laps: 72,
    raceDistanceKm: 306.592,
    officialUrl: 'https://www.formula1.com/en/racing/2026/netherlands',
    lapsDistanceSeason: 2026,
  ),
  'monza': CircuitFacts(
    circuitId: 'monza',
    lengthKm: 5.793,
    laps: 53,
    raceDistanceKm: 306.72,
    officialUrl: 'https://www.formula1.com/en/racing/2026/italy',
    lapsDistanceSeason: 2026,
  ),
  'madring': CircuitFacts(
    circuitId: 'madring',
    lengthKm: 5.414,
    laps: 57,
    raceDistanceKm: 308.399,
    officialUrl: 'https://www.formula1.com/en/racing/2026/spain',
    lapsDistanceSeason: 2026,
  ),
  'baku': CircuitFacts(
    circuitId: 'baku',
    lengthKm: 6.003,
    laps: 51,
    raceDistanceKm: 306.042,
    officialUrl: 'https://www.formula1.com/en/racing/2026/azerbaijan',
    lapsDistanceSeason: 2026,
  ),
  'sepang': CircuitFacts(
    circuitId: 'sepang',
    lengthKm: 5.543,
    laps: 56,
    raceDistanceKm: 310.417,
    officialUrl: 'https://www.formula1.com/en/racing/2026/bahrain',
    lapsDistanceSeason: 2026,
  ),
  'bahrain': CircuitFacts(
    circuitId: 'bahrain',
    lengthKm: 5.412,
    laps: 57,
    raceDistanceKm: 308.238,
    officialUrl: 'https://www.formula1.com/en/racing/2027/bahrain',
    lapsDistanceSeason: 2025,
  ),
  'jeddah': CircuitFacts(
    circuitId: 'jeddah',
    lengthKm: 6.175,
    laps: 50,
    raceDistanceKm: 308.45,
    officialUrl: 'https://www.formula1.com/en/racing/2027/saudi-arabia',
    lapsDistanceSeason: 2025,
  ),
  'portimao': CircuitFacts(
    circuitId: 'portimao',
    lengthKm: 4.653,
    laps: 66,
    raceDistanceKm: 306.826,
    officialUrl: 'https://www.formula1.com/en/racing/2027/portugal',
    lapsDistanceSeason: 2021,
  ),
  'istanbul': CircuitFacts(
    circuitId: 'istanbul',
    lengthKm: 5.338,
    laps: 58,
    raceDistanceKm: 309.396,
    officialUrl: 'https://www.formula1.com/en/racing/2027/turkey',
    lapsDistanceSeason: 2021,
  ),
  'marina_bay': CircuitFacts(
    circuitId: 'marina_bay',
    lengthKm: 4.927,
    laps: 62,
    raceDistanceKm: 305.337,
    officialUrl: 'https://www.formula1.com/en/racing/2026/singapore',
    lapsDistanceSeason: 2026,
  ),
  'americas': CircuitFacts(
    circuitId: 'americas',
    lengthKm: 5.513,
    laps: 56,
    raceDistanceKm: 308.432,
    officialUrl: 'https://www.formula1.com/en/racing/2026/united-states',
    lapsDistanceSeason: 2026,
  ),
  'rodriguez': CircuitFacts(
    circuitId: 'rodriguez',
    lengthKm: 4.304,
    laps: 71,
    raceDistanceKm: 305.354,
    officialUrl: 'https://www.formula1.com/en/racing/2026/mexico',
    lapsDistanceSeason: 2026,
  ),
  'interlagos': CircuitFacts(
    circuitId: 'interlagos',
    lengthKm: 4.309,
    laps: 71,
    raceDistanceKm: 305.879,
    officialUrl: 'https://www.formula1.com/en/racing/2026/brazil',
    lapsDistanceSeason: 2026,
  ),
  'vegas': CircuitFacts(
    circuitId: 'vegas',
    lengthKm: 6.201,
    laps: 50,
    raceDistanceKm: 309.958,
    officialUrl: 'https://www.formula1.com/en/racing/2026/las-vegas',
    lapsDistanceSeason: 2026,
  ),
  'losail': CircuitFacts(
    circuitId: 'losail',
    lengthKm: 5.419,
    laps: 57,
    raceDistanceKm: 308.611,
    officialUrl: 'https://www.formula1.com/en/racing/2026/qatar',
    lapsDistanceSeason: 2026,
  ),
  'yas_marina': CircuitFacts(
    circuitId: 'yas_marina',
    lengthKm: 5.281,
    laps: 58,
    raceDistanceKm: 306.188,
    officialUrl: 'https://www.formula1.com/en/racing/2026/united-arab-emirates',
    lapsDistanceSeason: 2026,
  ),
};

/// The page of the official site of every race of the season of 2027.
///
/// The official site publishes a page per race per season, and the page of
/// the season of the race is the one the app links to. The season of 2027
/// races in twenty-four circuits, and the paths are the ones the calendar
/// page of 2027 uses.
const _officialUrlsBySeason = <String, Map<String, String>>{
  '2027': {
    'bahrain': 'https://www.formula1.com/en/racing/2027/bahrain',
    'jeddah': 'https://www.formula1.com/en/racing/2027/saudi-arabia',
    'albert_park': 'https://www.formula1.com/en/racing/2027/australia',
    'suzuka': 'https://www.formula1.com/en/racing/2027/japan',
    'shanghai': 'https://www.formula1.com/en/racing/2027/china',
    'miami': 'https://www.formula1.com/en/racing/2027/miami',
    'villeneuve': 'https://www.formula1.com/en/racing/2027/canada',
    'monaco': 'https://www.formula1.com/en/racing/2027/monaco',
    'portimao': 'https://www.formula1.com/en/racing/2027/portugal',
    'silverstone': 'https://www.formula1.com/en/racing/2027/great-britain',
    'red_bull_ring': 'https://www.formula1.com/en/racing/2027/austria',
    'spa': 'https://www.formula1.com/en/racing/2027/belgium',
    'hungaroring': 'https://www.formula1.com/en/racing/2027/hungary',
    'monza': 'https://www.formula1.com/en/racing/2027/italy',
    'madring': 'https://www.formula1.com/en/racing/2027/spain',
    'baku': 'https://www.formula1.com/en/racing/2027/azerbaijan',
    'istanbul': 'https://www.formula1.com/en/racing/2027/turkey',
    'marina_bay': 'https://www.formula1.com/en/racing/2027/singapore',
    'americas': 'https://www.formula1.com/en/racing/2027/united-states',
    'rodriguez': 'https://www.formula1.com/en/racing/2027/mexico',
    'interlagos': 'https://www.formula1.com/en/racing/2027/brazil',
    'vegas': 'https://www.formula1.com/en/racing/2027/las-vegas',
    'losail': 'https://www.formula1.com/en/racing/2027/qatar',
    'yas_marina': 'https://www.formula1.com/en/racing/2027/united-arab-emirates',
  },
};

/// Human-reviewed circuit names keyed by the official English full name.
String circuitChineseName(String circuitName) =>
    _circuitChineseNames[circuitName] ?? '';

const _circuitChineseNames = <String, String>{
  'Albert Park Circuit': '阿尔伯特公园赛道',
  'Autodromo Internazionale Enzo e Dino Ferrari': '伊莫拉赛道',
  'Autodromo Nazionale Monza': '蒙扎国家赛车场',
  'Autódromo Hermanos Rodríguez': '罗德里格斯兄弟赛道',
  'Autódromo José Carlos Pace': '英特拉格斯赛道',
  'Bahrain International Circuit': '巴林国际赛道',
  'Baku City Circuit': '巴库城市赛道',
  'Circuit Gilles Villeneuve': '吉尔·维伦纽夫赛道',
  'Circuit Zandvoort': '赞德沃特赛道',
  'Circuit de Barcelona-Catalunya': '巴塞罗那-加泰罗尼亚赛道',
  'Circuit de Monaco': '摩纳哥赛道',
  'Circuit de Spa-Francorchamps': '斯帕-弗朗科尔尚赛道',
  'Circuit of the Americas': '美洲赛道',
  'Circuito de Madring': '马德里赛道',
  'Hungaroring': '亨格罗宁赛道',
  'Istanbul Park': '伊斯坦布尔公园赛道',
  'Jeddah Corniche Circuit': '吉达滨海赛道',
  'Las Vegas Street Circuit': '拉斯维加斯街道赛道',
  'Lusail International Circuit': '卢赛尔国际赛道',
  'Marina Bay Street Circuit': '滨海湾街道赛道',
  'Miami International Autodrome': '迈阿密国际赛道',
  'Portimão': '阿尔加维赛道',
  'Red Bull Ring': '红牛环赛道',
  'Sepang International Circuit': '雪邦国际赛道',
  'Shanghai International Circuit': '上海国际赛车场',
  'Silverstone Circuit': '银石赛道',
  'Suzuka Circuit': '铃鹿赛道',
  'Yas Marina Circuit': '亚斯码头赛道',
};
