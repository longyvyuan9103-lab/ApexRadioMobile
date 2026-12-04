import '../domain/season_performance.dart';

abstract class SeasonPerformanceRepository {
  Future<SeasonPerformance> fetchCurrentPerformance();

  void dispose() {}
}
