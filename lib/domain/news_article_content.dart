class NewsArticleContent {
  const NewsArticleContent({
    required this.title,
    required this.paragraphs,
    required this.source,
    this.publishedAt,
    this.imageUrl,
  });

  final String title;
  final List<String> paragraphs;
  final String source;
  final DateTime? publishedAt;
  final Uri? imageUrl;

  bool get isEmpty => paragraphs.isEmpty;
}
