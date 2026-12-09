import 'package:flutter/foundation.dart';

import '../domain/news_article.dart';
import 'news_repository.dart';

enum NewsLoadStatus { initial, loading, ready, error }

class NewsController extends ChangeNotifier {
  NewsController(this._repository);

  final NewsRepository _repository;
  NewsLoadStatus _status = NewsLoadStatus.initial;
  List<NewsArticle> _articles = const [];
  DateTime? _fetchedAt;
  String? _errorMessage;
  String? _loadMoreError;
  int? _nextPage;
  bool _isLoadingMore = false;
  int _generation = 0;
  bool _disposed = false;

  NewsLoadStatus get status => _status;
  List<NewsArticle> get articles => _articles;

  /// The articles more than one source reported.
  ///
  /// The application does not publish a news item that only one source
  /// reported, because a single source can be wrong and the reader has no
  /// way to tell. These articles are the ones the main list shows.
  List<NewsArticle> get crossCheckedArticles => [
    for (final article in _articles)
      if (article.crossChecked) article,
  ];

  /// The articles only one source reported.
  ///
  /// They are not thrown away: they stay in the application and are shown in
  /// a separate section that says how many sources reported them.
  List<NewsArticle> get singleSourceArticles => [
    for (final article in _articles)
      if (!article.crossChecked) article,
  ];

  /// The names of the sources that reported the news.
  Set<String> get sources => {
    for (final article in _articles) article.source,
  };
  DateTime? get fetchedAt => _fetchedAt;
  String? get errorMessage => _errorMessage;
  String? get loadMoreError => _loadMoreError;
  bool get isLoading => _status == NewsLoadStatus.loading;
  bool get isLoadingMore => _isLoadingMore;
  bool get hasMore => _nextPage != null;

  Future<void> load({bool force = false}) async {
    if (isLoading || (!force && _articles.isNotEmpty) || _disposed) return;
    final generation = ++_generation;
    _status = NewsLoadStatus.loading;
    _errorMessage = null;
    _loadMoreError = null;
    notifyListeners();
    try {
      final result = await _repository.fetchNewsPage(1);
      if (_disposed || generation != _generation) return;
      _articles = List.unmodifiable(_deduplicate(result.articles));
      _nextPage = result.nextPage;
      _fetchedAt = DateTime.now();
      _status = NewsLoadStatus.ready;
    } on NewsDataException catch (error) {
      if (_disposed || generation != _generation) return;
      _status = NewsLoadStatus.error;
      _errorMessage = error.message;
    } on Object {
      if (_disposed || generation != _generation) return;
      _status = NewsLoadStatus.error;
      _errorMessage = '新闻加载失败，请稍后重试。';
    }
    notifyListeners();
  }

  Future<void> refresh() => load(force: true);

  Future<void> loadMore() async {
    final page = _nextPage;
    if (_disposed || isLoading || _isLoadingMore || page == null || page < 2) {
      return;
    }
    final generation = _generation;
    _isLoadingMore = true;
    _loadMoreError = null;
    notifyListeners();
    try {
      final result = await _repository.fetchNewsPage(page);
      if (_disposed || generation != _generation) return;
      _articles = List.unmodifiable(
        _deduplicate([..._articles, ...result.articles]),
      );
      _nextPage = result.nextPage;
    } on NewsDataException catch (error) {
      if (_disposed || generation != _generation) return;
      _loadMoreError = error.message;
    } on Object {
      if (_disposed || generation != _generation) return;
      _loadMoreError = '更多新闻加载失败，请继续上滑重试。';
    }
    if (!_disposed && generation == _generation) {
      _isLoadingMore = false;
      notifyListeners();
    }
  }

  static List<NewsArticle> _deduplicate(Iterable<NewsArticle> source) {
    final result = <NewsArticle>[];
    final ids = <String>{};
    final urls = <String>{};
    for (final article in source) {
      final url = _normalizedUrl(article.url);
      if (ids.contains(article.id) || urls.contains(url)) continue;
      ids.add(article.id);
      urls.add(url);
      result.add(article);
    }
    return result;
  }

  static String _normalizedUrl(Uri uri) {
    final path = uri.path.length > 1 && uri.path.endsWith('/')
        ? uri.path.substring(0, uri.path.length - 1)
        : uri.path;
    return uri.replace(path: path, query: null, fragment: null).toString();
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    _repository.dispose();
    super.dispose();
  }
}
