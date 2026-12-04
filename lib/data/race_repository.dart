import '../domain/race.dart';

abstract class RaceRepository {
  Future<SeasonData> fetchCurrentSeason();

  void dispose() {}
}

class RaceDataException implements Exception {
  const RaceDataException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => message;
}
