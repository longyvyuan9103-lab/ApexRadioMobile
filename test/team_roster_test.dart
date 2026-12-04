import 'package:apex_radio/data/team_roster.dart';
import 'package:apex_radio/domain/race.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final data = SeasonData(
    season: '2026',
    races: const [],
    standings: const [
      DriverStanding(
        position: 1,
        name: 'Max Verstappen',
        driverId: 'max_verstappen',
        code: 'VER',
        team: 'Red Bull Racing',
        constructorId: 'red_bull',
        points: 300,
      ),
      DriverStanding(
        position: 2,
        name: 'Isack Hadjar',
        driverId: 'hadjar',
        code: 'HAD',
        team: 'Red Bull Racing',
        constructorId: 'red_bull',
        points: 200,
      ),
      DriverStanding(
        position: 3,
        name: 'Liam Lawson',
        driverId: 'lawson',
        code: 'LAW',
        team: 'Red Bull Racing',
        constructorId: 'red_bull',
        points: 100,
      ),
      DriverStanding(
        position: 4,
        name: 'Arvid Lindblad',
        driverId: 'arvid_lindblad',
        code: 'LIN',
        team: 'Racing Bulls',
        constructorId: 'rb',
        points: 80,
      ),
      DriverStanding(
        position: 5,
        name: 'Yuki Tsunoda',
        driverId: 'tsunoda',
        code: 'TSU',
        team: 'Racing Bulls',
        constructorId: 'rb',
        points: 60,
      ),
    ],
    fetchedAt: DateTime.utc(2026, 12, 3),
  );

  test('Red Bull keeps only its current two drivers in the present lineup', () {
    final roster = teamRosterFor(data, 'red_bull');

    expect(roster.currentDrivers.map((driver) => driver.driverId), [
      'max_verstappen',
      'hadjar',
    ]);
    expect(roster.otherSeasonEntries.map((driver) => driver.driverId), [
      'lawson',
    ]);
    expect(roster.noteFor('lawson'), contains('回到 Racing Bulls'));
  });

  test('Racing Bulls finds Lawson across all standings entries', () {
    final roster = teamRosterFor(data, 'rb');

    expect(roster.currentDrivers.map((driver) => driver.driverId), [
      'lawson',
      'arvid_lindblad',
    ]);
    expect(roster.otherSeasonEntries.map((driver) => driver.driverId), [
      'tsunoda',
    ]);
    expect(roster.noteFor('tsunoda'), contains('储备职责'));
  });

  test('unrelated drivers are not imported into a team history', () {
    final roster = teamRosterFor(data, 'red_bull');

    expect(
      roster.otherSeasonEntries.map((driver) => driver.driverId),
      isNot(contains('tsunoda')),
    );
  });
}
