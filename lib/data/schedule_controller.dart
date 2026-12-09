import 'package:flutter/foundation.dart';

import '../domain/race.dart';
import '../domain/race_progress.dart';
import '../domain/schedule_verification.dart';
import 'race_repository.dart';
import 'schedule_source.dart';

enum ScheduleLoadStatus { initial, loading, ready, error }

/// The state of the schedule of the season after the current one.
enum NextSeasonStatus {
  /// The season after the current one was not looked for.
  idle,

  /// The season after the current one is being read.
  loading,

  /// The season after the current one has a published schedule.
  published,

  /// The season after the current one has no published schedule yet.
  unpublished,

  /// The schedule of the season after the current one could not be read.
  error,
}

class ScheduleController extends ChangeNotifier {
  ScheduleController(
    this._repository, {
    this.multiSource,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now;

  // The second source is optional, so the controller keeps the current
  // season only when the application does not have one.

  final RaceRepository _repository;

  /// The second source of the schedule, when the application has one.
  ///
  /// The schedule of the season after the current one is read from more
  /// than one source, so the controller needs a source that can do that.
  /// Without one the controller keeps the current season only.
  final ScheduleSource? multiSource;

  final DateTime Function() _now;
  ScheduleLoadStatus _status = ScheduleLoadStatus.initial;
  SeasonData? _data;
  String? _errorMessage;
  int _generation = 0;
  bool _disposed = false;

  /// The cross-check of the current season.
  ///
  /// The result carries the rounds the sources reported differently and the
  /// rounds only one source knew, so the page can say why a race is missing
  /// instead of silently dropping it.
  VerifiedSeason? _currentVerification;

  /// The season after the current one.
  SeasonData? _nextSeason;

  /// The cross-check of the season after the current one.
  VerifiedSeason? _nextVerification;

  NextSeasonStatus _nextSeasonStatus = NextSeasonStatus.idle;
  String? _nextSeasonError;
  int _nextGeneration = 0;

  /// The sessions of the weekends of the next season that were read.
  final Map<int, List<RaceSession>> _nextSessions = {};

  /// True while the sessions of the next season are being read.
  bool _loadingNextSessions = false;

  /// How many weekends of the next season already carry their sessions.
  int _nextSessionsRead = 0;

  /// The clock the controller judges the season with.
  ///
  /// The pages that decide what a season still has to offer use the same
  /// clock, so the page and the flow never disagree about whether a race
  /// has started.
  DateTime get now => _now();

  ScheduleLoadStatus get status => _status;
  SeasonData? get data => _data;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _status == ScheduleLoadStatus.loading;

  /// The cross-check of the current season.
  VerifiedSeason? get currentVerification => _currentVerification;

  /// The schedule of the season after the current one.
  SeasonData? get nextSeason => _nextSeason;

  /// The cross-check of the season after the current one.
  VerifiedSeason? get nextVerification => _nextVerification;

  /// The state of the schedule of the season after the current one.
  NextSeasonStatus get nextSeasonStatus => _nextSeasonStatus;

  /// The reason the schedule of the next season could not be read.
  String? get nextSeasonError => _nextSeasonError;

  /// True while the sessions of the next season are being read.
  bool get isLoadingNextSessions => _loadingNextSessions;

  /// How many weekends of the next season already carry their sessions.
  int get nextSessionsRead => _nextSessionsRead;

  /// True when the current season has run every race of its calendar.
  ///
  /// The judgement uses the clock and never the status of a race, because
  /// the status of a race comes from the round number of the source.
  bool get isCurrentSeasonFinished {
    final current = _data;
    if (current == null) return false;
    return SeasonProgress.of(current, _now()).isSeasonFinished;
  }

  /// True when the schedule page shows the season after the current one.
  ///
  /// The switch between the two seasons appears when the current season is
  /// over and the schedule of the next one was looked for.
  bool get showsNextSeason =>
      isCurrentSeasonFinished && nextSeasonStatus != NextSeasonStatus.idle;

  Future<void> load({bool force = false}) async {
    if (isLoading || (!force && _data != null) || _disposed) return;
    final generation = ++_generation;
    _status = ScheduleLoadStatus.loading;
    _errorMessage = null;
    notifyListeners();
    try {
      final result = await _repository.fetchCurrentSeason();
      if (_disposed || generation != _generation) return;
      _data = result;
      _status = ScheduleLoadStatus.ready;
    } on RaceDataException catch (error) {
      if (_disposed || generation != _generation) return;
      _status = ScheduleLoadStatus.error;
      _errorMessage = error.message;
    } on Object {
      if (_disposed || generation != _generation) return;
      _status = ScheduleLoadStatus.error;
      _errorMessage = '赛程加载失败，请稍后重试。';
    }
    notifyListeners();
    if (_status == ScheduleLoadStatus.ready) {
      await _verifyCurrentSeason();
      await _loadNextSeasonIfNeeded();
    }
  }

  /// Cross-checks the current season against the second source.
  ///
  /// A failure of the check never empties the schedule: the season of the
  /// first source is kept and the page says that it was not cross-checked.
  Future<void> _verifyCurrentSeason() async {
    final source = multiSource;
    final current = _data;
    if (source == null || current == null) return;
    try {
      final verified = await source.verifySeason(current);
      if (_disposed) return;
      _currentVerification = verified;
      _data = _withVerification(current, verified);
      notifyListeners();
    } on Object {
      // The check is an addition, never a reason to hide the schedule.
    }
  }

  /// The season with the result of the cross-check applied to it.
  SeasonData _withVerification(SeasonData data, VerifiedSeason verified) {
    final sole = verified.soleSource;
    final sources = verified.sources;
    return data.copyWith(
      races: verified.published,
      sourceName: sole ?? sources.join(' · '),
      crossCheckSources: sole == null ? sources : const [],
      disputedRounds: verified.disputedRounds.toSet(),
      withheldRounds: verified.withheldRounds,
      soleSource: sole,
    );
  }

  /// Reads the schedule of the season after the current one.
  ///
  /// The season after the current one is only read when the current season
  /// has run every race of its calendar. Before that there is nothing to
  /// show, so no request is made.
  Future<void> _loadNextSeasonIfNeeded() async {
    final current = _data;
    final source = multiSource;
    if (current == null || source == null) return;
    if (!isCurrentSeasonFinished) {
      _nextSeason = null;
      _nextVerification = null;
      _nextSeasonStatus = NextSeasonStatus.idle;
      _nextSeasonError = null;
      return;
    }
    final year = int.tryParse(current.season);
    if (year == null) return;
    await loadNextSeason(year + 1);
  }

  /// Reads the schedule of [year] and keeps it as the next season.
  Future<void> loadNextSeason(int year) async {
    final source = multiSource;
    if (source == null) return;
    final generation = ++_nextGeneration;
    _nextSeasonStatus = NextSeasonStatus.loading;
    _nextSeasonError = null;
    notifyListeners();
    try {
      final verified = await source.fetchSeason(year);
      if (_disposed || generation != _nextGeneration) return;
      final races = verified.published;
      if (races.isEmpty) {
        _nextSeason = null;
        _nextVerification = verified;
        _nextSeasonStatus = NextSeasonStatus.unpublished;
      } else {
        final sole = verified.soleSource;
        _nextSeason = SeasonData(
          season: verified.season,
          races: List.unmodifiable(races),
          standings: const [],
          fetchedAt: DateTime.now(),
          sourceName: sole ?? verified.sources.join(' · '),
          crossCheckSources: sole == null ? verified.sources : const [],
          disputedRounds: verified.disputedRounds.toSet(),
          withheldRounds: verified.withheldRounds,
          soleSource: sole,
        );
        _nextVerification = verified;
        _nextSeasonStatus = NextSeasonStatus.published;
      }
    } on Object catch (error) {
      if (_disposed || generation != _nextGeneration) return;
      _nextSeason = null;
      _nextSeasonStatus = NextSeasonStatus.error;
      _nextSeasonError = error.toString();
    }
    notifyListeners();
    if (_nextSeasonStatus == NextSeasonStatus.published) {
      await loadNextSeasonSessionsForFirstRace();
    }
  }

  /// Reads the sessions of the first race weekend of the next season.
  ///
  /// The official site publishes the sessions of a weekend on the page of
  /// that weekend, so the first weekend is read once so the user sees the
  /// times of the season opener right away. The other weekends are read
  /// when the user opens them or subscribes them.
  Future<void> loadNextSeasonSessionsForFirstRace() async {
    final season = _nextSeason;
    if (season == null || season.races.isEmpty) return;
    await loadNextSeasonSessions(season.races.first.round);
  }

  /// Reads the sessions of the race weekend [round] of the next season.
  ///
  /// The sessions are kept, so the weekend is read only once.
  Future<List<RaceSession>> loadNextSeasonSessions(int round) async {
    final source = multiSource;
    final season = _nextSeason;
    if (source == null || season == null) return const [];
    final cached = _nextSessions[round];
    if (cached != null) {
      _patchSessions(round, cached);
      return cached;
    }
    final year = int.tryParse(season.season);
    if (year == null) return const [];
    try {
      final sessions = await source.fetchSessions(year, round);
      if (_disposed || _nextSeason == null) return sessions;
      _nextSessions[round] = sessions;
      _patchSessions(round, sessions);
      notifyListeners();
      return sessions;
    } on Object {
      return const [];
    }
  }

  /// Reads the sessions of every weekend of the next season.
  ///
  /// The whole season is needed when the user subscribes to it, because
  /// every weekend of the season must carry its sessions. The pages are
  /// read with a small number of requests at a time, so the connection is
  /// not flooded.
  Future<void> loadAllNextSeasonSessions() async {
    final source = multiSource;
    final season = _nextSeason;
    if (source == null || season == null) return;
    final year = int.tryParse(season.season);
    if (year == null) return;
    final pending = [
      for (final race in season.races)
        if (!_nextSessions.containsKey(race.round)) race.round,
    ];
    if (pending.isEmpty) return;
    _loadingNextSessions = true;
    _nextSessionsRead = 0;
    notifyListeners();
    var next = 0;
    Future<void> worker() async {
      while (next < pending.length) {
        final round = pending[next++];
        try {
          final sessions = await source.fetchSessions(year, round);
          if (_disposed || _nextSeason == null) return;
          _nextSessions[round] = sessions;
          _nextSessionsRead++;
        } on Object {
          // A weekend without sessions stays empty and is reported later.
        }
      }
    }
    try {
      await Future.wait([
        for (var index = 0; index < 4; index++) worker(),
      ]);
    } finally {
      if (!_disposed) {
        _loadingNextSessions = false;
        _patchAllSessions();
        notifyListeners();
      }
    }
  }

  /// Puts the sessions that were read back into the season.
  void _patchAllSessions() {
    final season = _nextSeason;
    if (season == null || _nextSessions.isEmpty) return;
    _nextSeason = season.copyWith(
      races: [
        for (final race in season.races)
          _nextSessions[race.round] == null
              ? race
              : race.copyWith(sessions: _nextSessions[race.round]),
      ],
    );
  }

  /// Puts the sessions of one weekend back into the season.
  void _patchSessions(int round, List<RaceSession> sessions) {
    final season = _nextSeason;
    if (season == null) return;
    _nextSeason = season.copyWith(
      races: [
        for (final race in season.races)
          race.round == round ? race.copyWith(sessions: sessions) : race,
      ],
    );
  }

  Future<void> refresh() => load(force: true);

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    _nextGeneration++;
    _repository.dispose();
    super.dispose();
  }
}