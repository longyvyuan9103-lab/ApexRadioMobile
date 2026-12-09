import 'package:apex_radio/data/media_picker.dart';
import 'package:apex_radio/data/news_repository.dart';
import 'package:apex_radio/data/news_translator.dart';
import 'package:apex_radio/data/race_repository.dart';
import 'package:apex_radio/data/schedule_source.dart';
import 'package:apex_radio/domain/news_article.dart';
import 'package:apex_radio/domain/race.dart';
import 'package:apex_radio/domain/schedule_verification.dart';
import 'package:apex_radio/domain/source_agreement.dart';

class FakeRaceRepository extends RaceRepository {
  FakeRaceRepository({this.error, this.season});

  Object? error;

  /// The season the repository reports, when the test needs another one.
  SeasonData? season;
  int callCount = 0;
  int seasonCallCount = 0;

  @override
  Future<SeasonData> fetchCurrentSeason() async {
    callCount++;
    final failure = error;
    if (failure != null) throw failure;
    return season ?? buildTestSeason();
  }

  /// The schedule of one season, as the racing data service reports it.
  Future<SeasonData> fetchSeason(int year) async {
    seasonCallCount++;
    final failure = error;
    if (failure != null) throw failure;
    final current = season ?? buildTestSeason();
    return SeasonData(
      season: '$year',
      races: current.races,
      standings: const [],
      fetchedAt: DateTime.now(),
    );
  }
}

/// A second source that answers with fixed seasons.
///
/// The schedule controller needs a source it can cross-check against, and
/// the test needs one that answers without a network.
class FakeScheduleSource implements ScheduleSource {
  FakeScheduleSource({this.seasons = const {}, this.sessions = const {}});

  /// The seasons the source knows, by year.
  final Map<int, List<Race>> seasons;

  /// The sessions of a weekend, by round.
  final Map<int, List<RaceSession>> sessions;

  int verifyCallCount = 0;
  int seasonCallCount = 0;
  final requestedRounds = <int>[];

  @override
  Future<VerifiedSeason> verifySeason(SeasonData data) async {
    verifyCallCount++;
    return VerifiedSeason(
      season: data.season,
      races: [
        for (final race in data.races)
          VerifiedRace(
            race: race,
            agreement: SourceAgreement.agreed,
            reportedBy: const ['Jolpica F1', 'F1 官方'],
            disputedBy: const [],
          ),
      ],
      withheldRounds: const [],
      sourceNames: const ['Jolpica F1', 'F1 官方'],
    );
  }

  @override
  Future<VerifiedSeason> fetchSeason(int season) async {
    seasonCallCount++;
    final races = seasons[season] ?? const <Race>[];
    return VerifiedSeason(
      season: '$season',
      races: [
        for (final race in races)
          VerifiedRace(
            race: race,
            agreement: SourceAgreement.agreed,
            reportedBy: const ['Jolpica F1', 'F1 官方'],
            disputedBy: const [],
          ),
      ],
      withheldRounds: const [],
      sourceNames: const ['Jolpica F1', 'F1 官方'],
    );
  }

  @override
  Future<List<RaceSession>> fetchSessions(int season, int round) async {
    requestedRounds.add(round);
    return sessions[round] ?? const <RaceSession>[];
  }
}

class FakeNewsRepository extends NewsRepository {
  FakeNewsRepository({this.error, this.availablePages = 1});

  Object? error;
  Object? loadMoreError;
  int availablePages;
  int callCount = 0;
  final requestedPages = <int>[];

  @override
  Future<List<NewsArticle>> fetchLatestNews() async {
    callCount++;
    final failure = error;
    if (failure != null) throw failure;
    return [_article(1)];
  }

  @override
  Future<NewsFeedPage> fetchNewsPage(int page) async {
    requestedPages.add(page);
    if (page == 1) {
      return NewsFeedPage(
        articles: await fetchLatestNews(),
        nextPage: availablePages > 1 ? 2 : null,
      );
    }
    callCount++;
    final failure = loadMoreError ?? error;
    if (failure != null) throw failure;
    if (page > availablePages) {
      return const NewsFeedPage(articles: [], nextPage: null);
    }
    return NewsFeedPage(
      articles: [_article(page)],
      nextPage: page < availablePages ? page + 1 : null,
    );
  }

  static NewsArticle _article(int page) {
    final suffix = page == 1 ? '' : ' $page';
    return NewsArticle(
      id: page == 1 ? 'test-article' : 'test-article-$page',
      title: 'Test paddock news$suffix',
      summary: 'A real RSS summary returned by the fake repository.$suffix',
      url: Uri.parse('https://www.autosport.com/f1/news/test/123/$page/'),
      publishedAt: DateTime.utc(2026, 12, 2, 12),
      source: 'Autosport',
    );
  }
}

class FakeNewsTranslator implements NewsTranslator {
  int callCount = 0;

  @override
  Future<void> prepare() async {}

  @override
  Future<String> translate(String text) async {
    callCount++;
    return '中文：$text';
  }

  @override
  void close() {}
}

class FakeMediaPicker implements MediaPicker {
  FakeMediaPicker({this.result, this.error});

  PickedMedia? result;
  Object? error;
  int callCount = 0;

  @override
  Future<PickedMedia?> pickVideo() async {
    callCount++;
    final failure = error;
    if (failure != null) throw failure;
    return result;
  }
}

PickedMedia buildPickedMedia([String name = 'abu-dhabi-race.mp4']) {
  return PickedMedia(
    name: name,
    extension: 'mp4',
    sizeBytes: 12 * 1024 * 1024,
    uri: Uri.parse('content://test/media/$name'),
    localPath: '/cache/$name',
  );
}

SeasonData buildTestSeason() {
  Race race({
    required int round,
    required String name,
    required String circuitId,
    required String location,
    required DateTime start,
    required RaceStatus status,
  }) {
    return Race(
      round: round,
      name: name,
      circuit: '$location Circuit',
      circuitId: circuitId,
      location: location,
      country: 'Test Country',
      latitude: 24.4672,
      longitude: 54.6031,
      start: start,
      hasExplicitTime: true,
      status: status,
      sessions: [
        RaceSession(
          sessionKey: 'FirstPractice',
          name: '第一次练习',
          start: start.subtract(const Duration(days: 2)),
          hasExplicitTime: true,
        ),
        RaceSession(
          sessionKey: 'SecondPractice',
          name: '第二次练习',
          start: start.subtract(const Duration(days: 2, hours: -4)),
          hasExplicitTime: true,
        ),
        RaceSession(
          sessionKey: 'Qualifying',
          name: '排位赛',
          start: start.subtract(const Duration(days: 1)),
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

  return SeasonData(
    season: '2026',
    races: [
      race(
        round: 1,
        name: 'Australian Grand Prix',
        circuitId: 'albert_park',
        location: 'Melbourne',
        start: DateTime.utc(2026, 3, 8, 4),
        status: RaceStatus.completed,
      ),
      race(
        round: 23,
        name: 'Abu Dhabi Grand Prix',
        circuitId: 'yas_marina',
        location: 'Abu Dhabi',
        start: DateTime.utc(2026, 12, 6, 13),
        status: RaceStatus.next,
      ),
    ],
    standings: const [
      DriverStanding(
        position: 1,
        name: 'Andrea Kimi Antonelli',
        driverId: 'antonelli',
        number: '12',
        nationality: 'Italian',
        code: 'ANT',
        team: 'Mercedes',
        constructorId: 'mercedes',
        wins: 10,
        points: 427,
      ),
      DriverStanding(
        position: 2,
        name: 'Max Verstappen',
        driverId: 'max_verstappen',
        number: '3',
        nationality: 'Dutch',
        code: 'VER',
        team: 'Red Bull Racing',
        constructorId: 'red_bull',
        wins: 4,
        points: 316,
      ),
      DriverStanding(
        position: 3,
        name: 'George Russell',
        driverId: 'russell',
        number: '63',
        nationality: 'British',
        code: 'RUS',
        team: 'Mercedes',
        constructorId: 'mercedes',
        wins: 3,
        points: 282,
      ),
    ],
    constructorStandings: const [
      ConstructorStanding(
        position: 1,
        constructorId: 'mercedes',
        name: 'Mercedes',
        nationality: 'German',
        points: 709,
        wins: 13,
      ),
      ConstructorStanding(
        position: 2,
        constructorId: 'red_bull',
        name: 'Red Bull',
        nationality: 'Austrian',
        points: 456,
        wins: 4,
      ),
    ],
    fetchedAt: DateTime.utc(2026, 12, 2, 12),
  );
}
