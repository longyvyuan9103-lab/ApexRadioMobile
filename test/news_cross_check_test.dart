import 'package:apex_radio/data/multi_source_news_repository.dart';
import 'package:apex_radio/data/news_repository.dart';
import 'package:apex_radio/domain/news_agreement.dart';
import 'package:apex_radio/domain/news_article.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final now = DateTime.utc(2026, 12, 2, 12);

  NewsArticle article({
    required String id,
    required String title,
    required String source,
    DateTime? publishedAt,
    String? url,
  }) {
    return NewsArticle(
      id: id,
      title: title,
      summary: 'Summary of $title',
      url: Uri.parse(url ?? 'https://example.com/$id'),
      publishedAt: publishedAt ?? now,
      source: source,
    );
  }

  group('文章聚类', () {
    test('两个来源报道同一事件时合成一个已核实的聚类', () {
      final official = article(
        id: 'f1-1',
        title: 'Verstappen wins British Grand Prix',
        source: 'Formula 1',
      );
      final autosport = article(
        id: 'as-1',
        title: 'Verstappen wins at Silverstone after British GP thriller',
        source: 'Autosport',
        publishedAt: now.add(const Duration(hours: 2)),
      );

      final clusters = clusterNewsEvents([official, autosport]);

      expect(clusters, hasLength(1));
      expect(clusters.single.isVerified, isTrue);
      expect(clusters.single.sources, containsAll(['Formula 1', 'Autosport']));
      expect(clusters.single.sources, hasLength(2));
      expect(clusters.single.articles, hasLength(2));
      expect(clusters.single.lead.id, 'as-1');
    });

    test('同一来源的两篇文章永远不会被合并', () {
      final first = article(
        id: 'f1-1',
        title: 'Verstappen wins British Grand Prix',
        source: 'Formula 1',
      );
      final second = article(
        id: 'f1-2',
        title: 'Verstappen wins British Grand Prix at Silverstone',
        source: 'Formula 1',
        publishedAt: now.add(const Duration(hours: 1)),
      );

      final clusters = clusterNewsEvents([first, second]);

      expect(clusters, hasLength(2));
      expect(clusters.every((cluster) => cluster.articles.length == 1), isTrue);
      expect(clusters.every((cluster) => !cluster.isVerified), isTrue);
    });

    test('只有一个来源报道时保持单一来源', () {
      final alone = article(
        id: 'f1-1',
        title: 'Privateer team confirms new chassis upgrade',
        source: 'Formula 1',
      );

      final clusters = clusterNewsEvents([alone]);

      expect(clusters, hasLength(1));
      expect(clusters.single.isVerified, isFalse);
      expect(clusters.single.sources, ['Formula 1']);
    });

    test('发布时间相差超过三天的相似标题不是同一事件', () {
      final older = article(
        id: 'f1-1',
        title: 'Verstappen wins British Grand Prix',
        source: 'Formula 1',
        publishedAt: now.subtract(const Duration(days: 10)),
      );
      final newer = article(
        id: 'as-1',
        title: 'Verstappen wins British Grand Prix again',
        source: 'Autosport',
      );

      final clusters = clusterNewsEvents([older, newer]);

      expect(clusters, hasLength(2));
    });

    test('空输入不会报错，输入列表不会被改动', () {
      expect(clusterNewsEvents(const []), isEmpty);
      final input = <NewsArticle>[
        article(id: 'f1-1', title: 'Race report', source: 'Formula 1'),
        article(id: 'as-1', title: 'Race report', source: 'Autosport'),
      ];
      final before = input.toList();

      clusterNewsEvents(input);

      expect(input, before);
    });

    test('缺少发布时间时需要更强的标题重合', () {
      final weak = article(
        id: 'f1-1',
        title: 'Norris explains tyre strategy in Austria',
        source: 'Formula 1',
        publishedAt: null,
      );
      final strong = article(
        id: 'as-1',
        title: 'Norris explains tyre strategy during Austrian GP weekend',
        source: 'Autosport',
        publishedAt: null,
      );

      final clusters = clusterNewsEvents([weak, strong]);

      expect(clusters, hasLength(1));
      expect(clusters.single.isVerified, isTrue);
    });
  });

  group('多来源新闻仓库', () {
    test('合并两个来源并标记被交叉核实的新闻', () async {
      final repository = MultiSourceNewsRepository(
        primary: _FakeNewsRepository(
          source: 'Formula 1',
          articles: [
            article(
              id: 'f1-shared',
              title: 'Verstappen wins British Grand Prix',
              source: 'Formula 1',
              publishedAt: now,
            ),
            article(
              id: 'f1-solo',
              title: 'Privateer team confirms new chassis upgrade',
              source: 'Formula 1',
              publishedAt: now.add(const Duration(hours: 1)),
            ),
          ],
        ),
        secondary: _FakeNewsRepository(
          source: 'Autosport',
          articles: [
            article(
              id: 'as-shared',
              title: 'Verstappen wins at Silverstone after British GP thriller',
              source: 'Autosport',
              publishedAt: now.add(const Duration(hours: 2)),
            ),
          ],
        ),
      );
      addTearDown(repository.dispose);

      final page = await repository.fetchNewsPage(1);

      expect(page.articles, hasLength(3));
      final shared = page.articles.firstWhere(
        (article) => article.id == 'f1-shared',
      );
      final sharedPartner = page.articles.firstWhere(
        (article) => article.id == 'as-shared',
      );
      final solo = page.articles.firstWhere((article) => article.id == 'f1-solo');

      expect(shared.crossChecked, isTrue);
      expect(shared.corroboratingSources, 2);
      expect(sharedPartner.crossChecked, isTrue);
      expect(sharedPartner.corroboratingSources, 2);
      expect(solo.crossChecked, isFalse);
      expect(solo.corroboratingSources, 1);
      expect(page.articles.first.id, 'as-shared');
    });

    test('一个来源失败时仍然返回另一个来源的新闻', () async {
      final repository = MultiSourceNewsRepository(
        primary: _FakeNewsRepository(
          source: 'Formula 1',
          error: const NewsDataException('官方新闻服务暂时不可用。'),
        ),
        secondary: _FakeNewsRepository(
          source: 'Autosport',
          articles: [
            article(
              id: 'as-1',
              title: 'Verstappen wins British Grand Prix',
              source: 'Autosport',
            ),
          ],
        ),
      );
      addTearDown(repository.dispose);

      final page = await repository.fetchNewsPage(1);

      expect(page.articles, hasLength(1));
      expect(page.articles.single.id, 'as-1');
      expect(page.articles.single.crossChecked, isFalse);
      expect(page.articles.single.corroboratingSources, 1);
      expect(page.nextPage, isNull);
    });

    test('第二个来源参与时保留第一个来源的页码游标', () async {
      final repository = MultiSourceNewsRepository(
        primary: _FakeNewsRepository(
          source: 'Formula 1',
          nextPage: 2,
          articles: [
            article(
              id: 'f1-1',
              title: 'Race report from Silverstone',
              source: 'Formula 1',
            ),
          ],
        ),
        secondary: _FakeNewsRepository(
          source: 'Autosport',
          articles: [
            article(
              id: 'as-1',
              title: 'Verstappen wins at Silverstone after British GP thriller',
              source: 'Autosport',
            ),
          ],
        ),
      );
      addTearDown(repository.dispose);

      final page = await repository.fetchNewsPage(1);

      expect(page.nextPage, 2);
    });

    test('两个来源都失败时抛出错误', () async {
      final repository = MultiSourceNewsRepository(
        primary: _FakeNewsRepository(
          source: 'Formula 1',
          error: const NewsDataException('官方新闻服务暂时不可用。'),
        ),
        secondary: _FakeNewsRepository(
          source: 'Autosport',
          error: const NewsDataException('新闻服务暂时不可用。'),
        ),
      );
      addTearDown(repository.dispose);

      await expectLater(
        repository.fetchNewsPage(1),
        throwsA(isA<NewsDataException>()),
      );
    });

    test('最新新闻来自第一页', () async {
      final repository = MultiSourceNewsRepository(
        primary: _FakeNewsRepository(
          source: 'Formula 1',
          articles: [
            article(
              id: 'f1-1',
              title: 'Race report from Silverstone',
              source: 'Formula 1',
            ),
          ],
        ),
        secondary: _FakeNewsRepository(source: 'Autosport'),
      );
      addTearDown(repository.dispose);

      final articles = await repository.fetchLatestNews();

      expect(articles.map((article) => article.id), ['f1-1']);
    });
  });

  test('复制文章时保留交叉核实字段', () {
    final original = NewsArticle(
      id: 'f1-1',
      title: 'Race report',
      summary: 'Summary',
      url: Uri.parse('https://example.com/f1-1'),
      publishedAt: now,
      source: 'Formula 1',
      corroboratingSources: 2,
      crossChecked: true,
    );

    final copy = original.copyWith(
      publishedAt: now.add(const Duration(days: 1)),
    );

    expect(copy.corroboratingSources, 2);
    expect(copy.crossChecked, isTrue);
    expect(copy.publishedAt, now.add(const Duration(days: 1)));
  });
}

/// A source that answers with a fixed list of articles.
class _FakeNewsRepository implements NewsRepository {
  _FakeNewsRepository({
    required this.source,
    this.articles = const [],
    this.error,
    this.nextPage,
  });

  final String source;
  final List<NewsArticle> articles;
  final Object? error;
  final int? nextPage;

  @override
  Future<List<NewsArticle>> fetchLatestNews() async {
    if (error != null) throw error!;
    return articles;
  }

  @override
  Future<NewsFeedPage> fetchNewsPage(int page) async {
    if (error != null) throw error!;
    return NewsFeedPage(articles: articles, nextPage: nextPage);
  }

  @override
  void dispose() {}
}
