import 'package:material_ui/material_ui.dart';

/// Formula 1 team colours used as restrained row accents in result tables.
/// Unknown historical teams receive a stable fallback colour derived from the
/// official constructor ID or name; they are never assigned to another team.
Color teamColorFor({
  required String constructorId,
  String teamName = '',
  Color fallback = const Color(0xFF607D8B),
}) {
  final normalized = constructorId
      .toLowerCase()
      .replaceAll('-', '_')
      .replaceAll(' ', '_');
  final direct = _teamColors[normalized];
  if (direct != null) return direct;

  final name = teamName.toLowerCase();
  for (final entry in _teamNameHints.entries) {
    if (name.contains(entry.key)) return _teamColors[entry.value]!;
  }
  if (normalized.isEmpty && name.isEmpty) return fallback;

  final seed = normalized.isEmpty ? name : normalized;
  var hash = 0;
  for (final codeUnit in seed.codeUnits) {
    hash = (hash * 31 + codeUnit) & 0x7FFFFFFF;
  }
  return HSLColor.fromAHSL(1, (hash % 360).toDouble(), 0.55, 0.56).toColor();
}

const _teamColors = <String, Color>{
  'mercedes': Color(0xFF27F4D2),
  'ferrari': Color(0xFFE8002D),
  'scuderia_ferrari': Color(0xFFE8002D),
  'red_bull': Color(0xFF3671C6),
  'red_bull_racing': Color(0xFF3671C6),
  'mclaren': Color(0xFFFF8000),
  'mclaren_racing': Color(0xFFFF8000),
  'rb': Color(0xFF6692FF),
  'racing_bulls': Color(0xFF6692FF),
  'alpine': Color(0xFFFF87BC),
  'haas': Color(0xFFB6BABD),
  'haas_f1_team': Color(0xFFB6BABD),
  'audi': Color(0xFF52E252),
  'kick_sauber': Color(0xFF52E252),
  'sauber': Color(0xFF52E252),
  'alfa_romeo': Color(0xFFC92D4B),
  'williams': Color(0xFF64C4FF),
  'aston_martin': Color(0xFF229971),
  'cadillac': Color(0xFFD4D4D4),
  'renault': Color(0xFFFFD800),
  'racing_point': Color(0xFFF596C8),
  'alpha_tauri': Color(0xFF4C5C71),
  'toro_rosso': Color(0xFF469BFF),
  'lotus': Color(0xFF145A32),
  'tyrrell': Color(0xFF1E5AA8),
  'brawn': Color(0xFFB8F34A),
  'toyota': Color(0xFFD71920),
};

const _teamNameHints = <String, String>{
  'mercedes': 'mercedes',
  'ferrari': 'ferrari',
  'red bull': 'red_bull',
  'mclaren': 'mclaren',
  'racing bulls': 'racing_bulls',
  'alpine': 'alpine',
  'haas': 'haas',
  'audi': 'audi',
  'sauber': 'kick_sauber',
  'williams': 'williams',
  'aston martin': 'aston_martin',
  'cadillac': 'cadillac',
};
