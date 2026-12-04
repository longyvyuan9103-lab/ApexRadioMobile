import 'dart:convert';
import 'dart:io';

import 'package:apex_radio/data/autosport/autosport_news_repository.dart';
import 'package:apex_radio/data/formula1/formula1_news_repository.dart';
import 'package:apex_radio/data/news_controller.dart';
import 'package:apex_radio/data/news_repository.dart';
import 'package:apex_radio/domain/news_article.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_services.dart';

void main() {
  test('Autosport RSS 映射标题、摘要、链接、日期和图片', () {
    final articles = parseAutosportFeed(_feed);

    expect(articles, hasLength(1));
    final article = articles.single;
    expect(article.id, '10879912');
    expect(article.title, 'Verstappen joins Daytona & Le Mans');
    expect(article.summary, 'A plain text summary.');
    expect(article.url.host, 'www.autosport.com');
    expect(article.publishedAt, DateTime.utc(2026, 12, 2, 15, 5, 9));
    expect(article.imageUrl?.host, 'cdn-1.motorsport.com');
  });

  test('Formula 1 RSS 使用官方来源并允许日期和图片缺省', () {
    final articles = parseAutosportFeed(_officialFeed, sourceName: 'Formula 1');

    expect(articles, hasLength(1));
    expect(articles.single.source, 'Formula 1');
    expect(articles.single.title, 'Official F1 headline');
    expect(articles.single.url.host, 'www.formula1.com');
    expect(articles.single.publishedAt, isNull);
    expect(articles.single.imageUrl, isNull);
  });

  test('RSS 无效文章被跳过，有效文章仍保留', () {
    final result = parseAutosportFeed('''
      <rss><channel>
        <item><title>Missing link</title></item>
        <item><title>Valid</title><link>https://example.com/news</link></item>
      </channel></rss>
    ''');
    expect(result.single.title, 'Valid');
    expect(result.single.publishedAt, isNull);
  });

  test('官方分页结构化数据映射真实摘要图片和下一页', () {
    final items = [
      {
        'id': 'article-id',
        'updatedAt': '2026-12-01T00:00:00Z',
        'title': 'Official headline',
        'slug': 'official-headline',
        'metaDescription': 'Official summary.',
        'thumbnail': {
          'image': {'url': 'https://media.formula1.com/image.jpg'},
        },
      },
    ];
    final stream = '"items":${jsonEncode(items)}';
    final payload = jsonEncode([1, stream]);
    final result = Formula1NewsRepository.parseNewsListingPage(
      '<html><head><link rel="next" href="https://www.formula1.com/en/latest?page=3"></head>'
      '<body><script>self.__next_f.push($payload)</script></body></html>',
      currentPage: 2,
    );

    expect(result.nextPage, 3);
    expect(result.articles.single.id, 'article-id');
    expect(result.articles.single.title, 'Official headline');
    expect(result.articles.single.summary, 'Official summary.');
    expect(
      result.articles.single.url.path,
      '/en/latest/article/official-headline.article-id',
    );
    expect(result.articles.single.imageUrl?.host, 'media.formula1.com');
    expect(result.articles.single.publishedAt, isNull);
  });

  test('真实官方第 2 页样本解析不同文章和第 3 页游标', () {
    final source = File(
      'docs/verification/real-data/f1-news-page-2-sample.html',
    ).readAsStringSync();
    final result = Formula1NewsRepository.parseNewsListingPage(
      source,
      currentPage: 2,
    );

    expect(result.articles, hasLength(16));
    expect(result.articles.map((article) => article.id).toSet(), hasLength(16));
    expect(
      result.articles.every((article) => article.summary.isNotEmpty),
      isTrue,
    );
    expect(result.nextPage, 3);
  });

  test('从 Formula 1 文章 JSON-LD 提取发布时间', () {
    final publishedAt = Formula1NewsRepository.parseArticlePublishedAt(
      '<script type="application/ld+json">'
      '{"@type":"NewsArticle","datePublished":"2026-12-03T17:33:41.744Z"}'
      '</script>',
    );

    expect(publishedAt, DateTime.utc(2026, 12, 3, 17, 33, 41, 744));
  });

  test('新闻列表缺失发布时间时补齐且保留已有时间', () async {
    final first = _articleWithoutDate('first');
    final second = _articleWithoutDate('second');
    final dated = NewsArticle(
      id: 'dated',
      title: 'Dated',
      summary: 'Dated',
      url: Uri.parse('https://www.formula1.com/en/latest/article/dated'),
      publishedAt: DateTime.utc(2026, 12, 3),
      source: 'Formula 1',
    );
    final loadedUrls = <Uri>[];
    final result = await Formula1NewsRepository.enrichPublishedAt(
      [first, dated, second],
      loader: (url) async {
        loadedUrls.add(url);
        return url == first.url
            ? DateTime.utc(2026, 12, 3, 17, 33)
            : DateTime.utc(2026, 12, 3, 16, 12);
      },
    );

    expect(result[0].publishedAt, DateTime.utc(2026, 12, 3, 17, 33));
    expect(result[1].publishedAt, DateTime.utc(2026, 12, 3));
    expect(result[2].publishedAt, DateTime.utc(2026, 12, 3, 16, 12));
    expect(loadedUrls, [first.url, second.url]);
  });

  test('新闻控制器失败后可重试，并支持强制联网刷新', () async {
    final repository = FakeNewsRepository(error: StateError('offline'));
    final controller = NewsController(repository);
    await controller.load();
    expect(controller.status, NewsLoadStatus.error);
    expect(controller.errorMessage, '新闻加载失败，请稍后重试。');

    repository.error = null;
    await controller.refresh();
    expect(controller.status, NewsLoadStatus.ready);
    expect(controller.articles.single.title, 'Test paddock news');
    expect(repository.callCount, 2);

    await controller.load();
    expect(repository.callCount, 2);
    controller.dispose();
  });

  test('新闻分页追加不同文章并在刷新后重置', () async {
    final repository = FakeNewsRepository(availablePages: 3);
    final controller = NewsController(repository);
    await controller.load();
    expect(controller.articles, hasLength(1));
    expect(controller.hasMore, isTrue);

    await controller.loadMore();
    expect(controller.articles, hasLength(2));
    expect(controller.articles.last.id, 'test-article-2');
    await controller.loadMore();
    expect(controller.articles, hasLength(3));
    expect(controller.hasMore, isFalse);
    await controller.loadMore();
    expect(repository.requestedPages.where((page) => page > 3), isEmpty);

    await controller.refresh();
    expect(controller.articles, hasLength(1));
    expect(controller.hasMore, isTrue);
    controller.dispose();
  });

  test('分页失败保留已有列表并允许重试', () async {
    final repository = FakeNewsRepository(availablePages: 2)
      ..loadMoreError = StateError('offline');
    final controller = NewsController(repository);
    await controller.load();
    await controller.loadMore();
    expect(controller.articles, hasLength(1));
    expect(controller.loadMoreError, isNotNull);
    expect(controller.hasMore, isTrue);

    repository.loadMoreError = null;
    await controller.loadMore();
    expect(controller.articles, hasLength(2));
    expect(controller.loadMoreError, isNull);
    controller.dispose();
  });

  test('分页按文章 ID 和规范化链接去重', () async {
    final controller = NewsController(_DuplicateNewsRepository());
    await controller.load();
    await controller.loadMore();
    expect(controller.articles, hasLength(2));
    expect(controller.articles.map((article) => article.id), ['one', 'two']);
    controller.dispose();
  });
}

NewsArticle _articleWithoutDate(String id) => NewsArticle(
  id: id,
  title: id,
  summary: id,
  url: Uri.parse('https://www.formula1.com/en/latest/article/$id'),
  publishedAt: null,
  source: 'Formula 1',
);

class _DuplicateNewsRepository extends NewsRepository {
  @override
  Future<List<NewsArticle>> fetchLatestNews() async => [_article('one', 1)];

  @override
  Future<NewsFeedPage> fetchNewsPage(int page) async {
    if (page == 1) {
      return NewsFeedPage(articles: await fetchLatestNews(), nextPage: 2);
    }
    return NewsFeedPage(
      articles: [_article('one', 1), _article('two', 2), _article('three', 2)],
      nextPage: null,
    );
  }

  static NewsArticle _article(String id, int urlId) => NewsArticle(
    id: id,
    title: id,
    summary: id,
    url: Uri.parse('https://example.com/news/$urlId/'),
    publishedAt: null,
    source: 'Test',
  );
}

const _feed = '''
<rss><channel><item>
  <title><![CDATA[Verstappen joins Daytona &amp; Le Mans]]></title>
  <link>https://www.autosport.com/f1/news/example/10879912/</link>
  <description><![CDATA[A <b>plain text</b> summary.<br>Keep reading]]></description>
  <guid>10879912</guid>
  <pubDate>Wed, 02 Dec 2026 15:05:09 +0000</pubDate>
  <enclosure url="https://cdn-1.motorsport.com/images/amp/test.jpg" type="image/jpeg" />
</item></channel></rss>
''';

const _officialFeed = '''
<rss><channel><item>
  <title>Official F1 headline</title>
  <description>Official summary.</description>
  <link>https://www.formula1.com/en/latest/article/example</link>
  <guid>https://www.formula1.com/en/latest/article/example</guid>
</item></channel></rss>
''';
