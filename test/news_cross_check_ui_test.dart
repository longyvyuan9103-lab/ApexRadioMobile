import 'package:apex_radio/data/news_controller.dart';
import 'package:apex_radio/data/news_localization_controller.dart';
import 'package:apex_radio/data/news_repository.dart';
import 'package:apex_radio/data/news_translator.dart';
import 'package:apex_radio/data/translation_settings.dart';
import 'package:apex_radio/domain/news_article.dart';
import 'package:apex_radio/pages/news_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_services.dart';

/// The news list stays out of the way.
///
/// Every article is listed and the state of the cross-check is a small
/// tag on the card. There is no summary, no dialog and no fold, because
/// the reader does not need them and was annoyed by them.
void main() {
  final now = DateTime.utc(2026, 12, 2, 12);

  NewsArticle article({
    required String id,
    required String title,
    required bool crossChecked,
  }) {
    return NewsArticle(
      id: id,
      title: title,
      summary: 'Summary of $title',
      url: Uri.parse('https://example.com/$id'),
      publishedAt: now,
      source: 'Formula 1',
      corroboratingSources: crossChecked ? 2 : 1,
      crossChecked: crossChecked,
    );
  }

  Future<NewsController> pumpNews(
    WidgetTester tester,
    List<NewsArticle> articles, {
    NewsController? controller,
    NewsTranslator? translator,
    TranslationSettingsController? translationSettings,
  }) async {
    final news = controller ?? NewsController(_FakeNewsRepository(articles));
    final localization = NewsLocalizationController(
      news,
      translator: translator ?? FakeNewsTranslator(),
    );
    addTearDown(localization.dispose);
    await news.load();
    await tester.pumpWidget(
      MaterialApp(
        home: NewsPage(
          controller: news,
          localizationController: localization,
          translationSettings: translationSettings,
        ),
      ),
    );
    await tester.pumpAndSettle();
    return news;
  }

  testWidgets('主列表平铺全部新闻，未核实的仍可阅读', (tester) async {
    await pumpNews(tester, [
      article(id: 'f1-1', title: '已核实新闻', crossChecked: true),
      article(id: 'f1-2', title: '单一来源新闻', crossChecked: false),
    ]);

    expect(find.byKey(const Key('news-card-title-f1-1')), findsOneWidget);
    expect(find.byKey(const Key('news-card-title-f1-2')), findsOneWidget);
    expect(find.byKey(const Key('news-single-source-section')), findsNothing);
    expect(find.byKey(const Key('news-single-source-tile')), findsNothing);
  });

  testWidgets('没有汇总条、说明弹窗与折叠区', (tester) async {
    await pumpNews(tester, [
      article(id: 'f1-1', title: '已核实新闻', crossChecked: true),
      article(id: 'f1-2', title: '单一来源新闻', crossChecked: false),
    ]);

    expect(find.byKey(const Key('news-crosscheck-summary')), findsNothing);
    expect(find.byKey(const Key('news-crosscheck-dialog')), findsNothing);
    expect(find.byKey(const Key('news-crosscheck-notice-confirm')), findsNothing);
  });

  testWidgets('卡片上只有一个小标签说明核实状态', (tester) async {
    await pumpNews(tester, [
      article(id: 'f1-1', title: '已核实新闻', crossChecked: true),
      article(id: 'f1-2', title: '单一来源新闻', crossChecked: false),
    ]);

    expect(find.byKey(const Key('news-card-unverified-tag-f1-2')), findsOneWidget);
    expect(find.byKey(const Key('news-card-verified-tag-f1-1')), findsOneWidget);
    expect(find.text('已核实'), findsOneWidget);
    expect(find.text('未验证'), findsOneWidget);
  });

  testWidgets('中文译文与英文原文同时显示', (tester) async {
    await pumpNews(tester, [
      article(id: 'f1-1', title: 'Verstappen wins the Grand Prix', crossChecked: true),
    ]);

    expect(find.byKey(const Key('news-card-title-f1-1')), findsOneWidget);
    expect(
      find.byKey(const Key('news-card-title-english-f1-1')),
      findsOneWidget,
    );
    expect(find.text('Verstappen wins the Grand Prix'), findsOneWidget);

    // A translation that did not happen tells the reason on the card and
    // leads to the settings of the translation. The card is checked at
    // the width of a phone, so the copy cannot overflow.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    final settings = TranslationSettingsController(
      store: InMemoryTranslationSettingsStore(),
    );
    addTearDown(settings.dispose);

    await pumpNews(
      tester,
      [
        article(
          id: 'f1-1',
          title: 'Verstappen wins the Grand Prix',
          crossChecked: true,
        ),
      ],
      translator: _FailingTranslator(),
      translationSettings: settings,
    );

    expect(
      find.byKey(const Key('news-card-translation-failed-f1-1')),
      findsOneWidget,
    );
    expect(find.textContaining('缺少翻译服务'), findsOneWidget);
    expect(
      find.byKey(const Key('news-card-translation-settings-f1-1')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('news-card-translation-retry-f1-1')),
      findsOneWidget,
    );
  });
}

/// The engine that cannot translate, so the card shows the reason.
class _FailingTranslator implements NewsTranslator {
  @override
  Future<void> prepare() async {
    throw const NewsTranslationException(
      NewsTranslationFailure.modelUnavailable,
      NewsTranslationMessages.modelUnavailable,
    );
  }

  @override
  Future<String> translate(String text) async {
    throw const NewsTranslationException(
      NewsTranslationFailure.modelUnavailable,
      NewsTranslationMessages.modelUnavailable,
    );
  }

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