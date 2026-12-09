import 'package:apex_radio/domain/race.dart';
import 'package:apex_radio/domain/race_progress.dart';
import 'package:flutter_test/flutter_test.dart';

/// The progress of a season is judged with the clock and never with the
/// status of a race, because the status comes from the round number of the
/// source and says nothing about what has already started.
void main() {
  final now = DateTime.utc(2026, 3, 10, 12);
  final nowMillis = now.toUtc().millisecondsSinceEpoch;

  Race race({
    required int round,
    required DateTime start,
    DateTime? weekendEnd,
    DateTime? weekendStart,
    bool withTime = true,
  }) {
    return Race(
      round: round,
      season: '2026',
      name: 'Test Grand Prix $round',
      circuit: 'Test Circuit',
      circuitId: 'circuit_$round',
      location: 'Melbourne',
      country: 'Australia',
      start: start,
      hasExplicitTime: withTime,
      status: RaceStatus.upcoming,
      weekendStart: weekendStart,
      weekendEnd: weekendEnd,
      sessions: [
        RaceSession(
          sessionKey: 'Qualifying',
          name: '排位赛',
          start: start.subtract(const Duration(days: 1)),
          hasExplicitTime: withTime,
        ),
        RaceSession(
          sessionKey: 'Race',
          name: '正赛',
          start: start,
          hasExplicitTime: withTime,
        ),
      ],
    );
  }

  group('单站进度', () {
    test('全部环节都已开始时该站已完成', () {
      final target = race(round: 1, start: DateTime.utc(2026, 3, 8, 5));

      final progress = RaceProgress.of(target, nowMillis);

      expect(progress.state, RaceProgressState.completed);
      expect(progress.isCompleted, isTrue);
      expect(progress.hasStarted, isTrue);
      expect(progress.timedSessionCount, 2);
      expect(progress.startedSessionCount, 2);
    });

    test('部分环节已开始时该站处于进行中', () {
      // The qualifying session is over, the race itself is still ahead.
      final target = race(round: 2, start: DateTime.utc(2026, 3, 11, 5));

      final progress = RaceProgress.of(target, nowMillis);

      expect(progress.state, RaceProgressState.started);
      expect(progress.hasStarted, isTrue);
      expect(progress.isCompleted, isFalse);
    });

    test('还没有环节开始时该站尚未开赛', () {
      final target = race(round: 3, start: DateTime.utc(2026, 3, 20, 5));

      final progress = RaceProgress.of(target, nowMillis);

      expect(progress.state, RaceProgressState.upcoming);
      expect(progress.hasStarted, isFalse);
    });

    test('没有环节时刻时该站既未开始也未结束', () {
      final target = race(
        round: 4,
        start: DateTime.utc(2026, 3, 20, 5),
        withTime: false,
      );

      final progress = RaceProgress.of(target, nowMillis);

      expect(progress.state, RaceProgressState.undated);
      expect(progress.isUndated, isTrue);
      expect(progress.hasStarted, isFalse);
      expect(progress.timedSessionCount, 0);
    });

    test('只按周末日期判断时以最后一天为准', () {
      final over = race(
        round: 5,
        start: DateTime.utc(2026, 3, 1, 5),
        withTime: false,
        weekendStart: DateTime.utc(2026, 2, 27),
        weekendEnd: DateTime.utc(2026, 3, 1),
      );
      final ahead = race(
        round: 6,
        start: DateTime.utc(2026, 3, 20, 5),
        withTime: false,
        weekendStart: DateTime.utc(2026, 3, 20),
        weekendEnd: DateTime.utc(2026, 3, 22),
      );

      expect(RaceProgress.of(over, nowMillis).state, RaceProgressState.completed);
      expect(RaceProgress.of(ahead, nowMillis).state, RaceProgressState.upcoming);
      expect(RaceProgress.of(over, nowMillis).basedOnWeekend, isTrue);
    });
  });

  group('赛季进度', () {
    SeasonData season(List<Race> races) => SeasonData(
      season: '2026',
      races: races,
      standings: const [],
      fetchedAt: now,
    );

    test('所有分站都跑完时该赛季结束', () {
      final data = season([
        race(round: 1, start: DateTime.utc(2026, 2, 1, 5)),
        race(round: 2, start: DateTime.utc(2026, 3, 8, 5)),
      ]);

      final progress = SeasonProgress.of(data, now);

      expect(progress.isSeasonFinished, isTrue);
      expect(progress.hasStarted, isTrue);
      expect(progress.completedRaces, hasLength(2));
      expect(progress.nextRound, isNull);
    });

    test('还有分站未开赛时该赛季没有结束', () {
      final data = season([
        race(round: 1, start: DateTime.utc(2026, 2, 1, 5)),
        race(round: 2, start: DateTime.utc(2026, 4, 12, 5)),
      ]);

      final progress = SeasonProgress.of(data, now);

      expect(progress.isSeasonFinished, isFalse);
      expect(progress.completedRaces, hasLength(1));
      expect(progress.upcomingRaces, hasLength(1));
      expect(progress.nextRound, 2);
    });

    test('空赛季不算结束', () {
      final progress = SeasonProgress.of(season(const []), now);

      expect(progress.isSeasonFinished, isFalse);
      expect(progress.isEmpty, isTrue);
    });

    test('有分站已开赛时赛季进入进行中状态', () {
      final data = season([
        race(round: 1, start: DateTime.utc(2026, 2, 1, 5)),
        race(round: 2, start: DateTime.utc(2026, 3, 11, 5)),
      ]);

      final progress = SeasonProgress.of(data, now);

      expect(progress.hasStarted, isTrue);
      expect(progress.isSeasonFinished, isFalse);
      expect(progress.startedRaces, hasLength(1));
    });
  });
}