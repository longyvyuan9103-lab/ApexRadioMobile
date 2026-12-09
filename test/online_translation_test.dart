import 'package:apex_radio/data/news_controller.dart';
import 'package:apex_radio/data/news_localization_controller.dart';
import 'package:apex_radio/data/news_repository.dart';
import 'package:apex_radio/data/news_translator.dart';
import 'package:apex_radio/data/network_status.dart';
import 'package:apex_radio/data/online_first_translator.dart';
import 'package:apex_radio/data/online_translation.dart';
import 'package:apex_radio/data/translation_settings.dart';
import 'package:apex_radio/domain/news_article.dart';
import 'package:apex_radio/pages/news_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// The translation uses the network first and falls back to the device.
///
/// The service of the network is replaced, so the test never touches the
/// network and can say exactly when the device has to take over.
void main() {
  final now = DateTime.utc(2026, 12, 2, 12);

  NewsArticle article() {
    return NewsArticle(
      id: 'f1-1',
      title: 'Verstappen wins the Grand Prix',
      summary: 'A summary of the race.',
      url: Uri.parse('https://example.com/f1-1'),
      publishedAt: now,
      source: 'Formula 1',
    );
  }

  test('联网通道失败时改用设备端翻译并记下原因', () async {
    final settings = TranslationSettingsController(
      store: InMemoryTranslationSettingsStore(),
    );
    addTearDown(settings.dispose);
    final offline = _DeviceTranslator();
    final translator = OnlineFirstNewsTranslator(
      settings: settings,
      offline: offline,
      networkStatus: NetworkStatusService(probe: (host) async => true),
      clientFactory: (current) => _BrokenOnlineTranslator(),
    );

    await translator.prepare();
    final result = await translator.translate('Race report');

    expect(result, '设备端：Race report');
    expect(translator.isOffline, isTrue);
    expect(translator.networkFailure, isNotNull);
  });

  test('联网通道可用时直接使用联网译文', () async {
    final settings = TranslationSettingsController(
      store: InMemoryTranslationSettingsStore(),
    );
    addTearDown(settings.dispose);
    final translator = OnlineFirstNewsTranslator(
      settings: settings,
      offline: _DeviceTranslator(),
      clientFactory: (current) => _WorkingOnlineTranslator(),
    );

    final result = await translator.translate('Race report');

    expect(result, '联网：Race report');
    expect(translator.isOffline, isFalse);
    expect(translator.networkFailure, isNull);
  });

  testWidgets('断网时进入新闻页弹出已切换成离线机翻的提示', (tester) async {
    final service = NetworkStatusService(probe: (host) async => false);
    addTearDown(service.dispose);
    await service.check();
    final news = NewsController(_FakeNewsRepository([article()]));
    addTearDown(news.dispose);
    final localization = NewsLocalizationController(
      news,
      translator: _DeviceTranslator(),
    );
    addTearDown(localization.dispose);
    await news.load();

    await tester.pumpWidget(
      MaterialApp(
        home: NewsPage(
          controller: news,
          localizationController: localization,
          networkStatusService: service,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('news-offline-fallback-dialog')), findsOneWidget);
    expect(find.text('网络异常，已切换成离线机翻。'), findsOneWidget);

    await tester.tap(find.byKey(const Key('news-offline-fallback-confirm')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('news-offline-fallback-dialog')), findsNothing);
  });

  testWidgets('联网翻译失败时弹出网络连接超时并提供检查网络', (tester) async {
    final settings = TranslationSettingsController(
      store: InMemoryTranslationSettingsStore(),
    );
    addTearDown(settings.dispose);
    final news = NewsController(_FakeNewsRepository([article()]));
    addTearDown(news.dispose);
    final localization = NewsLocalizationController(
      news,
      translator: OnlineFirstNewsTranslator(
        settings: settings,
        offline: _DeviceTranslator(),
        clientFactory: (current) => _BrokenOnlineTranslator(),
      ),
    );
    addTearDown(localization.dispose);
    await news.load();

    await tester.pumpWidget(
      MaterialApp(
        home: NewsPage(
          controller: news,
          localizationController: localization,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('news-network-timeout-dialog')), findsOneWidget);
    expect(find.text('网络连接超时'), findsOneWidget);
    expect(find.byKey(const Key('news-network-check')), findsOneWidget);
    expect(find.byKey(const Key('news-network-confirm')), findsOneWidget);

    await tester.tap(find.byKey(const Key('news-network-confirm')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('news-network-timeout-dialog')), findsNothing);
  });
}

/// The engine of the device, which always answers.
class _DeviceTranslator implements NewsTranslator {
  int callCount = 0;

  @override
  Future<void> prepare() async {}

  @override
  Future<String> translate(String text) async {
    callCount++;
    return '设备端：$text';
  }

  @override
  void close() {}
}

/// The service of the network, which never answers.
class _BrokenOnlineTranslator extends OnlineNewsTranslator {
  @override
  Future<void> prepare() async {
    throw const NewsTranslationException(
      NewsTranslationFailure.networkUnavailable,
      '网络连接超时。',
    );
  }

  @override
  Future<String> translate(String text) async {
    throw const NewsTranslationException(
      NewsTranslationFailure.networkUnavailable,
      '网络连接超时。',
    );
  }
}

/// The service of the network, which answers.
class _WorkingOnlineTranslator extends OnlineNewsTranslator {
  @override
  Future<void> prepare() async {}

  @override
  Future<String> translate(String text) async => '联网：$text';
}

/// A source that answers with one article.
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