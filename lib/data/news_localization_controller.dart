import 'package:flutter/foundation.dart';

import '../domain/news_article.dart';
import 'news_controller.dart';
import 'news_translator.dart';
import 'online_first_translator.dart';

class NewsCardTranslation {
  const NewsCardTranslation({
    this.title,
    this.summary,
    this.isTranslating = false,
    this.failed = false,
    this.failureMessage,
  });

  final String? title;
  final String? summary;
  final bool isTranslating;
  final bool failed;

  /// Why the translation did not happen, when it did not happen.
  final String? failureMessage;
  bool get isComplete => title != null && summary != null;
}

/// Translates list copy sequentially with one translator and caches by article
/// identity and source text. Detail pages always receive the original article.
///
/// The translator is asked to get ready before the first article is
/// translated, because a translation engine that still needs its model
/// cannot produce a Chinese title at all. When the engine stays
/// unavailable, the reason is kept so the reader is told what to do
/// instead of waiting for a translation that never arrives.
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

  /// The engine that translates the list copy.
  ///
  /// Detail pages use the same engine, so the reader gets the same channel
  /// everywhere: the network first, the engine of the device as fallback.
  NewsTranslator get translator => _translator;
  final _states = <String, _TranslationState>{};
  final _queue = <NewsArticle>[];
  final _queuedIds = <String>{};
  final _activeIds = <String>{};
  bool _pumping = false;
  bool _disposed = false;

  /// True once the engine was asked whether it can translate.
  bool _prepared = false;

  /// The reason the engine could not translate, when it could not.
  String? _preparationFailure;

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
      failureMessage: state.failureMessage,
    );
  }

  bool get hasPendingTranslations => _activeIds.isNotEmpty || _queue.isNotEmpty;

  /// True when at least one article has no Chinese copy.
  bool get hasFailures =>
      _preparationFailure != null ||
      _states.values.any((state) => state.failed);

  /// The reason the engine could not translate, when it could not.
  String? get preparationFailure => _preparationFailure;

  /// The translator that can fall back from the network to the device.
  OnlineFirstNewsTranslator? get _onlineTranslator {
    final translator = _translator;
    return translator is OnlineFirstNewsTranslator ? translator : null;
  }

  /// True when the Chinese copy comes from the engine of the device because
  /// the network was not there.
  bool get isOfflineTranslation => _onlineTranslator?.isOffline ?? false;

  /// Why the network was not used, when it was not used.
  String? get networkFailure => _onlineTranslator?.networkFailure;

  /// Why the service of the network did not answer with a translation.
  String? get serviceFailure => _onlineTranslator?.serviceFailure;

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

  /// Asks the engine to get ready and remembers whether it can.
  Future<void> _prepare() async {
    if (_prepared) return;
    try {
      await _translator.prepare();
      _preparationFailure = null;
    } on NewsTranslationException catch (error) {
      _preparationFailure = error.message;
    } on Object {
      _preparationFailure = '翻译引擎暂不可用，请稍后重试。';
    }
    _prepared = true;
  }

  Future<void> _pumpQueue() async {
    _pumping = true;
    await _prepare();
    if (_disposed) {
      _pumping = false;
      return;
    }
    final preparationFailure = _preparationFailure;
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
      if (preparationFailure != null) {
        // The engine cannot translate at all, so the article is
        // marked as untranslated with the reason, and the queue
        // waits for the reader to ask for a retry.
        state.failed = true;
        state.failureMessage = preparationFailure;
        _activeIds.remove(article.id);
        notifyListeners();
        continue;
      }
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
        state.failureMessage = null;
      } on NewsTranslationException catch (error) {
        if (!_disposed) {
          state.failed = true;
          state.failureMessage = error.message;
        }
      } on Object {
        if (!_disposed) {
          state.failed = true;
          state.failureMessage = '中文译文暂不可用，已保留英文原文。';
        }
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

  /// Asks the engine for the Chinese copy of one article again.
  ///
  /// The reader uses this when the model of the device was missing
  /// and has been downloaded since the last attempt.
  void retry(NewsArticle article) {
    if (_disposed) return;
    final state = _states[article.id];
    if (state != null && state.matches(article)) {
      state.failed = false;
      state.failureMessage = null;
      state.title = null;
      state.summary = null;
    }
    _prepared = false;
    _preparationFailure = null;
    _queue.removeWhere((item) => item.id == article.id);
    _queuedIds.remove(article.id);
    notifyListeners();
    _scheduleTranslations();
  }

  /// Asks the engine for the Chinese copy of every article again.
  void retryAll() {
    if (_disposed) return;
    for (final state in _states.values) {
      state.failed = false;
      state.failureMessage = null;
      state.title = null;
      state.summary = null;
    }
    _prepared = false;
    _preparationFailure = null;
    _queue.clear();
    _queuedIds.clear();
    notifyListeners();
    _scheduleTranslations();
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
  String? failureMessage;

  bool matches(NewsArticle article) =>
      article.title == originalTitle && article.summary == originalSummary;
  bool get isComplete => title != null && summary != null;
}