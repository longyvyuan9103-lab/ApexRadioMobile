import '../domain/race.dart';
import '../domain/schedule_verification.dart';
import '../domain/source_agreement.dart';
import 'f1official/f1_official_parser.dart';
import 'f1official/f1_official_race_repository.dart';
import 'f1official/official_circuit_map.dart';
import 'jolpica/jolpica_race_repository.dart';
import 'race_repository.dart';
import 'schedule_source.dart';

/// The schedule of a season, read from more than one source.
///
/// The application does not trust a single source. The racing data service
/// carries the session times, and the official Formula 1 site is the second
/// opinion on the schedule of the season.
///
/// The two sources are compared race by race. A race that only one source
/// reports is not published, because a single source can be wrong and the
/// user would have no way to tell. A race the sources disagree about is
/// published with the value of the source that carries the times, and the
/// round is marked as disputed, so the difference is never hidden.
class MultiSourceRaceRepository implements RaceRepository, ScheduleSource {
  MultiSourceRaceRepository({
    JolpicaRaceRepository? jolpica,
    F1OfficialRaceRepository? official,
  }) : _jolpica = jolpica ?? JolpicaRaceRepository(),
       _official = official ?? F1OfficialRaceRepository();

  /// The name of the racing data service in the cross-check.
  static const jolpicaSource = 'Jolpica F1';

  final JolpicaRaceRepository _jolpica;
  final F1OfficialRaceRepository _official;

  @override
  Future<SeasonData> fetchCurrentSeason() => _jolpica.fetchCurrentSeason();

  /// Cross-checks the season of [data] against the official calendar.
  ///
  /// The official calendar page states the days of every weekend, so the
  /// check confirms that both sources put the race on the same days. The
  /// session times of the racing data service are kept, because the official
  /// calendar page does not publish them.
  ///
  /// When the second source cannot be read, the season is published with the
  /// data of the first source and the application says that the season was
  /// not cross-checked. A schedule that only one source wide is still
  /// better than no schedule at all.
  @override
  Future<VerifiedSeason> verifySeason(SeasonData data) async {
    final year = int.tryParse(data.season);
    if (year == null) {
      return _sole(data.season, data.races, jolpicaSource);
    }
    List<Race> official;
    try {
      official = await _official.calendarRaces(year);
    } on Object {
      return _sole(data.season, data.races, jolpicaSource);
    }
    if (official.isEmpty) {
      return _sole(data.season, data.races, jolpicaSource);
    }
    return ScheduleVerifier.verify(
      season: data.season,
      sources: {
        jolpicaSource: data.races,
        F1OfficialRaceRepository.sourceName: official,
      },
      authoritative: jolpicaSource,
    );
  }

  /// The verified schedule of the season [season].
  ///
  /// The racing data service publishes the season of the next year later
  /// than the official site, so the official site is the only source for a
  /// while. The season is published then, with the name of the source, so
  /// the user knows it is not cross-checked yet.
  @override
  Future<VerifiedSeason> fetchSeason(int season) async {
    final List<Race> official;
    try {
      official = await _official.calendarRaces(season);
    } on Object {
      return VerifiedSeason(
        season: '$season',
        races: const [],
        withheldRounds: const [],
      );
    }
    List<Race> jolpica = const [];
    try {
      final data = await _jolpica.fetchSeason(season);
      jolpica = data.races;
    } on Object {
      // The racing data service does not know the season yet.
    }
    if (jolpica.isEmpty) {
      return VerifiedSeason(
        season: '$season',
        races: [
          for (final race in official)
            VerifiedRace(
              race: race,
              agreement: SourceAgreement.single,
              reportedBy: const [F1OfficialRaceRepository.sourceName],
              disputedBy: const [],
            ),
        ],
        withheldRounds: const [],
        soleSource: F1OfficialRaceRepository.sourceName,
      );
    }
    return ScheduleVerifier.verify(
      season: '$season',
      sources: {
        jolpicaSource: jolpica,
        F1OfficialRaceRepository.sourceName: official,
      },
      authoritative: F1OfficialRaceRepository.sourceName,
    );
  }

  /// The sessions of the race weekend [round] of [season].
  ///
  /// The official site publishes the sessions of every weekend on the page
  /// of that weekend, so a weekend is read when it is needed and then kept.
  /// The season must be read before, because the page of a weekend is named
  /// after the race.
  @override
  Future<List<RaceSession>> fetchSessions(int season, int round) async {
    final calendar = await _official.calendar(season);
    OfficialRaceStub? stub;
    for (final candidate in calendar.races) {
      if (candidate.round == round) {
        stub = candidate;
        break;
      }
    }
    if (stub == null) return const [];
    final sessions = await _official.sessions(season, stub.slug);
    final zone = officialTimeZone(stub.slug);
    return [
      for (final session in sessions)
        RaceSession(
          sessionKey: session.key,
          name: session.name,
          start: session.start,
          end: session.end,
          hasExplicitTime: true,
          hasExplicitEnd: session.end != null,
          dateText: session.start.toIso8601String().substring(0, 10),
          tzName: zone,
        ),
    ];
  }

  /// A season that only one source reported.
  VerifiedSeason _sole(String season, List<Race> races, String source) {
    return VerifiedSeason(
      season: season,
      races: [
        for (final race in races)
          VerifiedRace(
            race: race,
            agreement: SourceAgreement.single,
            reportedBy: [source],
            disputedBy: const [],
          ),
      ],
      withheldRounds: const [],
      soleSource: source,
    );
  }

  @override
  void dispose() {
    _jolpica.dispose();
    _official.dispose();
  }
}