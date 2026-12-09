import 'package:material_ui/material_ui.dart';

import '../core/time_format.dart';
import '../data/network_status.dart';
import '../data/news_controller.dart';
import '../data/news_localization_controller.dart';
import '../data/system_settings.dart';
import '../data/translation_settings.dart';
import '../widgets/app_scroll_view.dart';
import '../widgets/ui_primitives.dart';
import '../widgets/data_states.dart';
import '../widgets/news_cards.dart';
import '../widgets/source_badge.dart';
import '../theme/apex_spacing.dart';
import 'translation_settings_page.dart';

/// The list of the paddock news.
///
/// The page stays out of the way: every article is listed, the state of
/// the cross-check is a small tag on the card, and the reader is only
/// interrupted when the network changes the way the news is translated.
class NewsPage extends StatefulWidget {
  const NewsPage({
    super.key,
    required this.controller,
    required this.localizationController,
    this.networkStatusService,
    this.translationSettings,
  });

  final NewsController controller;
  final NewsLocalizationController localizationController;

  /// The service that says whether the device is online.
  final NetworkStatusService? networkStatusService;

  /// The settings of the translation, so the page can offer them.
  final TranslationSettingsController? translationSettings;

  @override
  State<NewsPage> createState() => _NewsPageState();
}

class _NewsPageState extends State<NewsPage> {
  /// True once the notice about the offline machine translation was
  /// shown, so the reader is not interrupted twice.
  bool _offlineNoticeShown = false;

  /// True once the notice about a network timeout was shown.
  bool _timeoutNoticeShown = false;

  /// True once the notice about a service that did not answer was shown.
  bool _serviceNoticeShown = false;

  /// True while a notice waits for the frame.
  bool _noticeScheduled = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _checkNotices());
  }

  /// Shows the notice that the network changed the translation.
  ///
  /// The page was opened while the device was offline: the reader is told
  /// that the machine translation of the device is used. A network that
  /// fails while the page is open gets the timeout notice instead.
  void _checkNotices() {
    if (_noticeScheduled) return;
    final offline = widget.networkStatusService?.isOffline ?? false;
    if (offline && !_offlineNoticeShown) {
      _offlineNoticeShown = true;
      _timeoutNoticeShown = true;
      _serviceNoticeShown = true;
      _schedule(_showOfflineFallbackDialog);
      return;
    }
    final failure = widget.localizationController.networkFailure;
    if (failure != null && !_timeoutNoticeShown) {
      _timeoutNoticeShown = true;
      _schedule(() => _showNetworkTimeoutDialog(failure));
      return;
    }
    // The device can be online while the translation service cannot be
    // reached. The reader is told the real cause instead of a network
    // that works.
    final serviceFailure = widget.localizationController.serviceFailure;
    if (serviceFailure != null && !_serviceNoticeShown) {
      _serviceNoticeShown = true;
      _schedule(() => _showServiceFailureDialog(serviceFailure));
      return;
    }
    if (widget.localizationController.isOfflineTranslation &&
        !_offlineNoticeShown) {
      _offlineNoticeShown = true;
      _schedule(_showOfflineFallbackDialog);
    }
  }

  /// Opens the settings of the translation, when the page has them.
  VoidCallback? get _openTranslationSettings {
    final settings = widget.translationSettings;
    if (settings == null) return null;
    return () => openTranslationSettings(context, settings);
  }

  void _schedule(Future<void> Function() action) {
    _noticeScheduled = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _noticeScheduled = false;
      if (mounted) action();
    });
  }

  /// Tells the reader that the network did not answer in time.
  Future<void> _showNetworkTimeoutDialog(String reason) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          key: const Key('news-network-timeout-dialog'),
          title: const Text('联网翻译不可用'),
          content: Text(
            '$reason\n联网翻译暂不可用，已改用设备端离线翻译。',
          ),
          actions: [
            if (widget.translationSettings != null)
              TextButton(
                key: const Key('news-network-settings'),
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  openTranslationSettings(context, widget.translationSettings!);
                },
                child: const Text('翻译设置'),
              ),
            TextButton(
              key: const Key('news-network-check'),
              onPressed: () {
                Navigator.of(dialogContext).pop();
                openNetworkSettings();
              },
              child: const Text('检查网络'),
            ),
            FilledButton(
              key: const Key('news-network-confirm'),
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('确认'),
            ),
          ],
        );
      },
    );
  }

  /// Tells the reader that the translation service did not answer.
  ///
  /// The device may be online all the time, so the notice does not blame
  /// the network. It offers the settings of the translation, because a
  /// reader with a service of their own is not blocked by the public one.
  Future<void> _showServiceFailureDialog(String reason) {
    return showDialog<void>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          key: const Key('news-translation-service-dialog'),
          title: const Text('联网翻译不可用'),
          content: Text(
            // The reason of an unfinished service of the reader already
            // names the place to go, so the advice is not repeated.
            reason.contains('翻译设置')
                ? '联网翻译服务未正常应答：$reason'
                : '联网翻译服务未正常应答：$reason\n'
                    '可在「翻译设置」中指定自己的翻译服务。',
          ),
          actions: [
            if (widget.translationSettings != null)
              TextButton(
                key: const Key('news-translation-service-settings'),
                onPressed: () {
                  Navigator.of(dialogContext).pop();
                  openTranslationSettings(context, widget.translationSettings!);
                },
                child: const Text('翻译设置'),
              ),
            FilledButton(
              key: const Key('news-translation-service-confirm'),
              onPressed: () => Navigator.of(dialogContext).pop(),
              child: const Text('确认'),
            ),
          ],
        );
      },
    );
  }

  /// Tells the reader that the machine translation of the device is used.
  Future<void> _showOfflineFallbackDialog() {
    return showDialog<void>(
      context: context,
      builder: (context) {
        return AlertDialog(
          key: const Key('news-offline-fallback-dialog'),
          title: const Text('网络异常'),
          content: const Text('网络异常，已切换成离线机翻。'),
          actions: [
            FilledButton(
              key: const Key('news-offline-fallback-confirm'),
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('确认'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation:
          Listenable.merge([widget.controller, widget.localizationController]),
      builder: (context, _) {
        _checkNotices();
        return Scaffold(
          appBar: AppBar(
            title: const Text('围场新闻'),
            actions: [
              SourceBadge(
                widget.controller.articles.isEmpty ? '等待数据' : '官方分页',
              ),
              if (widget.translationSettings != null)
                IconButton(
                  key: const Key('news-translation-settings'),
                  tooltip: '翻译设置',
                  onPressed: () => openTranslationSettings(
                    context,
                    widget.translationSettings!,
                  ),
                  icon: const Icon(Icons.tune_rounded),
                ),
              IconButton(
                key: const Key('news-refresh'),
                tooltip: '联网刷新新闻',
                onPressed: widget.controller.isLoading
                    ? null
                    : widget.controller.refresh,
                icon: const Icon(Icons.refresh_rounded),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: SafeArea(
            child: ContentSurface(
              child: AppScrollView(
                onRefresh: widget.controller.refresh,
                onLoadMore: widget.controller.loadMore,
                padding: const EdgeInsets.fromLTRB(ApexSpacing.gap16, ApexSpacing.gap6, ApexSpacing.gap16, ApexSpacing.gap24),
                slivers: [
                  SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (widget.controller.isLoading) ...[
                          const LinearProgressIndicator(),
                          const SizedBox(height: 12),
                          const Text('正在联网刷新 Formula 1 新闻…'),
                          const SizedBox(height: 12),
                        ],
                        Text(
                          '来自围场，及时掌握。',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.controller.fetchedAt == null
                              ? 'Formula 1 官方新闻 · 下拉刷新 · 底部上滑加载更多'
                              : 'Formula 1 官方新闻 · 最近获取 '
                                    '${formatClockTime(widget.controller.fetchedAt!.toLocal())} · 底部上滑加载更多',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                  ..._buildContent(context),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _buildContent(BuildContext context) {
    final controller = widget.controller;
    if (controller.articles.isNotEmpty) {
      // Every article stays in the list. The state of the cross-check is
      // a small tag on the card, so the reader decides what to trust.
      final articles = controller.articles;
      return [
        if (controller.status == NewsLoadStatus.error)
          SliverToBoxAdapter(
            child: DataStateBanner(
              title: '刷新失败，正在显示上次内容',
              message:
                  controller.errorMessage ?? '刷新失败，正在显示上次内容。',
              icon: Icons.cloud_off_rounded,
              actionLabel: '重试',
              actionKey: const Key('news-retry'),
              onAction: controller.refresh,
            ),
          ),
        SliverList.builder(
          itemCount: articles.length,
          itemBuilder: (context, index) {
            final article = articles[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: ApexSpacing.gap12),
              child: NewsCard(
                article: article,
                translation:
                    widget.localizationController.translationFor(article),
                onTap: () => openNewsArticle(
                  context,
                  article,
                  translator: widget.localizationController.translator,
                  onOpenTranslationSettings: _openTranslationSettings,
                ),
                onRetryTranslation: () =>
                    widget.localizationController.retry(article),
                onOpenTranslationSettings: _openTranslationSettings,
              ),
            );
          },
        ),
        SliverToBoxAdapter(
          child: NewsLoadMoreIndicator(controller: controller),
        ),
      ];
    }
    if (controller.status == NewsLoadStatus.error) {
      return [
        SliverToBoxAdapter(
          child: DataStatePanel(
            tone: DataStateTone.danger,
            title: '新闻加载失败',
            message: controller.errorMessage ?? '请检查网络后重试。',
            icon: Icons.cloud_off_rounded,
            actionLabel: '重试',
            actionKey: const Key('news-retry'),
            onAction: controller.refresh,
          ),
        ),
      ];
    }
    if (controller.status == NewsLoadStatus.ready) {
      return const [
        SliverToBoxAdapter(
          child: DataStatePanel(
            key: Key('news-empty'),
            title: '暂无新闻',
            message: '公式 1 官方新闻源当前没有返回文章，未生成占位文章。',
            icon: Icons.newspaper_outlined,
          ),
        ),
      ];
    }
    return [
      SliverList.builder(
        itemCount: 3,
        itemBuilder: (context, index) => const Card(
          margin: EdgeInsets.only(bottom: ApexSpacing.gap12),
          child: SizedBox(height: 130),
        ),
      ),
    ];
  }

}