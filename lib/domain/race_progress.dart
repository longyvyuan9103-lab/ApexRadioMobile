/// Progress of a season, a race weekend and its sessions.
///
/// The judgement is made with an explicit instant, never with
/// [Race.status]. The status of a race is derived from the round number of
/// the source, so it says nothing about whether a session has already
/// started. A session that has started is the only thing that can no longer
/// be reminded about, so the clock is the only reliable signal.
///
/// The session rule is identical to the one the calendar service applies
/// when it leaves started sessions out of a subscription: a session counts
/// as started when it has an explicit start that is not in the future. A
/// session without an explicit time never counts as started, so it stays in
/// the subscription range and the user is never told about a session that
/// the service would still subscribe.
///
/// A weekend without any session time is judged by the days the official
/// calendar publishes for it. The official calendar states the days of a
/// weekend but not the times of its sessions, and a weekend whose last day
/// has passed is over. The judgement is a calendar judgement and not an
/// instant judgement, so it is only used when no session carries a time.
library;

import 'race.dart';

/// How far one race weekend has progressed.
enum RaceProgressState {
  /// No session of the weekend has an explicit time yet.
  ///
  /// The source published only the calendar date. The weekend is neither
  /// started nor finished and it does not take part in the counts.
  undated,

  /// None of the sessions with an explicit time has started.
  upcoming,

  /// Some of the sessions with an explicit time have started.
  started,

  /// Every session with an explicit time has started.
  completed,
}

/// The progress of one race weekend.
class RaceProgress {
  const RaceProgress({
    required this.race,
    required this.state,
    required this.timedSessionCount,
    required this.startedSessionCount,
    this.basedOnWeekend = false,
  });

  /// Builds the progress of [race] at [nowMillis].
  ///
  /// [nowMillis] is a UTC instant in milliseconds since the epoch.
  factory RaceProgress.of(Race race, int nowMillis) {
    var timed = 0;
    var started = 0;
    for (final session in race.sessions) {
      // A session without an explicit time never counts, so it stays in the
      // subscription range. The calendar service applies the same rule, so
      // the two never disagree about what has already started.
      if (!session.hasExplicitTime) continue;
      final start = session.utcStartMillis;
      if (start == null) continue;
      timed++;
      if (start <= nowMillis) started++;
    }
    if (timed == 0) {
      final weekend = _weekendState(race, nowMillis);
      if (weekend != null) {
        return RaceProgress(
          race: race,
          state: weekend,
          timedSessionCount: 0,
          startedSessionCount: 0,
          basedOnWeekend: true,
        );
      }
    }
    final state = switch ((timed, started)) {
      (0, _) => RaceProgressState.undated,
      (_, 0) => RaceProgressState.upcoming,
      (_, final count) when count == timed => RaceProgressState.completed,
      _ => RaceProgressState.started,
    };
    return RaceProgress(
      race: race,
      state: state,
      timedSessionCount: timed,
      startedSessionCount: started,
    );
  }

  final Race race;

  /// The state of the weekend.
  final RaceProgressState state;

  /// How many sessions of the weekend carry an explicit time.
  final int timedSessionCount;

  /// How many of those sessions have already started.
  final int startedSessionCount;

  /// True when the state was judged by the days of the weekend.
  ///
  /// The official calendar publishes the days of a weekend but not the
  /// times of its sessions, so a weekend without session times is judged
  /// by its last day.
  final bool basedOnWeekend;

  /// True when the weekend has already started.
  bool get hasStarted =>
      state == RaceProgressState.started ||
      state == RaceProgressState.completed;

  /// True when every session of the weekend has already started.
  bool get isCompleted => state == RaceProgressState.completed;

  /// True when the weekend has no explicit time at all.
  bool get isUndated => state == RaceProgressState.undated;
}

/// The state of a weekend that publishes its days but no session times.
///
/// A weekend whose last day has passed is over. The last moment of the day
/// is used, so a weekend is over in the evening of its last day and not in
/// the morning of it.
RaceProgressState? _weekendState(Race race, int nowMillis) {
  final end = race.weekendEnd;
  if (end == null) return null;
  final lastMoment = DateTime.utc(end.year, end.month, end.day, 23, 59, 59);
  return lastMoment.millisecondsSinceEpoch <= nowMillis
      ? RaceProgressState.completed
      : RaceProgressState.upcoming;
}

/// The progress of a whole season.
class SeasonProgress {
  const SeasonProgress({
    required this.season,
    required this.races,
  });

  /// Builds the progress of [data] at [now].
  ///
  /// [now] is injected so the judgement is deterministic in a test.
  factory SeasonProgress.of(SeasonData data, DateTime now) {
    final nowMillis = now.toUtc().millisecondsSinceEpoch;
    return SeasonProgress(
      season: data.season,
      races: [
        for (final race in data.races) RaceProgress.of(race, nowMillis),
      ],
    );
  }

  final String season;

  /// The progress of every race of the season, in round order.
  final List<RaceProgress> races;

  /// The weekends that have already finished.
  List<RaceProgress> get completedRaces =>
      races.where((item) => item.isCompleted).toList(growable: false);

  /// The weekends that have started but have not finished yet.
  List<RaceProgress> get startedRaces =>
      races.where((item) => item.state == RaceProgressState.started)
          .toList(growable: false);

  /// The weekends that have not started yet.
  List<RaceProgress> get upcomingRaces =>
      races.where((item) => item.state == RaceProgressState.upcoming)
          .toList(growable: false);

  /// True when any weekend has started or has finished.
  ///
  /// This is the condition that makes the subscription flow warn the user
  /// that only the remaining races can be subscribed.
  bool get hasStarted => completedRaces.isNotEmpty || startedRaces.isNotEmpty;

  /// True when every weekend of the season has finished.
  ///
  /// An empty season is never finished: without a race there is nothing to
  /// have finished.
  bool get isSeasonFinished =>
      races.isNotEmpty &&
      completedRaces.length == races.length;

  /// True when the season has no race at all.
  bool get isEmpty => races.isEmpty;

  /// The round of the first weekend that has not started yet.
  int? get nextRound {
    for (final item in races) {
      if (!item.hasStarted) return item.race.round;
    }
    return null;
  }
}