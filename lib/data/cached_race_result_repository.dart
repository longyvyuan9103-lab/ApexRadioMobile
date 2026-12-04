import '../domain/session_result.dart';
import 'race_result_repository.dart';

/// Process-local result cache shared by all pages. Pull-to-refresh bypasses
/// cached data; failed refreshes do not erase the last successful snapshot.
class CachedRaceResultRepository implements RaceResultRepository {
  CachedRaceResultRepository(this._delegate);

  final RaceResultRepository _delegate;
  final _data = <String, SessionResult>{};
  final _inFlight = <String, Future<SessionResult>>{};
  bool _disposed = false;

  @override
  Future<SessionResult> fetchResult({
    required String season,
    required int round,
    required SessionResultType type,
    DateTime? sessionStart,
    bool force = false,
  }) async {
    if (_disposed) throw StateError('成绩缓存已释放');
    final key =
        '$season/$round/${type.name}/${sessionStart?.toUtc().toIso8601String() ?? ''}';
    if (!force) {
      final cached = _data[key];
      if (cached != null) return cached;
      final pending = _inFlight[key];
      if (pending != null) return pending;
    }
    final request = _delegate.fetchResult(
      season: season,
      round: round,
      type: type,
      sessionStart: sessionStart,
      force: force,
    );
    _inFlight[key] = request;
    try {
      final result = await request;
      if (_disposed) return result;
      _data[key] = result;
      return result;
    } finally {
      if (identical(_inFlight[key], request)) _inFlight.remove(key);
    }
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _data.clear();
    _inFlight.clear();
    _delegate.dispose();
  }
}
