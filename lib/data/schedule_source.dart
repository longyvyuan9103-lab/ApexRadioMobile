import '../domain/race.dart';
import '../domain/schedule_verification.dart';

/// A source of the schedule that can confirm itself against another one.
///
/// The application reads the schedule from more than one source and compares
/// them. The interface is the part of the repository the schedule controller
/// needs, so the controller can be tested without a network and so a new
/// source only has to implement this contract.
abstract class ScheduleSource {
  /// Cross-checks the season of [data] against the second source.
  ///
  /// The result names the rounds the sources reported differently and the
  /// rounds only one source knew.
  Future<VerifiedSeason> verifySeason(SeasonData data);

  /// The verified schedule of the season [season].
  Future<VerifiedSeason> fetchSeason(int season);

  /// The sessions of the race weekend [round] of the season [season].
  Future<List<RaceSession>> fetchSessions(int season, int round);
}