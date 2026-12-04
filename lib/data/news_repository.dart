import '../domain/news_article.dart';

class NewsFeedPage {
  const NewsFeedPage({required this.articles, required this.nextPage});

  final List<NewsArticle> articles;
  final int? nextPage;
}

abstract class NewsRepository {
  Future<List<NewsArticle>> fetchLatestNews();

  /// Sources without a verified history endpoint keep the single-page default.
  Future<NewsFeedPage> fetchNewsPage(int page) async {
    if (page != 1) return const NewsFeedPage(articles: [], nextPage: null);
    return NewsFeedPage(articles: await fetchLatestNews(), nextPage: null);
  }

  void dispose() {}
}

class NewsDataException implements Exception {
  const NewsDataException(this.message, [this.cause]);

  final String message;
  final Object? cause;

  @override
  String toString() => message;
}
