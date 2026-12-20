import 'package:material_ui/material_ui.dart';

import '../core/time_format.dart';
import '../data/formula1/formula1_article_repository.dart';
import '../data/news_article_repository.dart';
import '../data/news_controller.dart';
import '../data/news_localization_controller.dart';
import '../data/news_translator.dart';
import '../data/online_first_translator.dart';
import '../domain/news_article.dart';
import '../domain/news_article_content.dart';
import '../theme/apex_spacing.dart';
import 'app_scroll_view.dart';
import 'media_viewer.dart';
import 'network_media.dart';
import 'verification_tag.dart';

class NewsCard extends StatelessWidget {
  const NewsCard({
    super.key,
    required this.article,
    required this.onTap,
    this.translation,
    this.onRetryTranslation,
    this.onOpenTranslationSettings,
  });

  final NewsArticle article;
  final VoidCallback onTap;
  final NewsCardTranslation? translation;

  /// Asks the engine for the Chinese copy of this article again.
  final VoidCallback? onRetryTranslation;

  /// Opens the settings of the translation, so a reader who cannot use
  /// the public service can bring one of their own.
  final VoidCallback? onOpenTranslationSettings;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    // The Chinese title is shown above the English one when the translation
    // is ready. The English original always stays readable, so a reader
    // without a translation still gets the whole story.
    final translatedTitle = translation?.title;
    final translatedSummary = translation?.summary;
    final hasTitle = translatedTitle != null && translatedTitle.isNotEmpty;
    final hasSummary = translatedSummary != null && translatedSummary.isNotEmpty;
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: scheme.surfaceContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (article.imageUrl != null)
              SizedBox(
                height: 132,
                width: double.infinity,
                child: NetworkMedia(
                  url: article.imageUrl.toString(),
                  fallbackIcon: Icons.newspaper_rounded,
                ),
              ),
            Padding(
              padding: const EdgeInsets.all(ApexSpacing.gap12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.newspaper_rounded,
                        size: 17,
                        color: scheme.primary,
                      ),
                      const SizedBox(width: 7),
                      Flexible(
                        child: Text(
                          article.source.toUpperCase(),
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelSmall
                              ?.copyWith(
                                color: scheme.primary,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1,
                              ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        article.dateLabel,
                        style: Theme.of(context).textTheme.labelSmall
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  VerificationTag(
                    key: Key('news-card-verification-${article.id}'),
                    label: article.crossChecked ? '已核实' : '未验证',
                    tone: article.crossChecked
                        ? VerificationTone.verified
                        : VerificationTone.unverified,
                    tagKey: Key(
                      article.crossChecked
                          ? 'news-card-verified-tag-${article.id}'
                          : 'news-card-unverified-tag-${article.id}',
                    ),
                  ),
                  const SizedBox(height: 8),
                  if (hasTitle) ...[
                    Text(
                      translatedTitle,
                      key: Key('news-card-title-${article.id}'),
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800, height: 1.35),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      article.title,
                      key: Key('news-card-title-english-${article.id}'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                  ] else
                    Text(
                      article.title,
                      key: Key('news-card-title-${article.id}'),
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w800, height: 1.35),
                    ),
                  if (hasSummary) ...[
                    const SizedBox(height: 8),
                    Text(
                      translatedSummary,
                      key: Key('news-card-summary-${article.id}'),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        height: 1.5,
                      ),
                    ),
                    if (article.summary.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        article.summary,
                        key: Key('news-card-summary-english-${article.id}'),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                          color: scheme.onSurfaceVariant,
                          height: 1.45,
                        ),
                      ),
                    ],
                  ] else if (article.summary.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      article.summary,
                      key: Key('news-card-summary-${article.id}'),
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                  ],
                  if (translation?.isTranslating == true) ...[
                    const SizedBox(height: 8),
                    Text(
                      '中文译文正在生成…',
                      key: Key('news-card-translating-${article.id}'),
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  if (translation?.failed == true) ...[
                    const SizedBox(height: 8),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.translate_rounded,
                              size: 13,
                              color: scheme.onSurfaceVariant,
                            ),
                            const SizedBox(width: 5),
                            Expanded(
                              child: Text(
                                translation?.failureMessage ??
                                    '中文译文暂不可用，已保留英文原文。',
                                key: Key(
                                  'news-card-translation-failed-${article.id}',
                                ),
                                style: Theme.of(context)
                                    .textTheme
                                    .labelSmall
                                    ?.copyWith(color: scheme.onSurfaceVariant),
                              ),
                            ),
                          ],
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.end,
                          children: [
                            if (onOpenTranslationSettings != null)
                              TextButton(
                                key: Key(
                                  'news-card-translation-settings-${article.id}',
                                ),
                                onPressed: onOpenTranslationSettings,
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: ApexSpacing.gap8,
                                  ),
                                  minimumSize: const Size(0, 28),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: const Text('翻译设置'),
                              ),
                            if (onRetryTranslation != null)
                              TextButton(
                                key: Key(
                                  'news-card-translation-retry-${article.id}',
                                ),
                                onPressed: onRetryTranslation,
                                style: TextButton.styleFrom(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: ApexSpacing.gap8,
                                  ),
                                  minimumSize: const Size(0, 28),
                                  tapTargetSize:
                                      MaterialTapTargetSize.shrinkWrap,
                                ),
                                child: const Text('重试'),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ],
                  const SizedBox(height: 10),
                  Text(
                    '阅读英文全文与逐段中文翻译',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class NewsLoadMoreIndicator extends StatelessWidget {
  const NewsLoadMoreIndicator({super.key, required this.controller});

  final NewsController controller;

  @override
  Widget build(BuildContext context) {
    if (controller.isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: ApexSpacing.gap18),
        child: Column(
          children: [
            LinearProgressIndicator(),
            SizedBox(height: 10),
            Text('正在加载更多官方新闻…'),
          ],
        ),
      );
    }
    if (controller.loadMoreError != null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: ApexSpacing.gap12),
        child: Column(
          children: [
            Text(
              controller.loadMoreError!,
              key: const Key('news-load-more-error'),
              textAlign: TextAlign.center,
            ),
            TextButton.icon(
              key: const Key('news-load-more-retry'),
              onPressed: controller.loadMore,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('重试加载更多'),
            ),
          ],
        ),
      );
    }
    return Padding(
      padding: const EdgeInsets.only(top: ApexSpacing.gap4, bottom: ApexSpacing.gap8),
      child: Text(
        controller.hasMore
            ? '继续上滑加载更多不同新闻'
            : '已加载 ${controller.articles.length} 条，官方来源当前没有更多历史文章。',
        key: const Key('news-pagination-status'),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          height: 1.5,
        ),
      ),
    );
  }
}

void openNewsArticle(
  BuildContext context,
  NewsArticle article, {
  NewsTranslator? translator,
  VoidCallback? onOpenTranslationSettings,
}) {
  Navigator.of(context).push(
    MaterialPageRoute<void>(
      builder: (_) => NewsArticlePage(
        article: article,
        translator: translator,
        onOpenTranslationSettings: onOpenTranslationSettings,
      ),
    ),
  );
}

class NewsArticlePage extends StatefulWidget {
  const NewsArticlePage({
    super.key,
    required this.article,
    this.articleRepository,
    this.translator,
    this.autoTranslate = true,
    this.onOpenTranslationSettings,
  });

  final NewsArticle article;
  final NewsArticleRepository? articleRepository;
  final NewsTranslator? translator;
  final bool autoTranslate;

  /// Opens the settings of the translation from the error of the page.
  final VoidCallback? onOpenTranslationSettings;

  @override
  State<NewsArticlePage> createState() => _NewsArticlePageState();
}

class _NewsArticlePageState extends State<NewsArticlePage> {
  late final NewsArticleRepository _repository;
  late final NewsTranslator _translator;
  late Future<NewsArticleContent> _content;
  final _paragraphTranslations = <int, String>{};
  final _paragraphErrors = <int>{};
  String _titleTranslation = '';
  bool _translating = false;
  bool _translationAttempted = false;
  late bool _showTranslations;
  String? _translationError;
  int _translationRun = 0;

  @override
  void initState() {
    super.initState();
    _showTranslations = widget.autoTranslate;
    _repository = widget.articleRepository ?? Formula1ArticleRepository();
    _translator = widget.translator ?? F1NewsTranslator();
    _load();
  }

  void _load() {
    _content = _repository.fetchArticle(widget.article);
    if (widget.autoTranslate) _translateContent();
  }

  void _toggleTranslations() {
    setState(() => _showTranslations = !_showTranslations);
    if (_showTranslations && !_translationAttempted) _translateContent();
  }

  /// Says which engine produced the Chinese copy.
  ///
  /// The list and the detail page share one engine, so the reader is told
  /// whether the network or the device did the work.
  String get _translationNotice {
    final translator = _translator;
    if (translator is OnlineFirstNewsTranslator) {
      return translator.isOffline
          ? '设备端离线机翻 · 当前无网络，仅供理解，英文原文为准'
          : '联网翻译 · 失败自动回落设备端离线机翻，仅供理解，英文原文为准';
    }
    return '机器翻译 · 仅供理解，英文原文为准';
  }

  Future<void> _translateContent() async {
    final run = ++_translationRun;
    _translationAttempted = true;
    setState(() {
      _translating = true;
      _translationError = null;
      _paragraphTranslations.clear();
      _paragraphErrors.clear();
      _titleTranslation = '';
    });
    try {
      final content = await _content;
      try {
        final title = await _translator.translate(content.title);
        if (!mounted || run != _translationRun) return;
        setState(() => _titleTranslation = title);
      } on NewsTranslationException catch (error) {
        if (!mounted || run != _translationRun) return;
        setState(() => _translationError = error.message);
      } on Object {
        if (!mounted || run != _translationRun) return;
        setState(() => _translationError = '标题暂未能翻译，正文将继续尝试。');
      }
      for (var index = 0; index < content.paragraphs.length; index++) {
        if (!mounted || run != _translationRun) return;
        try {
          final translated = await _translator.translate(
            content.paragraphs[index],
          );
          if (!mounted || run != _translationRun) return;
          setState(() {
            _paragraphTranslations[index] = translated;
            _paragraphErrors.remove(index);
          });
        } on NewsTranslationException catch (error) {
          if (!mounted || run != _translationRun) return;
          setState(() {
            _paragraphErrors.add(index);
            _translationError = error.message;
          });
        } on Object {
          if (!mounted || run != _translationRun) return;
          setState(() {
            _paragraphErrors.add(index);
            _translationError = '部分段落未能翻译或返回了未翻译文本。已完成内容会保留，可稍后重试；英文原文始终可读。';
          });
        }
      }
      if (mounted && run == _translationRun) {
        setState(() => _translating = false);
      }
    } on NewsTranslationException catch (error) {
      if (mounted && run == _translationRun) {
        setState(() {
          _translating = false;
          _translationError = error.message;
        });
      }
    } on Object {
      if (mounted && run == _translationRun) {
        setState(() {
          _translating = false;
          _translationError = '翻译未完成，请稍后重试。英文原文仍可阅读。';
        });
      }
    }
  }

  @override
  void dispose() {
    _translationRun++;
    if (widget.articleRepository == null) _repository.dispose();
    if (widget.translator == null) _translator.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('新闻全文')),
      body: SafeArea(
        child: FutureBuilder<NewsArticleContent>(
          future: _content,
          builder: (context, snapshot) {
            final content = snapshot.data;
            final imageUrl = content?.imageUrl ?? widget.article.imageUrl;
            return AppScrollView(
              padding: ApexInsets.page,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (imageUrl != null)
                    GestureDetector(
                      key: const Key('news-article-image'),
                      onTap: () =>
                          openMediaViewer(context, [imageUrl.toString()]),
                      child: Stack(
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: AspectRatio(
                              aspectRatio: 16 / 9,
                              child: NetworkMedia(
                                url: imageUrl.toString(),
                                fallbackIcon: Icons.newspaper_rounded,
                              ),
                            ),
                          ),
                          const Positioned(
                            right: 12,
                            bottom: 12,
                            child: CircleAvatar(
                              radius: 18,
                              backgroundColor: Colors.black54,
                              child: Icon(Icons.zoom_in_rounded, size: 20),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SizedBox(height: 22),
                  Text(
                    '${content?.source ?? widget.article.source} · ${_fullDateLabel(content?.publishedAt ?? widget.article.publishedAt)}',
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: Theme.of(context).colorScheme.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    content?.title ?? widget.article.title,
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w900, height: 1.35),
                  ),
                  if (_showTranslations && _titleTranslation.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      _titleTranslation,
                      key: const Key('news-title-translation'),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w700,
                        height: 1.5,
                      ),
                    ),
                  ],
                  const SizedBox(height: 18),
                  ..._buildBody(snapshot),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    key: const Key('news-open-original'),
                    onPressed: () => openExternalLink(
                      context,
                      widget.article.url.toString(),
                    ),
                    icon: const Icon(Icons.open_in_new_rounded),
                    label: Text('在 ${widget.article.source} 阅读原文'),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    '正文、发布时间和图片来自原发布方页面；中文由设备端 ML Kit 生成，译文完成后的逐字展开仅为显示动画，并非模型逐字输出。英文原文始终保留。全文及素材权利归原发布方所有。',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      height: 1.55,
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  List<Widget> _buildBody(AsyncSnapshot<NewsArticleContent> snapshot) {
    if (snapshot.connectionState != ConnectionState.done) {
      return const [
        LinearProgressIndicator(),
        SizedBox(height: 16),
        Text('正在获取发布方正文…'),
      ];
    }
    if (snapshot.hasError || snapshot.data == null) {
      return [
        Card(
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(ApexSpacing.gap18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  widget.article.summary.isEmpty
                      ? '正文暂时无法加载，请打开原文阅读。'
                      : widget.article.summary,
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  key: const Key('news-article-retry'),
                  onPressed: () => setState(_load),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('重试正文'),
                ),
              ],
            ),
          ),
        ),
      ];
    }
    final content = snapshot.data!;
    return [
      if (_showTranslations) ...[
        Container(
          key: const Key('news-machine-translation-notice'),
          padding: const EdgeInsets.symmetric(horizontal: ApexSpacing.gap12, vertical: ApexSpacing.gap9),
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerLow,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          child: Row(
            children: [
              Icon(
                Icons.translate_rounded,
                size: 18,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  _translationNotice,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
      ],
      Row(
        children: [
          Expanded(
            child: OutlinedButton.icon(
              key: const Key('news-toggle-translations'),
              onPressed: _toggleTranslations,
              icon: Icon(
                _showTranslations
                    ? Icons.visibility_off_outlined
                    : Icons.translate_rounded,
              ),
              label: Text(_showTranslations ? '隐藏中文翻译' : '显示中文翻译'),
            ),
          ),
          const SizedBox(width: 8),
          IconButton(
            key: const Key('news-translate-retry'),
            tooltip: '重新翻译全文',
            onPressed: _translating ? null : _translateContent,
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      if (_translationError != null)
        Padding(
          padding: const EdgeInsets.only(top: ApexSpacing.gap12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                _translationError!,
                key: const Key('news-translation-error'),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
              if (widget.onOpenTranslationSettings != null)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    key: const Key('news-translation-settings-button'),
                    onPressed: widget.onOpenTranslationSettings,
                    icon: const Icon(Icons.tune_rounded, size: 18),
                    label: const Text('翻译设置'),
                  ),
                ),
            ],
          ),
        ),
      const SizedBox(height: 18),
      for (final (index, paragraph) in content.paragraphs.indexed) ...[
        Text(
          paragraph,
          key: Key('news-original-paragraph-$index'),
          style: Theme.of(context).textTheme.bodyLarge?.copyWith(height: 1.75),
        ),
        if (_showTranslations) ...[
          if (_paragraphTranslations[index] case final translated?) ...[
            const SizedBox(height: 10),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(ApexSpacing.gap14),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
              child: TypewriterText(
                translated,
                key: Key('news-translated-paragraph-$index'),
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                  height: 1.75,
                ),
              ),
            ),
          ],
        ],
        const SizedBox(height: 20),
      ],
    ];
  }

  static String _fullDateLabel(DateTime? value) {
    if (value == null) return '发布时间以原文为准';
    final local = value.toLocal();
    return '${local.year}年${local.month}月${local.day}日 '
        '${formatClockTime(local)}（设备本地时间）';
  }
}

/// Reveals a completed translation progressively; it does not claim that the
/// on-device translation model emits tokens incrementally.
class TypewriterText extends StatefulWidget {
  const TypewriterText(this.text, {super.key, this.style});

  final String text;
  final TextStyle? style;

  @override
  State<TypewriterText> createState() => _TypewriterTextState();
}

class _TypewriterTextState extends State<TypewriterText>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: Duration(
        milliseconds: (widget.text.length * 16).clamp(350, 2400),
      ),
    )..forward();
  }

  @override
  void didUpdateWidget(covariant TypewriterText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _controller.duration = Duration(
        milliseconds: (widget.text.length * 16).clamp(350, 2400),
      );
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final count = (_controller.value * widget.text.length).floor().clamp(
          0,
          widget.text.length,
        );
        return Text(widget.text.substring(0, count), style: widget.style);
      },
    );
  }
}
