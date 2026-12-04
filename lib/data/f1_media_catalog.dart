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

  static String? teamCarImage(String constructorId, {int width = 1200}) {
    final team = _teams[constructorId];
    if (team == null) return null;
    return 'https://media.formula1.com/image/upload/c_fit,w_$width/q_auto/'
        'd_common:f1:2026:fallback:car:2026fallbackcarright.webp/'
        'v1740000001/common/f1/2026/$team/2026${team}carright.webp';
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
  'norris': ('mclaren', 'lannor01'),
  'piastri': ('mclaren', 'oscpia01'),
  'antonelli': ('mercedes', 'andant01'),
  'russell': ('mercedes', 'georus01'),
  'arvid_lindblad': ('racingbulls', 'arvlin01'),
  'lawson': ('racingbulls', 'lialaw01'),
  'hadjar': ('redbullracing', 'isahad01'),
  'max_verstappen': ('redbullracing', 'maxver01'),
  'albon': ('williams', 'alealb01'),
  'sainz': ('williams', 'carsai01'),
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
