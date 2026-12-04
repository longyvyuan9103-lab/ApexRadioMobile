import 'package:flutter/foundation.dart';

import '../domain/news_article.dart';
import 'news_controller.dart';
import 'news_translator.dart';

class NewsCardTranslation {
  const NewsCardTranslation({
    this.title,
    this.summary,
    this.isTranslating = false,
    this.failed = false,
  });

  final String? title;
  final String? summary;
  final bool isTranslating;
  final bool failed;
  bool get isComplete => title != null && summary != null;
}

/// Translates list copy sequentially with one translator and caches by article
/// identity and source text. Detail pages always receive the original article.
class NewsLocalizationController extends ChangeNotifier {
  NewsLocalizationController(this._newsController, {NewsTranslator? translator})
    : _translator = translator ?? F1NewsTranslator(),
      _ownsTranslator = translator == null {
    _newsController.addListener(_scheduleTranslations);
    _scheduleTranslations();
  }

  final NewsController _newsController;
  final NewsTranslator _translator;
  final bool _ownsTranslator;
  final _states = <String, _TranslationState>{};
  final _queue = <NewsArticle>[];
  final _queuedIds = <String>{};
  final _activeIds = <String>{};
  bool _pumping = false;
  bool _disposed = false;

  NewsCardTranslation translationFor(NewsArticle article) {
    final state = _states[article.id];
    if (state == null || !state.matches(article)) {
      return const NewsCardTranslation();
    }
    return NewsCardTranslation(
      title: state.title,
      summary: state.summary,
      isTranslating: _activeIds.contains(article.id),
      failed: state.failed,
    );
  }

  bool get hasPendingTranslations => _activeIds.isNotEmpty || _queue.isNotEmpty;
  bool get hasFailures => _states.values.any((state) => state.failed);

  void _scheduleTranslations() {
    if (_disposed) return;
    final articles = _newsController.articles;
    final byId = {for (final article in articles) article.id: article};
    _states.removeWhere((id, state) {
      final article = byId[id];
      return article == null || !state.matches(article);
    });
    for (final article in articles) {
      final state = _states[article.id];
      if (_activeIds.contains(article.id) ||
          _queuedIds.contains(article.id) ||
          (state != null && state.isComplete && !state.failed)) {
        continue;
      }
      _queue.add(article);
      _queuedIds.add(article.id);
    }
    if (!_pumping) _pumpQueue();
  }

  Future<void> _pumpQueue() async {
    _pumping = true;
    while (!_disposed && _queue.isNotEmpty) {
      final article = _queue.removeAt(0);
      _queuedIds.remove(article.id);
      final current = _newsController.articles
          .where((item) => item.id == article.id)
          .firstOrNull;
      if (current == null || !_sameCopy(article, current)) continue;
      _activeIds.add(article.id);
      final state = _TranslationState(current);
      _states[article.id] = state;
      notifyListeners();
      try {
        final title = await _translator.translate(current.title);
        if (_disposed) return;
        final latest = _latest(current);
        if (latest == null) continue;
        state.title = title;
        notifyListeners();
        final summary = current.summary.trim().isEmpty
            ? ''
            : await _translator.translate(current.summary);
        if (_disposed) return;
        if (_latest(current) == null) continue;
        state.summary = summary;
        state.failed = false;
      } on Object {
        if (!_disposed) state.failed = true;
      } finally {
        if (!_disposed) {
          _activeIds.remove(article.id);
          notifyListeners();
        }
      }
    }
    if (!_disposed) {
      _pumping = false;
      notifyListeners();
    }
  }

  NewsArticle? _latest(NewsArticle expected) {
    final latest = _newsController.articles
        .where((article) => article.id == expected.id)
        .firstOrNull;
    return latest != null && _sameCopy(expected, latest) ? latest : null;
  }

  static bool _sameCopy(NewsArticle a, NewsArticle b) =>
      a.title == b.title && a.summary == b.summary;

  @override
  void dispose() {
    _disposed = true;
    _newsController.removeListener(_scheduleTranslations);
    _queue.clear();
    if (_ownsTranslator) _translator.close();
    super.dispose();
  }
}

class _TranslationState {
  _TranslationState(NewsArticle article)
    : originalTitle = article.title,
      originalSummary = article.summary;

  final String originalTitle;
  final String originalSummary;
  String? title;
  String? summary;
  bool failed = false;

  bool matches(NewsArticle article) =>
      article.title == originalTitle && article.summary == originalSummary;
  bool get isComplete => title != null && summary != null;
}
