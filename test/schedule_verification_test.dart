import 'package:apex_radio/domain/race.dart';
import 'package:apex_radio/domain/schedule_verification.dart';
import 'package:apex_radio/domain/source_agreement.dart';
import 'package:flutter_test/flutter_test.dart';

/// The schedule is only published when the sources confirm it.
void main() {
  Race race({
    required int round,
    required DateTime start,
    DateTime? weekendStart,
    DateTime? weekendEnd,
    DateTime? qualifying,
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
      hasExplicitTime: true,
      status: RaceStatus.upcoming,
      weekendStart: weekendStart,
      weekendEnd: weekendEnd,
      sessions: [
        RaceSession(
          sessionKey: 'Qualifying',
          name: '排位赛',
          start: qualifying ?? start.subtract(const Duration(days: 1)),
          hasExplicitTime: true,
        ),
        RaceSession(
          sessionKey: 'Race',
          name: '正赛',
          start: start,
          hasExplicitTime: true,
        ),
      ],
    );
  }

  group('来源一致性', () {
    test('两个来源给出相同值时结果已核实', () {
      final checked = CrossChecked<int>.of({
        'A': 7,
        'B': 7,
      }, authoritative: 'A');

      expect(checked.agreement, SourceAgreement.agreed);
      expect(checked.isVerified, isTrue);
      expect(checked.isPublishable, isTrue);
      expect(checked.value, 7);
      expect(checked.reportedBy, ['A', 'B']);
    });

    test('只有一个来源给出值时结果不发布', () {
      final checked = CrossChecked<int>.of({'A': 7, 'B': null},
        authoritative: 'A',
      );

      expect(checked.agreement, SourceAgreement.single);
      expect(checked.isSingleSourced, isTrue);
      expect(checked.isPublishable, isFalse);
    });

    test('两个来源给出不同值时以权威来源为准并记录分歧', () {
      final checked = CrossChecked<int>.of({'A': 7, 'B': 9},
        authoritative: 'B',
      );

      expect(checked.agreement, SourceAgreement.disputed);
      expect(checked.isDisputed, isTrue);
      expect(checked.value, 9);
      expect(checked.disputedBy, ['B']);
    });

    test('没有任何来源给出值时结果缺失', () {
      final checked = CrossChecked<int>.of({'A': null, 'B': null},
        authoritative: 'A',
      );

      expect(checked.agreement, SourceAgreement.missing);
      expect(checked.value, isNull);
      expect(checked.isPublishable, isFalse);
    });
  });

  group('赛程交叉认证', () {
    test('两个来源的周末一致时该分站被发布', () {
      final verified = ScheduleVerifier.verify(
        season: '2026',
        sources: {
          'Jolpica F1': [
            race(
              round: 1,
              start: DateTime.utc(2026, 3, 8, 5),
              weekendStart: DateTime.utc(2026, 3, 6),
              weekendEnd: DateTime.utc(2026, 3, 8),
            ),
          ],
          'F1 官方': [
            race(
              round: 1,
              start: DateTime.utc(2026, 3, 8, 5),
              weekendStart: DateTime.utc(2026, 3, 6),
              weekendEnd: DateTime.utc(2026, 3, 8),
            ),
          ],
        },
        authoritative: 'Jolpica F1',
      );

      expect(verified.published, hasLength(1));
      expect(verified.withheldRounds, isEmpty);
      expect(verified.disputedRounds, isEmpty);
      expect(verified.sources, ['Jolpica F1', 'F1 官方']);
    });

    test('只有一个来源知道的分站不发布', () {
      final verified = ScheduleVerifier.verify(
        season: '2026',
        sources: {
          'Jolpica F1': [
            race(round: 1, start: DateTime.utc(2026, 3, 8, 5)),
            race(round: 2, start: DateTime.utc(2026, 3, 22, 5)),
          ],
          'F1 官方': [
            race(round: 1, start: DateTime.utc(2026, 3, 8, 5)),
          ],
        },
        authoritative: 'Jolpica F1',
      );

      expect(verified.published, hasLength(1));
      expect(verified.withheldRounds, [2]);
    });

    test('环节开始时刻相差超过一分钟时该分站记为存在差异', () {
      final verified = ScheduleVerifier.verify(
        season: '2026',
        sources: {
          'Jolpica F1': [
            race(round: 1, start: DateTime.utc(2026, 3, 8, 5)),
          ],
          'F1 官方': [
            race(
              round: 1,
              start: DateTime.utc(2026, 3, 8, 5),
              qualifying: DateTime.utc(2026, 3, 7, 4),
            ),
          ],
        },
        authoritative: 'Jolpica F1',
      );

      expect(verified.published, hasLength(1));
      expect(verified.disputedRounds, [1]);
    });

    test('环节开始时刻相差一分钟以内不算差异', () {
      final verified = ScheduleVerifier.verify(
        season: '2026',
        sources: {
          'Jolpica F1': [
            race(round: 1, start: DateTime.utc(2026, 3, 8, 5)),
          ],
          'F1 官方': [
            race(
              round: 1,
              start: DateTime.utc(2026, 3, 8, 5),
              qualifying: DateTime.utc(2026, 3, 7, 5),
            ),
          ],
        },
        authoritative: 'Jolpica F1',
      );

      expect(verified.disputedRounds, isEmpty);
    });

    test('比赛日不在对方公布的周末范围内时该分站记为存在差异', () {
      final verified = ScheduleVerifier.verify(
        season: '2026',
        sources: {
          'Jolpica F1': [
            race(round: 1, start: DateTime.utc(2026, 3, 8, 5)),
          ],
          'F1 官方': [
            race(
              round: 1,
              start: DateTime.utc(2026, 3, 8, 5),
              weekendStart: DateTime.utc(2026, 4, 10),
              weekendEnd: DateTime.utc(2026, 4, 12),
            ),
          ],
        },
        authoritative: 'Jolpica F1',
      );

      expect(verified.disputedRounds, [1]);
      expect(verified.published, hasLength(1));
    });

    test('整季只有一个来源时仍然发布并标明来源', () {
      const verified = VerifiedSeason(
        season: '2027',
        races: [
          VerifiedRace(
            race: Race(
              round: 1,
              name: 'Test Grand Prix',
              circuit: 'Test Circuit',
              circuitId: 'circuit_1',
              location: 'Melbourne',
              country: 'Australia',
              start: null,
              hasExplicitTime: false,
              status: RaceStatus.upcoming,
              sessions: [],
            ),
            agreement: SourceAgreement.single,
            reportedBy: ['F1 官方'],
            disputedBy: [],
          ),
        ],
        withheldRounds: [],
        soleSource: 'F1 官方',
      );

      expect(verified.isSingleSourceSeason, isTrue);
      expect(verified.published, hasLength(1));
    });
  });
}