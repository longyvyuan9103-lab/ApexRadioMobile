import '../domain/news_agreement.dart';
import '../domain/news_article.dart';
import 'autosport/autosport_news_repository.dart';
import 'formula1/formula1_news_repository.dart';
import 'news_repository.dart';

/// The news of more than one source.
///
/// The application does not trust a single source. The official Formula 1
/// listing and the Autosport feed are two independent sources that report
/// the same events in their own words. Every article of the primary source
/// is compared with the articles of the secondary source, and an article
/// that the other source also reported is marked as cross-checked.
///
/// An article that only one source reported is not thrown away. It stays in
/// the list, but it is marked as single-source so the user can see that only
/// one source reported it.
///
/// One source failing does not stop the news: the articles of the other
/// source are still shown, only without the cross-check. When both sources
/// fail, the error of the primary source is reported.
class MultiSourceNewsRepository implements NewsRepository {
  MultiSourceNewsRepository({
    NewsRepository? primary,
    NewsRepository? secondary,
  }) : _primary = primary ?? Formula1NewsRepository(),
       _secondary = secondary ?? AutosportNewsRepository();

  /// The name of the primary source in the cross-check.
  static const primarySourceName = 'Formula 1';

  /// The name of the secondary source in the cross-check.
  static const secondarySourceName = 'Autosport';

  final NewsRepository _primary;
  final NewsRepository _secondary;

  @override
  Future<List<NewsArticle>> fetchLatestNews() async {
    final page = await fetchNewsPage(1);
    return page.articles;
  }

  @override
  Future<NewsFeedPage> fetchNewsPage(int page) async {
    final results = await Future.wait([
      _read(_primary, page),
      _read(_secondary, 1),
    ]);
    final primary = results[0];
    final secondary = results[1];
    if (primary.failed && secondary.failed) {
      throw _asDataException(primary.error!);
    }

    // Every article is named after the source it was read from here, so the
    // two sources are always told apart, even when an injected source
    // publishes articles under a name of its own.
    final combined = <NewsArticle>[
      for (final article in primary.page?.articles ?? const <NewsArticle>[])
        _named(article, primarySourceName),
      for (final article in secondary.page?.articles ?? const <NewsArticle>[])
        _named(article, secondarySourceName),
    ];

    // The clustering compares the articles of the two sources, and every
    // article of a cluster learns how many sources reported the event.
    final clusters = clusterNewsEvents(combined);
    final marked = <NewsArticle>[];
    for (final cluster in clusters) {
      final corroboratingSources = cluster.sources.length;
      for (final article in cluster.articles) {
        marked.add(
          _crossChecked(
            article,
            corroboratingSources: corroboratingSources,
            crossChecked: corroboratingSources > 1,
          ),
        );
      }
    }

    final sorted = List<NewsArticle>.of(marked)
      ..sort((a, b) => _comparePublished(a.publishedAt, b.publishedAt));
    final articles = _deduplicate(sorted);

    return NewsFeedPage(
      articles: articles,
      nextPage: _nextPage(primary, secondary),
    );
  }

  /// The cursor of the next page.
  ///
  /// The primary source is the one that has pages. The cursor is only
  /// offered when the secondary source took part in the page, because a
  /// page that only one source reported cannot be cross-checked any
  /// further. When the secondary source failed, the cursor of the primary
  /// source is kept as it is, so the user can still read more news.
  int? _nextPage(_SourceRead primary, _SourceRead secondary) {
    final primaryNext = primary.page?.nextPage;
    if (secondary.failed) return primaryNext;
    final secondaryArticles =
        secondary.page?.articles ?? const <NewsArticle>[];
    return secondaryArticles.isEmpty ? null : primaryNext;
  }

  /// Reads one source, keeping the error instead of throwing it.
  Future<_SourceRead> _read(NewsRepository repository, int page) async {
    try {
      return _SourceRead.success(await repository.fetchNewsPage(page));
    } on Object catch (error) {
      return _SourceRead.failure(error);
    }
  }

  /// A copy of [article] that is published by [source].
  static NewsArticle _named(NewsArticle article, String source) {
    return NewsArticle(
      id: article.id,
      title: article.title,
      summary: article.summary,
      url: article.url,
      publishedAt: article.publishedAt,
      source: source,
      imageUrl: article.imageUrl,
    );
  }

  /// A copy of [article] that knows how many sources reported its event.
  static NewsArticle _crossChecked(
    NewsArticle article, {
    required int corroboratingSources,
    required bool crossChecked,
  }) {
    return NewsArticle(
      id: article.id,
      title: article.title,
      summary: article.summary,
      url: article.url,
      publishedAt: article.publishedAt,
      source: article.source,
      imageUrl: article.imageUrl,
      corroboratingSources: corroboratingSources,
      crossChecked: crossChecked,
    );
  }

  /// Removes the articles that appear twice, by identity and by address.
  static List<NewsArticle> _deduplicate(List<NewsArticle> articles) {
    final result = <NewsArticle>[];
    final ids = <String>{};
    final urls = <String>{};
    for (final article in articles) {
      if (!ids.add(article.id)) continue;
      if (!urls.add(_normalizedUrl(article.url))) continue;
      result.add(article);
    }
    return List<NewsArticle>.unmodifiable(result);
  }

  /// The address of an article without the parts that change.
  static String _normalizedUrl(Uri uri) {
    final path = uri.path.length > 1 && uri.path.endsWith('/')
        ? uri.path.substring(0, uri.path.length - 1)
        : uri.path;
    return uri.replace(path: path, query: null, fragment: null).toString();
  }

  /// The newest article first, the articles without a time last.
  static int _comparePublished(DateTime? left, DateTime? right) {
    if (left == null && right == null) return 0;
    if (left == null) return 1;
    if (right == null) return -1;
    return right.compareTo(left);
  }

  /// The error of the primary source, as a news error.
  static NewsDataException _asDataException(Object error) {
    if (error is NewsDataException) return error;
    return NewsDataException('新闻来源暂时不可用。', error);
  }

  @override
  void dispose() {
    _primary.dispose();
    _secondary.dispose();
  }
}

/// The result of reading one source.
class _SourceRead {
  const _SourceRead.success(this.page)
    : error = null,
      failed = false;

  const _SourceRead.failure(this.error)
    : page = null,
      failed = true;

  /// The page of the source, or null when the source failed.
  final NewsFeedPage? page;

  /// The error of the source, or null when it did not fail.
  final Object? error;

  /// True when the source could not be read.
  final bool failed;
}
