import '../core/time_format.dart';

class NewsArticle {
  const NewsArticle({
    required this.id,
    required this.title,
    required this.summary,
    required this.url,
    required this.publishedAt,
    required this.source,
    this.imageUrl,
    this.corroboratingSources = 1,
    this.crossChecked = false,
  });

  final String id;
  final String title;
  final String summary;
  final Uri url;
  final DateTime? publishedAt;
  final String source;
  final Uri? imageUrl;

  /// How many distinct sources reported the same event.
  ///
  /// One means that only this source reported the event, so the article is
  /// not cross-checked.
  final int corroboratingSources;

  /// True when more than one source reported the same event.
  final bool crossChecked;

  String get dateLabel {
    final value = publishedAt?.toLocal();
    if (value == null) return '发布时间未知';
    return '${value.month}月${value.day}日 ${formatClockTime(value)}';
  }

  /// A copy of this article with another time.
  ///
  /// The cross-check state of the article is kept, because the sources that
  /// reported the event do not change when the time changes.
  NewsArticle copyWith({DateTime? publishedAt}) {
    return NewsArticle(
      id: id,
      title: title,
      summary: summary,
      url: url,
      publishedAt: publishedAt ?? this.publishedAt,
      source: source,
      imageUrl: imageUrl,
      corroboratingSources: corroboratingSources,
      crossChecked: crossChecked,
    );
  }
}
