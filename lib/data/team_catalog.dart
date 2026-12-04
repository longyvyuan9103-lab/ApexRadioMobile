/// Human-reviewed Chinese display names. Unknown historical teams retain
/// their official English name rather than receiving a guessed translation.
String teamChineseName(String constructorId) {
  final normalized = constructorId.replaceAll('-', '_');
  return _teamChineseNames[normalized] ?? '';
}

const _teamChineseNames = <String, String>{
  'mercedes': '梅赛德斯',
  'ferrari': '法拉利',
  'red_bull': '红牛车队',
  'mclaren': '迈凯伦',
  'rb': 'Racing Bulls',
  'racing_bulls': 'Racing Bulls',
  'alpine': 'Alpine',
  'haas': '哈斯',
  'audi': '奥迪',
  'williams': '威廉姆斯',
  'aston_martin': '阿斯顿·马丁',
  'cadillac': '凯迪拉克',
  'alphatauri': 'AlphaTauri',
  'alpha_tauri': 'AlphaTauri',
  'alfa_romeo': '阿尔法·罗密欧',
  'renault': '雷诺',
  'racing_point': '赛点',
  'toro_rosso': '红牛二队',
  'kick_sauber': '索伯车队',
};
