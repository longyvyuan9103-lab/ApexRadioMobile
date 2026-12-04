class NewsArticle {
  const NewsArticle({
    required this.id,
    required this.title,
    required this.summary,
    required this.url,
    required this.publishedAt,
    required this.source,
    this.imageUrl,
  });

  final String id;
  final String title;
  final String summary;
  final Uri url;
  final DateTime? publishedAt;
  final String source;
  final Uri? imageUrl;

  String get dateLabel {
    final value = publishedAt?.toLocal();
    if (value == null) return '发布时间未知';
    final hour = value.hour.toString().padLeft(2, '0');
    final minute = value.minute.toString().padLeft(2, '0');
    return '${value.month}月${value.day}日 $hour:$minute';
  }
}
