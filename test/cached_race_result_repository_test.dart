import 'package:apex_radio/data/cached_race_result_repository.dart';
import 'package:apex_radio/data/race_result_repository.dart';
import 'package:apex_radio/domain/session_result.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('重复打开复用成绩，强制刷新才重新请求', () async {
    final delegate = CountingResultRepository();
    final repository = CachedRaceResultRepository(delegate);

    final first = await Future.wait([
      repository.fetchResult(
        season: '2026',
        round: 22,
        type: SessionResultType.race,
      ),
      repository.fetchResult(
        season: '2026',
        round: 22,
        type: SessionResultType.race,
      ),
    ]);
    expect(delegate.callCount, 1);
    expect(identical(first[0], first[1]), isTrue);

    await repository.fetchResult(
      season: '2026',
      round: 22,
      type: SessionResultType.race,
    );
    expect(delegate.callCount, 1);

    await repository.fetchResult(
      season: '2026',
      round: 22,
      type: SessionResultType.race,
      force: true,
    );
    expect(delegate.callCount, 2);
    repository.dispose();
  });

  test('强制刷新失败后保留下一次可读取的成功快照', () async {
    final delegate = CountingResultRepository()..failOnRefresh = true;
    final repository = CachedRaceResultRepository(delegate);
    Future<SessionResult> load({bool force = false}) => repository.fetchResult(
      season: '2026',
      round: 22,
      type: SessionResultType.race,
      force: force,
    );

    final original = await load();
    await expectLater(load(force: true), throwsStateError);
    expect(await load(), same(original));
    expect(delegate.callCount, 2);
    repository.dispose();
  });
}

class CountingResultRepository extends RaceResultRepository {
  int callCount = 0;
  bool failOnRefresh = false;

  @override
  Future<SessionResult> fetchResult({
    required String season,
    required int round,
    required SessionResultType type,
    DateTime? sessionStart,
    bool force = false,
  }) async {
    callCount++;
    await Future<void>.delayed(const Duration(milliseconds: 1));
    if (force && failOnRefresh) throw StateError('test refresh failure');
    return SessionResult(
      season: season,
      round: round,
      raceName: 'Test Grand Prix',
      type: type,
      entries: const [],
    );
  }
}
