import '../domain/news_article.dart';
import '../domain/news_article_content.dart';

abstract class NewsArticleRepository {
  Future<NewsArticleContent> fetchArticle(NewsArticle article);

  void dispose() {}
}
