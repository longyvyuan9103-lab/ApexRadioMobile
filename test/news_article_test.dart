import 'dart:io';

import 'package:apex_radio/data/formula1/formula1_article_repository.dart';
import 'package:apex_radio/data/news_article_repository.dart';
import 'package:apex_radio/data/news_translator.dart';
import 'package:apex_radio/domain/news_article.dart';
import 'package:apex_radio/domain/news_article_content.dart';
import 'package:apex_radio/widgets/media_viewer.dart' as viewer;
import 'package:apex_radio/widgets/news_cards.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  final article = NewsArticle(
    id: 'article',
    title: 'Feed title',
    summary: 'Feed summary',
    url: Uri.parse('https://www.formula1.com/en/latest/article/test'),
    publishedAt: null,
    source: 'Formula 1',
    imageUrl: Uri.parse('https://media.formula1.com/image.jpg'),
  );

  test('官方文章解析 JSON-LD 元数据并只保留正文段落', () {
    final content = Formula1ArticleRepository.parseArticle('''
      <html><head>
        <meta property="og:image" content="https://media.formula1.com/image.webp">
        <script type="application/ld+json">{
          "@type":"NewsArticle",
          "headline":"Accurate official title",
          "datePublished":"2026-12-02T17:12:41.573Z",
          "publisher":{"name":"Formula 1"}
        }</script>
      </head><body>
        <p class="typography-module_body_123">First real paragraph.</p>
        <p class="typography-module_body_123">Second real paragraph.</p>
        <p class="typography-module_body_123">Download the official Formula 1 app now.</p>
        <p>Unrelated footer.</p>
      </body></html>
    ''', article);

    expect(content.title, 'Accurate official title');
    expect(content.paragraphs, [
      'First real paragraph.',
      'Second real paragraph.',
    ]);
    expect(content.publishedAt, DateTime.utc(2026, 12, 2, 17, 12, 41, 573));
    expect(content.source, 'Formula 1');
    expect(content.imageUrl?.host, 'media.formula1.com');
  });

  test('真实官方样本保留正文并过滤宣传页脚', () {
    final source = File('docs/verification/real-data/f1-article-sample.html')
        .readAsStringSync();
    final content = Formula1ArticleRepository.parseArticle(source, article);

    expect(content.paragraphs, hasLength(10));
    expect(content.publishedAt, DateTime.utc(2026, 12, 2, 17, 12, 41, 573));
    expect(
      content.paragraphs.any(
        (text) => text.contains('Download the official Formula 1 app'),
      ),
      isFalse,
    );
  });

  testWidgets('新闻全文逐段保留原文并显示真实翻译器返回值', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: NewsArticlePage(
          article: article,
          articleRepository: _FakeArticleRepository(),
          translator: _FakeTranslator(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Accurate official title'), findsOneWidget);
    expect(find.text('译文：Accurate official title'), findsOneWidget);
    expect(find.text('First real paragraph.'), findsOneWidget);
    expect(find.text('译文：First real paragraph.'), findsOneWidget);
    expect(find.text('Second real paragraph.'), findsOneWidget);
    expect(find.text('译文：Second real paragraph.'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('翻译开关隐藏和恢复译文且始终保留英文', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: NewsArticlePage(
          article: article,
          articleRepository: _FakeArticleRepository(),
          translator: _FakeTranslator(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('隐藏中文翻译'), findsOneWidget);
    expect(
      find.byKey(const Key('news-machine-translation-notice')),
      findsOneWidget,
    );
    expect(find.text('机器翻译 · 仅供理解，英文原文为准'), findsOneWidget);
    expect(find.text('译文：First real paragraph.'), findsOneWidget);
    await tester.ensureVisible(
      find.byKey(const Key('news-toggle-translations')),
    );
    await tester.tap(find.byKey(const Key('news-toggle-translations')));
    await tester.pump();

    expect(find.text('显示中文翻译'), findsOneWidget);
    expect(
      find.byKey(const Key('news-machine-translation-notice')),
      findsNothing,
    );
    expect(find.text('译文：Accurate official title'), findsNothing);
    expect(find.text('译文：First real paragraph.'), findsNothing);
    expect(find.text('译文：Second real paragraph.'), findsNothing);
    expect(find.text('First real paragraph.'), findsOneWidget);
    expect(find.text('Second real paragraph.'), findsOneWidget);
    expect(find.byKey(const Key('news-translation-progress')), findsNothing);
    expect(find.textContaining('正在翻译第'), findsNothing);

    await tester.ensureVisible(
      find.byKey(const Key('news-toggle-translations')),
    );
    await tester.tap(find.byKey(const Key('news-toggle-translations')));
    await tester.pumpAndSettle();
    expect(find.text('译文：Accurate official title'), findsOneWidget);
    expect(find.text('译文：First real paragraph.'), findsOneWidget);
  });

  testWidgets('真实译文完成后按字符展开而不是伪称模型流式输出', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: TypewriterText('逐字展开测试'))),
    );
    await tester.pump(const Duration(milliseconds: 80));
    var text = tester.widget<Text>(find.byType(Text));
    expect(text.data, isNot('逐字展开测试'));
    expect(text.data, isNotEmpty);
    await tester.pumpAndSettle();
    text = tester.widget<Text>(find.byType(Text));
    expect(text.data, '逐字展开测试');
  });

  testWidgets('新闻正文图片可打开全屏缩放查看', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: NewsArticlePage(
          article: article,
          articleRepository: _FakeArticleRepository(),
          translator: _FakeTranslator(),
          autoTranslate: false,
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('news-article-image')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('fullscreen-image-gallery')), findsOneWidget);
    expect(find.byType(viewer.MediaViewerPage), findsOneWidget);
    expect(find.byType(BackdropFilter), findsOneWidget);
    expect(find.text('双击放大 · 再次双击还原 · 左右滑动切换'), findsOneWidget);
    expect(find.text('图片 1 / 1'), findsOneWidget);
  });

  testWidgets('翻译失败保留正文并显示可重试错误', (tester) async {
    var openedSettings = false;
    await tester.pumpWidget(
      MaterialApp(
        home: NewsArticlePage(
          article: article,
          articleRepository: _FakeArticleRepository(),
          translator: _FakeTranslator(fail: true),
          onOpenTranslationSettings: () => openedSettings = true,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('First real paragraph.'), findsOneWidget);
    expect(find.byKey(const Key('news-translation-error')), findsOneWidget);
    expect(find.byKey(const Key('news-translate-retry')), findsOneWidget);
    expect(find.textContaining('预写'), findsNothing);

    // The failure leads to the settings of the translation, so a reader
    // who cannot use the public service can bring one of their own.
    expect(
      find.byKey(const Key('news-translation-settings-button')),
      findsOneWidget,
    );
    await tester.ensureVisible(
      find.byKey(const Key('news-translation-settings-button')),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('news-translation-settings-button')));
    await tester.pump();
    expect(openedSettings, isTrue);
  });
}

class _FakeArticleRepository implements NewsArticleRepository {
  @override
  Future<NewsArticleContent> fetchArticle(NewsArticle article) async {
    return const NewsArticleContent(
      title: 'Accurate official title',
      paragraphs: ['First real paragraph.', 'Second real paragraph.'],
      source: 'Formula 1',
    );
  }

  @override
  void dispose() {}
}

class _FakeTranslator implements NewsTranslator {
  _FakeTranslator({this.fail = false});

  final bool fail;

  @override
  Future<void> prepare() async {}

  @override
  Future<String> translate(String text) async {
    if (fail) throw StateError('model unavailable');
    return '译文：$text';
  }

  @override
  void close() {}
}
