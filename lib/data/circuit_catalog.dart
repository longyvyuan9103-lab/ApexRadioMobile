class CircuitFacts {
  const CircuitFacts({
    required this.circuitId,
    required this.lengthKm,
    required this.laps,
    required this.raceDistanceKm,
    required this.officialUrl,
  });

  final String circuitId;
  final double lengthKm;
  final int laps;
  final double raceDistanceKm;
  final String officialUrl;

  String get outlineAsset => 'assets/circuits/$circuitId.json';
  String get lengthLabel => '${lengthKm.toStringAsFixed(3)} km';
  String get raceDistanceLabel => '${raceDistanceKm.toStringAsFixed(3)} km';
}

/// Current-season values read from each linked Formula 1 page on 2026-12-02.
/// Race distance is kept verbatim and is deliberately not length multiplied by laps.
CircuitFacts? circuitFactsFor(String circuitId) => _circuitFacts[circuitId];

const _circuitFacts = <String, CircuitFacts>{
  'albert_park': CircuitFacts(
    circuitId: 'albert_park',
    lengthKm: 5.278,
    laps: 58,
    raceDistanceKm: 306.124,
    officialUrl: 'https://www.formula1.com/en/racing/2026/australia',
  ),
  'shanghai': CircuitFacts(
    circuitId: 'shanghai',
    lengthKm: 5.451,
    laps: 56,
    raceDistanceKm: 305.066,
    officialUrl: 'https://www.formula1.com/en/racing/2026/china',
  ),
  'suzuka': CircuitFacts(
    circuitId: 'suzuka',
    lengthKm: 5.807,
    laps: 53,
    raceDistanceKm: 307.471,
    officialUrl: 'https://www.formula1.com/en/racing/2026/japan',
  ),
  'miami': CircuitFacts(
    circuitId: 'miami',
    lengthKm: 5.412,
    laps: 57,
    raceDistanceKm: 308.326,
    officialUrl: 'https://www.formula1.com/en/racing/2026/miami',
  ),
  'villeneuve': CircuitFacts(
    circuitId: 'villeneuve',
    lengthKm: 4.361,
    laps: 70,
    raceDistanceKm: 305.27,
    officialUrl: 'https://www.formula1.com/en/racing/2026/canada',
  ),
  'monaco': CircuitFacts(
    circuitId: 'monaco',
    lengthKm: 3.337,
    laps: 78,
    raceDistanceKm: 260.286,
    officialUrl: 'https://www.formula1.com/en/racing/2026/monaco',
  ),
  'catalunya': CircuitFacts(
    circuitId: 'catalunya',
    lengthKm: 4.657,
    laps: 66,
    raceDistanceKm: 307.236,
    officialUrl: 'https://www.formula1.com/en/racing/2026/barcelona-catalunya',
  ),
  'red_bull_ring': CircuitFacts(
    circuitId: 'red_bull_ring',
    lengthKm: 4.326,
    laps: 71,
    raceDistanceKm: 307.026,
    officialUrl: 'https://www.formula1.com/en/racing/2026/austria',
  ),
  'silverstone': CircuitFacts(
    circuitId: 'silverstone',
    lengthKm: 5.891,
    laps: 52,
    raceDistanceKm: 306.198,
    officialUrl: 'https://www.formula1.com/en/racing/2026/great-britain',
  ),
  'spa': CircuitFacts(
    circuitId: 'spa',
    lengthKm: 7.004,
    laps: 44,
    raceDistanceKm: 308.054,
    officialUrl: 'https://www.formula1.com/en/racing/2026/belgium',
  ),
  'hungaroring': CircuitFacts(
    circuitId: 'hungaroring',
    lengthKm: 4.381,
    laps: 70,
    raceDistanceKm: 306.63,
    officialUrl: 'https://www.formula1.com/en/racing/2026/hungary',
  ),
  'zandvoort': CircuitFacts(
    circuitId: 'zandvoort',
    lengthKm: 4.259,
    laps: 72,
    raceDistanceKm: 306.592,
    officialUrl: 'https://www.formula1.com/en/racing/2026/netherlands',
  ),
  'monza': CircuitFacts(
    circuitId: 'monza',
    lengthKm: 5.793,
    laps: 53,
    raceDistanceKm: 306.72,
    officialUrl: 'https://www.formula1.com/en/racing/2026/italy',
  ),
  'madring': CircuitFacts(
    circuitId: 'madring',
    lengthKm: 5.414,
    laps: 57,
    raceDistanceKm: 308.399,
    officialUrl: 'https://www.formula1.com/en/racing/2026/spain',
  ),
  'baku': CircuitFacts(
    circuitId: 'baku',
    lengthKm: 6.003,
    laps: 51,
    raceDistanceKm: 306.042,
    officialUrl: 'https://www.formula1.com/en/racing/2026/azerbaijan',
  ),
  'sepang': CircuitFacts(
    circuitId: 'sepang',
    lengthKm: 5.543,
    laps: 56,
    raceDistanceKm: 310.417,
    officialUrl: 'https://www.formula1.com/en/racing/2026/bahrain',
  ),
  'marina_bay': CircuitFacts(
    circuitId: 'marina_bay',
    lengthKm: 4.927,
    laps: 62,
    raceDistanceKm: 305.337,
    officialUrl: 'https://www.formula1.com/en/racing/2026/singapore',
  ),
  'americas': CircuitFacts(
    circuitId: 'americas',
    lengthKm: 5.513,
    laps: 56,
    raceDistanceKm: 308.432,
    officialUrl: 'https://www.formula1.com/en/racing/2026/united-states',
  ),
  'rodriguez': CircuitFacts(
    circuitId: 'rodriguez',
    lengthKm: 4.304,
    laps: 71,
    raceDistanceKm: 305.354,
    officialUrl: 'https://www.formula1.com/en/racing/2026/mexico',
  ),
  'interlagos': CircuitFacts(
    circuitId: 'interlagos',
    lengthKm: 4.309,
    laps: 71,
    raceDistanceKm: 305.879,
    officialUrl: 'https://www.formula1.com/en/racing/2026/brazil',
  ),
  'vegas': CircuitFacts(
    circuitId: 'vegas',
    lengthKm: 6.201,
    laps: 50,
    raceDistanceKm: 309.958,
    officialUrl: 'https://www.formula1.com/en/racing/2026/las-vegas',
  ),
  'losail': CircuitFacts(
    circuitId: 'losail',
    lengthKm: 5.419,
    laps: 57,
    raceDistanceKm: 308.611,
    officialUrl: 'https://www.formula1.com/en/racing/2026/qatar',
  ),
  'yas_marina': CircuitFacts(
    circuitId: 'yas_marina',
    lengthKm: 5.281,
    laps: 58,
    raceDistanceKm: 306.188,
    officialUrl: 'https://www.formula1.com/en/racing/2026/united-arab-emirates',
  ),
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
  'Jeddah Corniche Circuit': '吉达滨海赛道',
  'Las Vegas Street Circuit': '拉斯维加斯街道赛道',
  'Lusail International Circuit': '卢赛尔国际赛道',
  'Marina Bay Street Circuit': '滨海湾街道赛道',
  'Miami International Autodrome': '迈阿密国际赛道',
  'Red Bull Ring': '红牛环赛道',
  'Sepang International Circuit': '雪邦国际赛道',
  'Shanghai International Circuit': '上海国际赛车场',
  'Silverstone Circuit': '银石赛道',
  'Suzuka Circuit': '铃鹿赛道',
  'Yas Marina Circuit': '亚斯码头赛道',
};
