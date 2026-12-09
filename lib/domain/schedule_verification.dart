import '../domain/race.dart';
import '../domain/race_clock.dart';
import '../domain/source_agreement.dart';

/// A race weekend that two sources reported.
///
/// The schedule is published only when the sources agree on it. A weekend
/// that only one source reports is not published, because a single source can
/// be wrong and the user would have no way to tell.
class VerifiedRace {
  const VerifiedRace({
    required this.race,
    required this.agreement,
    required this.reportedBy,
    required this.disputedBy,
  });

  /// The race the sources reported.
  final Race race;

  /// How the sources agree about this race.
  final SourceAgreement agreement;

  /// The names of the sources that reported this race.
  final List<String> reportedBy;

  /// The names of the sources whose value differs from the shown one.
  final List<String> disputedBy;

  /// True when the sources agreed on this race.
  bool get isVerified => agreement == SourceAgreement.agreed;

  /// True when the sources reported different values.
  bool get isDisputed => agreement == SourceAgreement.disputed;
}

/// A season whose races were reported by more than one source.
class VerifiedSeason {
  const VerifiedSeason({
    required this.season,
    required this.races,
    required this.withheldRounds,
    this.soleSource,
    this.sourceNames = const [],
  });

  /// The season the races belong to.
  final String season;

  /// The races the sources reported.
  final List<VerifiedRace> races;

  /// The rounds that only one source reported.
  ///
  /// These races are not published, because only one source knows them. The
  /// application keeps the list so it can tell the user why a race of the
  /// season is missing.
  final List<int> withheldRounds;

  /// The name of the only source that reported this season.
  ///
  /// The season is published even though only one source knows it, because
  /// the other source has not published the season at all. The application
  /// says so, so the user knows the schedule is not cross-checked yet.
  final String? soleSource;

  /// The names of the sources that were compared for this season.
  ///
  /// The names are kept so the page can tell the user how many sources
  /// confirmed the schedule.
  final List<String> sourceNames;

  /// True when only one source reported the whole season.
  bool get isSingleSourceSeason => soleSource != null;

  /// The races the sources agreed on, or the authoritative value of a race
  /// the sources disputed.
  ///
  /// A race that only one source reported is left out, unless the whole
  /// season was reported by one source only.
  List<Race> get published => [
    for (final item in races)
      if (item.agreement != SourceAgreement.single || isSingleSourceSeason)
        item.race,
  ];

  /// The names of the sources that reported this season.
  List<String> get sources => sourceNames;

  /// The rounds whose sources reported different values.
  List<int> get disputedRounds => [
    for (final item in races)
      if (item.isDisputed) item.race.round,
  ];
}

/// Compares the schedules of several sources and keeps what they confirm.
class ScheduleVerifier {
  const ScheduleVerifier._();

  /// Two instants of the same session are the same when they are within
  /// this distance of each other.
  ///
  /// The sources publish the start to the minute, so a difference of more
  /// than one minute is a real difference.
  static const tolerance = Duration(minutes: 1);

  /// Verifies the races of [season].
  ///
  /// [sources] maps the name of a source to the races it reported. The
  /// races of one source are matched by their round, so two sources can
  /// report the same weekend in a different order.
  ///
  /// [authoritative] names the source whose value wins when the sources
  /// disagree about a race. The official site is the authority on the
  /// schedule of a season, so it is normally the one to name.
  ///
  /// Two sources that report the same weekend must agree on the start of
  /// the race and on the starts of the sessions they both publish. A source
  /// that publishes only the days of a weekend does not contradict a source
  /// that publishes the times.
  static VerifiedSeason verify({
    required String season,
    required Map<String, List<Race>> sources,
    String? authoritative,
  }) {
    final bySource = <String, Map<int, Race>>{
      for (final entry in sources.entries)
        entry.key: {for (final race in entry.value) race.round: race},
    };
    final rounds = <int>{};
    for (final races in bySource.values) {
      rounds.addAll(races.keys);
    }
    final sorted = rounds.toList()..sort();
    final verified = <VerifiedRace>[];
    final withheld = <int>[];
    for (final round in sorted) {
      final reported = <String, Race?>{
        for (final entry in bySource.entries) entry.key: entry.value[round],
      };
      final checked = CrossChecked<Race>.of(
        reported,
        authoritative: authoritative,
        equal: _sameRace,
      );
      final race = checked.value;
      if (race == null) continue;
      if (checked.isSingleSourced) {
        withheld.add(round);
        continue;
      }
      verified.add(
        VerifiedRace(
          race: race,
          agreement: checked.agreement,
          reportedBy: checked.reportedBy,
          disputedBy: checked.disputedBy,
        ),
      );
    }
    return VerifiedSeason(
      season: season,
      races: List.unmodifiable(verified),
      withheldRounds: List.unmodifiable(withheld),
      sourceNames: List.unmodifiable(sources.keys),
    );
  }

  /// True when two sources report the same race.
  ///
  /// The comparison only uses the facts both sources publish. A source that
  /// publishes the days of a weekend does not contradict a source that
  /// publishes the times of the sessions.
  static bool _sameRace(Race a, Race b) {
    if (!_sameWeekend(a, b)) return false;
    final other = <String, RaceSession>{
      for (final session in b.sessions) session.sessionKey: session,
    };
    for (final session in a.sessions) {
      final match = other[session.sessionKey];
      if (match == null) continue;
      final left = session.utcStartMillis;
      final right = match.utcStartMillis;
      if (left == null || right == null) continue;
      if ((left - right).abs() > tolerance.inMilliseconds) return false;
    }
    return true;
  }

  /// True when the weekend of one source contains the race day of the other.
  ///
  /// The official calendar states the days of a weekend, so the race day of
  /// the other source must fall into that range. When neither source states
  /// a weekend there is nothing to contradict.
  static bool _sameWeekend(Race a, Race b) {
    final range = _weekendRange(a) ?? _weekendRange(b);
    if (range == null) return true;
    final day = _raceDay(a) ?? _raceDay(b);
    if (day == null) return true;
    return !day.isBefore(range.$1) && !day.isAfter(range.$2);
  }

  /// The days of the weekend, when the source states them.
  static (DateTime, DateTime)? _weekendRange(Race race) {
    final start = race.weekendStart;
    final end = race.weekendEnd;
    if (start == null || end == null) return null;
    return (start, end);
  }

  /// The day of the race in the time zone of its circuit.
  ///
  /// The weekend of the official site is a range of days without a zone, so
  /// the race day is compared in the local time of the circuit. When the zone
  /// is unknown the day of the instant in UTC is used, because the range is
  /// three days wide and the day itself does not change the verdict.
  static DateTime? _raceDay(Race race) {
    final start = race.start;
    if (start == null) return null;
    final local = circuitLocalTime(start, race.tzName);
    if (local == null) {
      final utc = start.toUtc();
      return DateTime.utc(utc.year, utc.month, utc.day);
    }
    return DateTime.utc(local.year, local.month, local.day);
  }
}