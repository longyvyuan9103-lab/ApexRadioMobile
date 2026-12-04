import 'package:apex_radio/data/media_picker.dart';
import 'package:apex_radio/data/news_repository.dart';
import 'package:apex_radio/data/news_translator.dart';
import 'package:apex_radio/data/race_repository.dart';
import 'package:apex_radio/domain/news_article.dart';
import 'package:apex_radio/domain/race.dart';

class FakeRaceRepository extends RaceRepository {
  FakeRaceRepository({this.error});

  Object? error;
  int callCount = 0;

  @override
  Future<SeasonData> fetchCurrentSeason() async {
    callCount++;
    final failure = error;
    if (failure != null) throw failure;
    return buildTestSeason();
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
          name: '第一次练习',
          start: start.subtract(const Duration(days: 2)),
          hasExplicitTime: true,
        ),
        RaceSession(
          name: '第二次练习',
          start: start.subtract(const Duration(days: 2, hours: -4)),
          hasExplicitTime: true,
        ),
        RaceSession(
          name: '排位赛',
          start: start.subtract(const Duration(days: 1)),
          hasExplicitTime: true,
        ),
        RaceSession(name: '正赛', start: start, hasExplicitTime: true),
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
