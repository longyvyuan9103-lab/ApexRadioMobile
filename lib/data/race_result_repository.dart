import '../domain/session_result.dart';

abstract class RaceResultRepository {
  Future<SessionResult> fetchResult({
    required String season,
    required int round,
    required SessionResultType type,
    DateTime? sessionStart,
    bool force = false,
  });

  void dispose() {}
}
