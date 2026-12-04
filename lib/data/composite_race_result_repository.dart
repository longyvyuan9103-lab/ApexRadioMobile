import '../domain/session_result.dart';
import 'jolpica/jolpica_race_result_repository.dart';
import 'openf1/openf1_practice_repository.dart';
import 'race_result_repository.dart';

class CompositeRaceResultRepository implements RaceResultRepository {
  CompositeRaceResultRepository({
    RaceResultRepository? jolpica,
    RaceResultRepository? openF1,
  }) : _jolpica = jolpica ?? JolpicaRaceResultRepository(),
       _openF1 = openF1 ?? OpenF1PracticeRepository();

  final RaceResultRepository _jolpica;
  final RaceResultRepository _openF1;

  @override
  Future<SessionResult> fetchResult({
    required String season,
    required int round,
    required SessionResultType type,
    DateTime? sessionStart,
    bool force = false,
  }) {
    return (type.isPractice || type == SessionResultType.qualifying
            ? _openF1
            : _jolpica)
        .fetchResult(
          season: season,
          round: round,
          type: type,
          sessionStart: sessionStart,
          force: force,
        );
  }

  @override
  void dispose() {
    _jolpica.dispose();
    _openF1.dispose();
  }
}
