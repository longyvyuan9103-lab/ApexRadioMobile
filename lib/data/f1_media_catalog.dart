/// Formula 1 website image and profile mappings verified on 2026-12-02.
///
/// These are remote references, not bundled or relicensed images. Image and
/// page content belongs to its respective owner; availability can change.
abstract final class F1MediaCatalog {
  static const sourcePage = 'https://www.formula1.com/en/drivers';
  static const teamsSourcePage = 'https://www.formula1.com/en/teams';

  static String? driverImage(String driverId) {
    final entry = _drivers[driverId];
    if (entry == null) return null;
    final (team, code) = entry;
    return 'https://media.formula1.com/image/upload/c_fit,w_360/q_auto/'
        'd_common:f1:2026:fallback:driver:2026fallbackdriverright.webp/'
        'v1740000001/common/f1/2026/$team/$code/'
        '2026$team${code}right.webp';
  }

  static String? driverIdForCode(String driverCode) {
    return _driverIdsByCode[driverCode.trim().toUpperCase()];
  }

  /// Returns a season-and-team-specific Formula 1 headshot only for the
  /// combinations verified against the official CDN. Unknown historical
  /// drivers intentionally return null so the UI can show a team-coloured
  /// abbreviation instead of a wrong or unrelated photograph.
  static String? driverImageForResult({
    required String season,
    required String driverCode,
    required String constructorId,
  }) {
    final year = int.tryParse(season);
    final code = driverCode.trim().toUpperCase();
    if (year == null || code.isEmpty) return null;
    if (year == 2024 && code == 'DOO' && constructorId == 'alpine') {
      return 'https://media.formula1.com/image/upload/c_fit,w_360/q_auto/'
          'd_common:f1:2026:fallback:driver:2026fallbackdriverright.webp/'
          'v1740000001/common/f1/2025/alpine/jacdoo01/'
          '2025alpinejacdoo01right.webp';
    }
    final verifiedCodes = _verifiedPortraitCodes[year];
    if (verifiedCodes != null && verifiedCodes.contains(code)) {
      final internalCode = _driverMediaCodes[code];
      final teamPath = _mediaTeamPath(constructorId, year);
      if (internalCode != null && teamPath != null) {
        return 'https://media.formula1.com/image/upload/c_fit,w_360/q_auto/'
            'd_common:f1:2026:fallback:driver:2026fallbackdriverright.webp/'
            'v1740000001/common/f1/$year/$teamPath/$internalCode/'
            '$year$teamPath${internalCode}right.webp';
      }
    }
    if (year == 2026) {
      final driverId = driverIdForCode(code);
      return driverId == null ? null : driverImage(driverId);
    }
    return null;
  }

  /// Two distinct official portrait angles. List/detail rendering uses a
  /// smaller server-side variant; fullscreen viewing can request more detail.
  static List<String> driverGallery(
    String driverId, {
    bool fullResolution = false,
  }) {
    final entry = _drivers[driverId];
    if (entry == null) return const [];
    final (team, code) = entry;
    final width = fullResolution ? 1600 : 720;
    return [
      for (final side in ['right', 'left'])
        'https://media.formula1.com/image/upload/c_fit,w_$width/q_auto/'
            'd_common:f1:2026:fallback:driver:2026fallbackdriver$side.webp/'
            'v1740000001/common/f1/2026/$team/$code/'
            '2026$team$code$side.webp',
    ];
  }

  static String? driverProfile(String driverId) {
    final slug = _driverProfiles[driverId];
    return slug == null ? null : 'https://www.formula1.com/en/drivers/$slug';
  }

  static Map<String, String> get driverNameEntries => _driverNames;

  static String? driverIdForName(String name) {
    final normalized = _normalize(name);
    for (final entry in _driverNames.entries) {
      if (_normalize(entry.value) == normalized) return entry.key;
    }
    return null;
  }

  static String? constructorIdForName(String? name) {
    if (name == null) return null;
    final normalized = _normalize(name);
    for (final entry in _openF1TeamNames.entries) {
      if (_normalize(entry.key) == normalized) return entry.value;
    }
    return null;
  }

  static String _normalize(String value) =>
      value.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '');

  static String? _mediaTeamPath(String constructorId, int year) {
    final normalized = constructorId
        .toLowerCase()
        .replaceAll('-', '_')
        .replaceAll(' ', '_');
    if (normalized == 'rb' || normalized == 'racing_bulls') {
      return year <= 2024 ? 'rb' : 'racingbulls';
    }
    if (normalized == 'haas' && year >= 2026) return 'haasf1team';
    return _constructorMediaPaths[normalized];
  }

  static String? teamCarImage(String constructorId, {int width = 1200}) {
    final images = teamCarGallery(constructorId, width: width);
    return images.firstOrNull;
  }

  /// Two official car angles published by Formula 1 for the current season.
  static List<String> teamCarGallery(String constructorId, {int width = 1200}) {
    final team = _teams[constructorId];
    if (team == null) return const [];
    return [
      for (final side in ['right', 'left'])
        'https://media.formula1.com/image/upload/c_fit,w_$width/q_auto/'
            'd_common:f1:2026:fallback:car:2026fallbackcar$side.webp/'
            'v1740000001/common/f1/2026/$team/2026${team}car$side.webp',
    ];
  }

  static String? teamProfile(String constructorId) {
    final slug = _teamProfiles[constructorId];
    return slug == null ? null : 'https://www.formula1.com/en/teams/$slug';
  }

  static String? teamFullName(String constructorId) {
    return _fullTeamNames[constructorId];
  }

  /// Formula 1 team profile pages, "Full Team Name", checked 2026-12-03.
  static const _fullTeamNames = <String, String>{
    'mercedes': 'Mercedes-AMG PETRONAS Formula One Team',
    'ferrari': 'Scuderia Ferrari HP',
    'red_bull': 'Oracle Red Bull Racing',
    'mclaren': 'McLaren Mastercard F1 Team',
    'rb': 'Visa Cash App Racing Bulls Formula One Team',
    'alpine': 'BWT Alpine Formula One Team',
    'haas': 'TGR Haas F1 Team',
    'audi': 'Audi Revolut F1 Team',
    'williams': 'Atlassian Williams F1 Team',
    'aston_martin': 'Aston Martin Aramco Formula One Team',
    'cadillac': 'Cadillac Formula 1 Team',
  };
}

const _drivers = <String, (String, String)>{
  'colapinto': ('alpine', 'fracol01'),
  'gasly': ('alpine', 'piegas01'),
  'alonso': ('astonmartin', 'feralo01'),
  'stroll': ('astonmartin', 'lanstr01'),
  'bortoleto': ('audi', 'gabbor01'),
  'hulkenberg': ('audi', 'nichul01'),
  'perez': ('cadillac', 'serper01'),
  'bottas': ('cadillac', 'valbot01'),
  'leclerc': ('ferrari', 'chalec01'),
  'hamilton': ('ferrari', 'lewham01'),
  'bearman': ('haasf1team', 'olibea01'),
  'rafael_camara': ('haasf1team', 'rafcam01'),
  'ocon': ('haasf1team', 'estoco01'),
  'ryo_hirakawa': ('haasf1team', 'ryohir01'),
  'norris': ('mclaren', 'lannor01'),
  'piastri': ('mclaren', 'oscpia01'),
  'antonelli': ('mercedes', 'andant01'),
  'russell': ('mercedes', 'georus01'),
  'arvid_lindblad': ('racingbulls', 'arvlin01'),
  'lawson': ('racingbulls', 'lialaw01'),
  'tsunoda': ('racingbulls', 'yuktsu01'),
  'hadjar': ('redbullracing', 'isahad01'),
  'max_verstappen': ('redbullracing', 'maxver01'),
  'albon': ('williams', 'alealb01'),
  'sainz': ('williams', 'carsai01'),
};

const _driverIdsByCode = <String, String>{
  'COL': 'colapinto',
  'GAS': 'gasly',
  'ALO': 'alonso',
  'STR': 'stroll',
  'BOR': 'bortoleto',
  'HUL': 'hulkenberg',
  'PER': 'perez',
  'BOT': 'bottas',
  'LEC': 'leclerc',
  'HAM': 'hamilton',
  'BEA': 'bearman',
  'CAM': 'rafael_camara',
  'OCO': 'ocon',
  'HIR': 'ryo_hirakawa',
  'TSU': 'tsunoda',
  'NOR': 'norris',
  'PIA': 'piastri',
  'ANT': 'antonelli',
  'RUS': 'russell',
  'LIN': 'arvid_lindblad',
  'LAW': 'lawson',
  'HAD': 'hadjar',
  'VER': 'max_verstappen',
  'ALB': 'albon',
  'SAI': 'sainz',
};

const _driverMediaCodes = <String, String>{
  'COL': 'fracol01',
  'GAS': 'piegas01',
  'ALO': 'feralo01',
  'STR': 'lanstr01',
  'BOR': 'gabbor01',
  'HUL': 'nichul01',
  'PER': 'serper01',
  'BOT': 'valbot01',
  'LEC': 'chalec01',
  'HAM': 'lewham01',
  'BEA': 'olibea01',
  'CAM': 'rafcam01',
  'NOR': 'lannor01',
  'PIA': 'oscpia01',
  'ANT': 'andant01',
  'RUS': 'georus01',
  'LIN': 'arvlin01',
  'LAW': 'lialaw01',
  'HAD': 'isahad01',
  'VER': 'maxver01',
  'ALB': 'alealb01',
  'SAI': 'carsai01',
  'ZHO': 'guazho01',
  'TSU': 'yuktsu01',
  'MAG': 'kevmag01',
  'OCO': 'estoco01',
  'DOO': 'jacdoo01',
  'HIR': 'ryohir01',
};

const _constructorMediaPaths = <String, String>{
  'mercedes': 'mercedes',
  'ferrari': 'ferrari',
  'red_bull': 'redbullracing',
  'mclaren': 'mclaren',
  'racing_bulls': 'racingbulls',
  'alpine': 'alpine',
  'haas': 'haas',
  'haas_f1_team': 'haasf1team',
  'audi': 'audi',
  'kick_sauber': 'kicksauber',
  'williams': 'williams',
  'aston_martin': 'astonmartin',
  'cadillac': 'cadillac',
};

const _verifiedPortraitCodes = <int, Set<String>>{
  2024: {
    'NOR',
    'PIA',
    'SAI',
    'VER',
    'GAS',
    'RUS',
    'ALO',
    'BOT',
    'PER',
    'STR',
    'LEC',
    'ALB',
    'ZHO',
    'HAM',
    'COL',
    'HUL',
    'LAW',
    'TSU',
    'MAG',
  },
  2025: {
    'ALO',
    'STR',
    'LEC',
    'HAM',
    'OCO',
    'BEA',
    'BOR',
    'HUL',
    'NOR',
    'PIA',
    'RUS',
    'ANT',
    'HAD',
    'LAW',
    'TSU',
    'VER',
    'ALB',
    'SAI',
    'DOO',
    'COL',
  },
  2026: {
    'COL',
    'GAS',
    'ALO',
    'STR',
    'BOR',
    'HUL',
    'BOT',
    'PER',
    'HAM',
    'LEC',
    'BEA',
    'CAM',
    'OCO',
    'HIR',
    'NOR',
    'PIA',
    'ANT',
    'RUS',
    'LAW',
    'LIN',
    'TSU',
    'HAD',
    'VER',
    'ALB',
    'SAI',
  },
};

const _driverProfiles = <String, String>{
  'russell': 'george-russell',
  'antonelli': 'kimi-antonelli',
  'leclerc': 'charles-leclerc',
  'hamilton': 'lewis-hamilton',
  'max_verstappen': 'max-verstappen',
  'hadjar': 'isack-hadjar',
  'norris': 'lando-norris',
  'piastri': 'oscar-piastri',
  'lawson': 'liam-lawson',
  'arvid_lindblad': 'arvid-lindblad',
  'gasly': 'pierre-gasly',
  'colapinto': 'franco-colapinto',
  'bearman': 'oliver-bearman',
  'rafael_camara': 'rafael-camara',
  'ocon': 'esteban-ocon',
  'ryo_hirakawa': 'ryo-hirakawa',
  'tsunoda': 'yuki-tsunoda',
  'hulkenberg': 'nico-hulkenberg',
  'bortoleto': 'gabriel-bortoleto',
  'sainz': 'carlos-sainz',
  'alonso': 'fernando-alonso',
  'albon': 'alexander-albon',
  'stroll': 'lance-stroll',
  'bottas': 'valtteri-bottas',
  'perez': 'sergio-perez',
};

const _teams = <String, String>{
  'alpine': 'alpine',
  'aston_martin': 'astonmartin',
  'audi': 'audi',
  'cadillac': 'cadillac',
  'ferrari': 'ferrari',
  'haas': 'haasf1team',
  'mclaren': 'mclaren',
  'mercedes': 'mercedes',
  'rb': 'racingbulls',
  'red_bull': 'redbullracing',
  'williams': 'williams',
};

const _driverNames = <String, String>{
  'colapinto': 'Franco Colapinto',
  'gasly': 'Pierre Gasly',
  'alonso': 'Fernando Alonso',
  'stroll': 'Lance Stroll',
  'bortoleto': 'Gabriel Bortoleto',
  'hulkenberg': 'Nico Hulkenberg',
  'perez': 'Sergio Perez',
  'bottas': 'Valtteri Bottas',
  'leclerc': 'Charles Leclerc',
  'hamilton': 'Lewis Hamilton',
  'bearman': 'Oliver Bearman',
  'rafael_camara': 'Rafael Camara',
  'ocon': 'Esteban Ocon',
  'ryo_hirakawa': 'Ryo Hirakawa',
  'tsunoda': 'Yuki Tsunoda',
  'norris': 'Lando Norris',
  'piastri': 'Oscar Piastri',
  'antonelli': 'Andrea Kimi Antonelli',
  'russell': 'George Russell',
  'arvid_lindblad': 'Arvid Lindblad',
  'lawson': 'Liam Lawson',
  'hadjar': 'Isack Hadjar',
  'max_verstappen': 'Max Verstappen',
  'albon': 'Alexander Albon',
  'sainz': 'Carlos Sainz',
};

const _openF1TeamNames = <String, String>{
  'Mercedes': 'mercedes',
  'Ferrari': 'ferrari',
  'Red Bull Racing': 'red_bull',
  'McLaren': 'mclaren',
  'Racing Bulls': 'rb',
  'Alpine': 'alpine',
  'Haas F1 Team': 'haas',
  'Audi': 'audi',
  'Williams': 'williams',
  'Aston Martin': 'aston_martin',
  'Cadillac': 'cadillac',
};

const _teamProfiles = <String, String>{
  'mercedes': 'mercedes',
  'ferrari': 'ferrari',
  'red_bull': 'red-bull-racing',
  'mclaren': 'mclaren',
  'rb': 'racing-bulls',
  'alpine': 'alpine',
  'haas': 'haas',
  'audi': 'audi',
  'williams': 'williams',
  'aston_martin': 'aston-martin',
  'cadillac': 'cadillac',
};
