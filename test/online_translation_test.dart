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
import 'package:apex_radio/pages/translation_settings_page.dart';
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
    expect(translator.serviceFailure, isNull);

    // The phone is online and the service answers with an error. The
    // reason is kept, so the reader is not sent to check a network that
    // works, and both ways failing are named together.
    final serviceTranslator = OnlineFirstNewsTranslator(
      settings: settings,
      offline: _BrokenDeviceTranslator(),
      networkStatus: NetworkStatusService(probe: (host) async => true),
      clientFactory: (current) => _ServiceErrorTranslator(),
    );
    Object? failure;
    try {
      await serviceTranslator.prepare();
    } on NewsTranslationException catch (error) {
      failure = error;
    }

    expect(serviceTranslator.networkFailure, isNull);
    expect(serviceTranslator.serviceFailure, '服务返回 403。');
    expect(failure, isA<NewsTranslationException>());
    final message = (failure! as NewsTranslationException).message;
    expect(message, contains('服务返回 403'));
    expect(message, contains('设备缺少翻译服务'));

    // The engine of the device can fail with an ordinary error instead
    // of a typed one. The reason of the service is kept, so the reader
    // learns about both ways instead of only about the device.
    final plainTranslator = OnlineFirstNewsTranslator(
      settings: settings,
      offline: _PlainErrorDeviceTranslator(),
      networkStatus: NetworkStatusService(probe: (host) async => true),
      clientFactory: (current) => _ServiceErrorTranslator(),
    );
    Object? plainFailure;
    try {
      await plainTranslator.translate('Race report');
    } on NewsTranslationException catch (error) {
      plainFailure = error;
    }

    expect(plainFailure, isA<NewsTranslationException>());
    final plainMessage = (plainFailure! as NewsTranslationException).message;
    expect(plainMessage, contains('服务返回 403'));
    expect(plainMessage, contains('翻译引擎未能完成翻译'));

    // The reader chose a service of their own but did not finish the
    // setup. The public service is not used in its place without a
    // word: the reader would see the answer of another service and
    // would be sent back to a place they had already filled in.
    final incompleteSettings = TranslationSettingsController(
      store: InMemoryTranslationSettingsStore(
        const TranslationSettings(
          channel: TranslationChannel.customService,
          baseUrl: 'https://service.invalid',
        ),
      ),
    );
    addTearDown(incompleteSettings.dispose);
    final incompleteTranslator = OnlineFirstNewsTranslator(
      settings: incompleteSettings,
      offline: _BrokenDeviceTranslator(),
      networkStatus: NetworkStatusService(probe: (host) async => true),
    );
    Object? incompleteFailure;
    try {
      await incompleteTranslator.prepare();
    } on NewsTranslationException catch (error) {
      incompleteFailure = error;
    }

    expect(
      incompleteTranslator.serviceFailure,
      contains('自带服务地址未填写完整'),
    );
    expect(incompleteFailure, isA<NewsTranslationException>());
    final incompleteMessage = (incompleteFailure! as NewsTranslationException).message;
    expect(incompleteMessage, contains('自带服务地址未填写完整'));
    expect(incompleteMessage, contains('设备缺少翻译服务'));

    // The public service writes its status as text in some answers. An
    // answer that names an error carries the words of the service and
    // not a translation, so those words are never shown to the reader
    // as if they were Chinese.
    expect(
      PublicMemoryNewsTranslator.statusOf({'responseStatus': '403'}),
      403,
    );
    expect(
      PublicMemoryNewsTranslator.statusOf({'responseStatus': 200}),
      200,
    );
    expect(
      PublicMemoryNewsTranslator.statusOf({'responseStatus': null}),
      isNull,
    );
    expect(
      PublicMemoryNewsTranslator.translatedOf({
        'responseStatus': 200,
        'responseData': {'translatedText': '中文译文'},
      }),
      '中文译文',
    );
    Object? lengthFailure;
    try {
      PublicMemoryNewsTranslator.translatedOf({
        'responseStatus': '403',
        'responseDetails': 'QUERY LENGTH LIMIT EXCEEDED. MAX ALLOWED QUERY : 500 CHARS',
        'responseData': {
          'translatedText': 'QUERY LENGTH LIMIT EXCEEDED. MAX ALLOWED QUERY : 500 CHARS',
        },
      });
    } on NewsTranslationException catch (error) {
      lengthFailure = error;
    }

    expect(lengthFailure, isA<NewsTranslationException>());
    final lengthMessage = (lengthFailure! as NewsTranslationException).message;
    expect(lengthMessage, contains('这段文字太长'));
    expect(lengthMessage, isNot(contains('QUERY LENGTH LIMIT')));
  });

  test('联网通道可用时直接使用联网译文', () async {
    final settings = TranslationSettingsController(
      store: InMemoryTranslationSettingsStore(),
    );
    addTearDown(settings.dispose);
    final usedKeys = <String>[];
    final translator = OnlineFirstNewsTranslator(
      settings: settings,
      offline: _DeviceTranslator(),
      clientFactory: (current) {
        usedKeys.add(current.apiKey);
        return _WorkingOnlineTranslator();
      },
    );

    final result = await translator.translate('Race report');

    expect(result, '联网：Race report');
    expect(translator.isOffline, isFalse);
    expect(translator.networkFailure, isNull);

    // A key that is replaced is used right away. The old code only
    // remembered that a key was there, so the new key was ignored until
    // the app was started again.
    await settings.save(
      const TranslationSettings(
        channel: TranslationChannel.customService,
        baseUrl: 'https://service.invalid',
        apiKey: 'first-key',
      ),
    );
    await translator.translate('Race report');
    await settings.save(
      const TranslationSettings(
        channel: TranslationChannel.customService,
        baseUrl: 'https://service.invalid',
        apiKey: 'second-key',
      ),
    );
    await translator.translate('Race report');

    // The first client belongs to the default settings, the two after
    // it to the two keys that were set.
    expect(usedKeys.skip(usedKeys.length - 2), ['first-key', 'second-key']);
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

  testWidgets('联网翻译失败时弹出提示并提供检查网络与翻译设置', (tester) async {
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
          translationSettings: settings,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('news-network-timeout-dialog')), findsOneWidget);
    expect(find.text('联网翻译不可用'), findsOneWidget);
    expect(find.byKey(const Key('news-network-check')), findsOneWidget);
    expect(find.byKey(const Key('news-network-confirm')), findsOneWidget);

    // A reader whose service of their own cannot be reached gets the
    // place where the service is set, not only a check of the network.
    expect(
      find.byKey(const Key('news-network-settings')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('news-network-confirm')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('news-network-timeout-dialog')), findsNothing);

    // The phone is online and the service does not answer. The reader
    // is told the real reason and gets the settings of the translation.
    final serviceSettings = TranslationSettingsController(
      store: InMemoryTranslationSettingsStore(),
    );
    addTearDown(serviceSettings.dispose);
    final serviceNews = NewsController(_FakeNewsRepository([article()]));
    addTearDown(serviceNews.dispose);
    final serviceLocalization = NewsLocalizationController(
      serviceNews,
      translator: OnlineFirstNewsTranslator(
        settings: serviceSettings,
        offline: _DeviceTranslator(),
        clientFactory: (current) => _ServiceErrorTranslator(),
      ),
    );
    addTearDown(serviceLocalization.dispose);
    await serviceNews.load();

    await tester.pumpWidget(
      MaterialApp(
        home: NewsPage(
          controller: serviceNews,
          localizationController: serviceLocalization,
          translationSettings: serviceSettings,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('news-translation-service-dialog')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('news-translation-service-settings')),
      findsOneWidget,
    );
    expect(
      find.byKey(const Key('news-translation-service-confirm')),
      findsOneWidget,
    );

    await tester.tap(find.byKey(const Key('news-translation-service-confirm')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('news-translation-service-dialog')),
      findsNothing,
    );

    // The service the reader typed in is not lost when the channel is
    // chosen afterwards. The old code saved the channel alone, so the
    // fields were emptied and the reader was told that the settings
    // were saved.
    //
    // The settings page is a long list, so the surface is made tall
    // enough for every part of it to be built at once.
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final pageSettings = TranslationSettingsController(
      store: InMemoryTranslationSettingsStore(),
    );
    addTearDown(pageSettings.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: TranslationSettingsPage(
          key: const Key('settings-with-service'),
          controller: pageSettings,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('translation-channel-custom')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('translation-base-url')),
      'https://service.invalid',
    );
    await tester.enterText(
      find.byKey(const Key('translation-api-key')),
      'the-key',
    );
    await tester.tap(find.byKey(const Key('translation-channel-custom')));
    await tester.pumpAndSettle();

    expect(pageSettings.settings.channel, TranslationChannel.customService);
    expect(pageSettings.settings.baseUrl, 'https://service.invalid');
    expect(pageSettings.settings.apiKey, 'the-key');

    // A service that is not finished is named in the page itself, so
    // the reader does not have to wait for the news to say it.
    final emptySettings = TranslationSettingsController(
      store: InMemoryTranslationSettingsStore(),
    );
    addTearDown(emptySettings.dispose);
    await tester.pumpWidget(
      MaterialApp(
        home: TranslationSettingsPage(
          key: const Key('settings-without-service'),
          controller: emptySettings,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('translation-channel-custom')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('translation-custom-incomplete')),
      findsOneWidget,
    );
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

/// The service of the network, which answers with an error.
class _ServiceErrorTranslator extends OnlineNewsTranslator {
  @override
  Future<void> prepare() async {
    throw const NewsTranslationException(
      NewsTranslationFailure.serviceError,
      '服务返回 403。',
    );
  }

  @override
  Future<String> translate(String text) async {
    throw const NewsTranslationException(
      NewsTranslationFailure.serviceError,
      '服务返回 403。',
    );
  }
}

/// The engine of the device, which has no model.
class _BrokenDeviceTranslator implements NewsTranslator {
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

/// The engine of the device, which fails with an ordinary error.
class _PlainErrorDeviceTranslator implements NewsTranslator {
  @override
  Future<void> prepare() async {}

  @override
  Future<String> translate(String text) async {
    throw StateError('Translation engine returned the source text.');
  }

  @override
  void close() {}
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