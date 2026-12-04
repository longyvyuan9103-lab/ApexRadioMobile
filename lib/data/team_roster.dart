import '../domain/race.dart';

/// Separates the team's present race lineup from earlier season appearances.
///
/// Current lineups were checked against Formula 1's team pages on 2026-12-03.
/// A driver's latest standings constructor is not sufficient: Liam Lawson's
/// standings entry can still say Red Bull after he returned to Racing Bulls.
class TeamRoster {
  const TeamRoster({
    required this.currentDrivers,
    required this.otherSeasonEntries,
  });

  final List<DriverStanding> currentDrivers;
  final List<DriverStanding> otherSeasonEntries;

  String? noteFor(String driverId) => _appearanceNotes[driverId];
}

TeamRoster teamRosterFor(SeasonData data, String constructorId) {
  final currentIds = _currentLineups[constructorId] ?? const <String>[];
  final byId = <String, DriverStanding>{
    for (final driver in data.standings)
      if (driver.driverId.isNotEmpty) driver.driverId: driver,
  };
  return TeamRoster(
    currentDrivers: [for (final driverId in currentIds) ?byId[driverId]],
    otherSeasonEntries: [
      for (final driver in data.standings)
        if (driver.constructorId == constructorId &&
            !currentIds.contains(driver.driverId))
          driver,
    ],
  );
}

bool hasDocumentedLineupChange(String constructorId) =>
    constructorId == 'red_bull' || constructorId == 'rb';

const lineupChangeSourceUrl =
    'https://www.formula1.com/en/latest/article/'
    'hadjar-to-make-racing-return-with-red-bull-at-azerbaijan-gp.'
    '1ddPnUSDEze0V9MCiQ9d2U';

const _appearanceNotes = <String, String>{
  'lawson': 'Hadjar 伤缺期间临时代表红牛参赛；阿塞拜疆站起回到 Racing Bulls。',
  'tsunoda': '同期临时代表 Racing Bulls 参赛；Hadjar 复出后回到储备职责。',
};

const _currentLineups = <String, List<String>>{
  'mercedes': ['antonelli', 'russell'],
  'ferrari': ['leclerc', 'hamilton'],
  'red_bull': ['max_verstappen', 'hadjar'],
  'mclaren': ['norris', 'piastri'],
  'rb': ['lawson', 'arvid_lindblad'],
  'alpine': ['gasly', 'colapinto'],
  'haas': ['bearman', 'rafael_camara'],
  'audi': ['hulkenberg', 'bortoleto'],
  'williams': ['albon', 'sainz'],
  'aston_martin': ['alonso', 'stroll'],
  'cadillac': ['bottas', 'perez'],
};
