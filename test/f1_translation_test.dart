import 'package:apex_radio/data/news_article_repository.dart';
import 'package:apex_radio/data/news_translator.dart';
import 'package:apex_radio/domain/news_article.dart';
import 'package:apex_radio/domain/news_article_content.dart';
import 'package:apex_radio/widgets/news_cards.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  test('F1 术语在单语引擎输出后恢复车手车队和赛事名称', () async {
    final delegate = _StubTranslator(
      result:
          'Max Verstappen 将代表 Red Bull 参加 Daytona 24 Hours，'
          '并驾驶 Mercedes-AMG GT3 参加 Qualifying。',
    );
    final translator = F1NewsTranslator(delegate: delegate);

    final translated = await translator.translate(
      'Max Verstappen will race for Red Bull at the Daytona 24 Hours.',
    );
    expect(translated, contains('马克斯·维斯塔潘'));
    expect(translated, contains('红牛'));
    expect(translated, contains('戴通纳 24 小时耐力赛'));
    expect(translated, contains('梅赛德斯-AMG GT3'));
    expect(translated, contains('排位赛'));
    expect(translated, isNot(contains('Verstappen')));
    expect(delegate.lastInput, isNot(contains('马克斯')));
  });

  test('术语包装器修正常见 F1 误译并释放真实翻译器', () async {
    final delegate = _StubTranslator(result: '红牛司机最大维斯塔潘在代托纳资格赛使用软胎。');
    final translator = F1NewsTranslator(delegate: delegate);

    expect(
      await translator.translate('Red Bull Qualifying'),
      '红牛车手马克斯·维斯塔潘在戴通纳排位赛使用软胎。',
    );
    translator.close();
    expect(delegate.closed, isTrue);
  });

  test('整段返回未翻译文本时报告失败而不是冒充中文', () async {
    final translator = F1NewsTranslator(delegate: _StubTranslator(echo: true));

    await expectLater(
      () => translator.translate('Max Verstappen wins the Grand Prix'),
      throwsStateError,
    );
  });

  testWidgets('单段失败保留其他译文并继续后续段落', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: NewsArticlePage(
          article: NewsArticle(
            id: 'partial',
            title: 'Title',
            summary: '',
            url: Uri.parse('https://www.formula1.com/en/latest/article/test'),
            publishedAt: null,
            source: 'Formula 1',
          ),
          articleRepository: _TwoParagraphRepository(),
          translator: _StubTranslator(failOn: 'Second'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('译文：First paragraph.'), findsOneWidget);
    expect(find.text('Second paragraph.'), findsOneWidget);
    expect(find.text('译文：Second paragraph.'), findsNothing);
    expect(find.byKey(const Key('news-translation-progress')), findsNothing);
    expect(find.textContaining('部分段落未能翻译'), findsOneWidget);
    expect(find.byKey(const Key('news-translation-error')), findsOneWidget);
    expect(find.byKey(const Key('news-translate-retry')), findsOneWidget);
  });
}

class _StubTranslator implements NewsTranslator {
  _StubTranslator({this.result, this.echo = false, this.failOn});

  final String? result;
  final bool echo;
  final String? failOn;
  bool closed = false;
  String? lastInput;

  @override
  Future<void> prepare() async {}

  @override
  Future<String> translate(String text) async {
    lastInput = text;
    if (failOn != null && text.contains(failOn!)) {
      throw StateError('paragraph failed');
    }
    if (echo) return text;
    return result ?? '译文：$text';
  }

  @override
  void close() => closed = true;
}

class _TwoParagraphRepository implements NewsArticleRepository {
  @override
  Future<NewsArticleContent> fetchArticle(NewsArticle article) async {
    return const NewsArticleContent(
      title: 'Title',
      paragraphs: ['First paragraph.', 'Second paragraph.'],
      source: 'Formula 1',
    );
  }

  @override
  void dispose() {}
}
