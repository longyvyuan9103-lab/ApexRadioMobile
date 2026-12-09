/// Cross-checking of the news of several sources.
///
/// A single source can be wrong, can be late or can be unavailable. When two
/// independent sources report the same event, the event is much harder to
/// get wrong, so the application marks it as cross-checked and shows it
/// first. An article that only one source reports stays in the list, but it
/// is marked as single-source so the user can see how much trust it has.
library;

import 'news_article.dart';

/// The words that carry no event information and are dropped before two
/// titles are compared.
const Set<String> _stopWords = <String>{
  'the',
  'a',
  'an',
  'of',
  'to',
  'in',
  'on',
  'for',
  'and',
  'with',
  'at',
  'as',
  'by',
  'from',
  'after',
  'over',
  'new',
  'is',
  'are',
  'was',
  'were',
  'be',
  'up',
  'out',
  'it',
  'its',
  'this',
  'that',
};

/// Everything that is not a letter or a digit separates two words.
final RegExp _separator = RegExp(
  r'[^a-z0-9\u00c0-\u024f\u0370-\u04ff\u3040-\u30ff\u4e00-\u9fff\uac00-\ud7af]+',
);

/// A number is never a part of an event name.
final RegExp _numeric = RegExp(r'^[0-9]+$');

/// The longest distance between two reports of one event.
const Duration _eventWindow = Duration(days: 3);

/// The share of the shorter title that has to be shared for two reports to
/// describe the same event.
const double _sameEventOverlap = 0.6;

/// The share that is needed when one of the two reports has no time.
const double _sameEventOverlapWithoutTime = 0.75;

/// One event that the sources report.
class NewsEventCluster {
  const NewsEventCluster({required this.articles});

  /// The articles that report this event.
  final List<NewsArticle> articles;

  /// The distinct source names that reported this event.
  ///
  /// The name of a source is the name of the article, so a source that
  /// reports two articles of one event is still counted once.
  List<String> get sources {
    final result = <String>[];
    for (final article in articles) {
      if (!result.contains(article.source)) result.add(article.source);
    }
    return List<String>.unmodifiable(result);
  }

  /// True when more than one source reported the event.
  bool get isVerified => sources.length > 1;

  /// The article the list shows first, the one with the newest time.
  NewsArticle get lead => articles.first;
}

/// Groups the articles that report the same event.
///
/// Two articles describe the same event when their titles talk about the
/// same words:
///
/// * The title is lowercased, everything that is not a letter or a digit
///   becomes a space, the stop words are dropped, the words shorter than
///   three characters are dropped and the words that are only numbers are
///   dropped.
/// * The overlap of the two word sets has to reach 0.6. The overlap is the
///   share of the shorter title that is also in the longer one, so a short
///   title that is fully covered by a long one is the same event.
/// * When both articles know when they were published, the two reports have
///   to be at most three days apart. Two articles that talk about the same
///   words three weeks later are two different events.
/// * When one of the two articles has no time, the words have to overlap
///   even more (0.75) and there is no time limit, because there is nothing
///   to compare the times with.
/// * Only articles of different sources are merged. Two articles of one
///   source never describe a cross-checked event, so they stay in separate
///   clusters.
///
/// The clusters are returned with the newest event first, and the articles
/// of a cluster are returned with the newest article first. The input list
/// is never changed.
List<NewsEventCluster> clusterNewsEvents(List<NewsArticle> articles) {
  if (articles.isEmpty) return const <NewsEventCluster>[];
  final words = <NewsArticle, Set<String>>{
    for (final article in articles) article: _wordsOf(article.title),
  };
  final groups = <List<NewsArticle>>[];
  for (final article in articles) {
    var merged = false;
    for (final group in groups) {
      final matches = group.any(
        (member) =>
            member.source != article.source &&
            _reportsSameEvent(member, article, words),
      );
      if (!matches) continue;
      group.add(article);
      merged = true;
      break;
    }
    if (!merged) groups.add(<NewsArticle>[article]);
  }
  final clusters = <NewsEventCluster>[
    for (final group in groups)
      NewsEventCluster(
        articles: List<NewsArticle>.unmodifiable(_newestFirst(group)),
      ),
  ];
  clusters.sort((a, b) => _compareTimes(_newestOf(a), _newestOf(b)));
  return List<NewsEventCluster>.unmodifiable(clusters);
}

/// The words of [title] that can identify an event.
Set<String> _wordsOf(String title) {
  final result = <String>{};
  final text = title.toLowerCase().replaceAll(_separator, ' ');
  for (final word in text.split(' ')) {
    if (word.length < 3) continue;
    if (_stopWords.contains(word)) continue;
    if (_numeric.hasMatch(word)) continue;
    result.add(word);
  }
  return result;
}

/// The share of the shorter title that is also in the longer one.
double _overlap(Set<String> left, Set<String> right) {
  if (left.isEmpty || right.isEmpty) return 0;
  var shared = 0;
  for (final word in left) {
    if (right.contains(word)) shared++;
  }
  final shorter = left.length < right.length ? left.length : right.length;
  return shared / shorter;
}

/// True when [left] and [right] report the same event.
bool _reportsSameEvent(
  NewsArticle left,
  NewsArticle right,
  Map<NewsArticle, Set<String>> words,
) {
  final overlap = _overlap(words[left]!, words[right]!);
  final leftTime = left.publishedAt;
  final rightTime = right.publishedAt;
  if (leftTime == null || rightTime == null) {
    return overlap >= _sameEventOverlapWithoutTime;
  }
  if (leftTime.difference(rightTime).abs() > _eventWindow) return false;
  return overlap >= _sameEventOverlap;
}

/// The articles of [group], the newest first.
List<NewsArticle> _newestFirst(List<NewsArticle> group) {
  final order = <NewsArticle, int>{
    for (var index = 0; index < group.length; index++) group[index]: index,
  };
  final result = List<NewsArticle>.of(group);
  result.sort((a, b) {
    final byTime = _compareTimes(a.publishedAt, b.publishedAt);
    if (byTime != 0) return byTime;
    return order[a]!.compareTo(order[b]!);
  });
  return result;
}

/// The newest time of a cluster, or null when no article has one.
DateTime? _newestOf(NewsEventCluster cluster) {
  for (final article in cluster.articles) {
    final publishedAt = article.publishedAt;
    if (publishedAt != null) return publishedAt;
  }
  return null;
}

/// Compares two times, the newest first and the unknown ones last.
int _compareTimes(DateTime? left, DateTime? right) {
  if (left == null && right == null) return 0;
  if (left == null) return 1;
  if (right == null) return -1;
  return right.compareTo(left);
}
