import 'package:apex_radio/data/news_controller.dart';
import 'package:apex_radio/data/news_localization_controller.dart';
import 'package:apex_radio/data/news_repository.dart';
import 'package:apex_radio/data/news_translator.dart';
import 'package:apex_radio/domain/news_article.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_services.dart';

/// The translator is asked whether it can translate before the first
/// article is translated, so a missing model is told to the reader
/// instead of leaving the card without Chinese copy for ever.
void main() {
  final now = DateTime.utc(2026, 12, 2, 12);

  NewsArticle article({required String id, required String title}) {
    return NewsArticle(
      id: id,
      title: title,
      summary: 'Summary of $title',
      url: Uri.parse('https://example.com/$id'),
      publishedAt: now,
      source: 'Formula 1',
      corroboratingSources: 2,
      crossChecked: true,
    );
  }

  test('翻译引擎未就绪时告诉读者原因，并允许重试', () async {
    final translator = _UnpreparedTranslator();
    final controller = NewsController(
      _FakeNewsRepository([article(id: 'f1-1', title: 'Race report')]),
    );
    final localization = NewsLocalizationController(
      controller,
      translator: translator,
    );
    addTearDown(localization.dispose);

    await controller.load();
    await Future<void>.delayed(Duration.zero);

    expect(translator.prepareCount, 1);
    expect(localization.hasFailures, isTrue);
    expect(localization.preparationFailure, isNotNull);
    expect(
      localization.preparationFailure,
      NewsTranslationMessages.modelUnavailable,
    );
    // The wording names the real cause. It must not send a reader whose
    // connection works to check the network again.
    expect(NewsTranslationMessages.modelUnavailable, contains('翻译服务'));
    expect(
      NewsTranslationMessages.modelUnavailable,
      isNot(contains('请联网后重试')),
    );

    final translation = localization.translationFor(
      controller.articles.first,
    );
    expect(translation.failed, isTrue);
    expect(translation.failureMessage, isNotNull);

    // The reader asks again after the model is on the device.
    translator.ready = true;
    localization.retry(controller.articles.first);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    expect(translator.prepareCount, 2);
    expect(
      localization.translationFor(controller.articles.first).title,
      isNotNull,
    );
  });

  test('翻译引擎就绪时中英文对照', () async {
    final controller = NewsController(
      _FakeNewsRepository([article(id: 'f1-1', title: 'Race report')]),
    );
    final localization = NewsLocalizationController(
      controller,
      translator: FakeNewsTranslator(),
    );
    addTearDown(localization.dispose);

    await controller.load();
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    final translation = localization.translationFor(controller.articles.first);
    expect(translation.title, '中文：Race report');
    expect(translation.failed, isFalse);
  });
}

/// A translator whose engine cannot translate until it is ready.
class _UnpreparedTranslator implements NewsTranslator {
  int prepareCount = 0;
  bool ready = false;

  @override
  Future<void> prepare() async {
    prepareCount++;
    if (ready) return;
    throw const NewsTranslationException(
      NewsTranslationFailure.modelUnavailable,
      NewsTranslationMessages.modelUnavailable,
    );
  }

  @override
  Future<String> translate(String text) async => '中文：$text';

  @override
  void close() {}
}

/// A source that answers with a fixed list of articles.
class _FakeNewsRepository implements NewsRepository {
  _FakeNewsRepository(this.articles);

  final List<NewsArticle> articles;

  @override
  Future<List<NewsArticle>> fetchLatestNews() async => articles;

  @override
  Future<NewsFeedPage> fetchNewsPage(int page) async =>
      NewsFeedPage(articles: articles, nextPage: null);

  @override
  void dispose() {}
}