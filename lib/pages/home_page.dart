import 'package:material_ui/material_ui.dart';

import '../data/network_status.dart';
import '../data/news_controller.dart';
import '../data/news_localization_controller.dart';
import '../data/race_result_repository.dart';
import '../data/translation_settings.dart';
import '../data/schedule_controller.dart';
import '../domain/race.dart';
import '../widgets/app_scroll_view.dart';
import '../widgets/ui_primitives.dart';
import '../widgets/data_states.dart';
import '../widgets/news_cards.dart';
import '../widgets/race_countdown_card.dart';
import '../widgets/race_summary_card.dart';
import '../widgets/source_badge.dart';
import '../widgets/weekend_live_section.dart';
import '../theme/apex_spacing.dart';
import 'news_page.dart';
import 'race_detail_page.dart';
import 'translation_settings_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.controller,
    required this.newsController,
    required this.localizationController,
    required this.resultRepository,
    required this.onOpenSchedule,
    this.networkStatusService,
    this.translationSettings,
  });

  final ScheduleController controller;
  final NewsController newsController;
  final NewsLocalizationController localizationController;
  final RaceResultRepository resultRepository;
  final VoidCallback onOpenSchedule;

  /// The service that says whether the device is online.
  final NetworkStatusService? networkStatusService;

  /// The settings of the translation, so the page can offer them.
  final TranslationSettingsController? translationSettings;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([
        controller,
        newsController,
        localizationController,
      ]),
      builder: (context, _) {
        final data = controller.data;
        final featuredRace = _featuredRace(data);
        return Scaffold(
          appBar: AppBar(
            title: const Text(
              'APEX RADIO',
              style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 1.2),
            ),
            actions: [
              SourceBadge(data == null ? '赛事连接中' : '在线数据'),
              IconButton(
                key: const Key('home-refresh'),
                tooltip: '联网刷新赛程与新闻',
                onPressed: controller.isLoading || newsController.isLoading
                    ? null
                    : _refresh,
                icon: const Icon(Icons.refresh_rounded),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: SafeArea(
            child: ContentSurface(
              child: AppScrollView(
                onRefresh: _refresh,
                onLoadMore: newsController.loadMore,
                padding: const EdgeInsets.fromLTRB(ApexSpacing.gap16, ApexSpacing.gap0, ApexSpacing.gap16, ApexSpacing.gap20),
                slivers: [
                  SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '赛程与围场新闻',
                          key: const Key('home-title'),
                          style: Theme.of(context).textTheme.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          data == null
                              ? '下拉刷新赛程与新闻'
                              : '${data.season} 赛季 · 最近获取 ${TimeOfDay.fromDateTime(data.fetchedAt.toLocal()).format(context)}',
                          key: const Key('home-refresh-status'),
                          style: Theme.of(context).textTheme.labelMedium
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                        if (controller.isLoading ||
                            newsController.isLoading) ...[
                          const SizedBox(height: 12),
                          const LinearProgressIndicator(),
                          const SizedBox(height: 6),
                          const Text('正在联网刷新，请稍候…'),
                        ],
                        const SizedBox(height: 12),
                        SectionHeader(
                          '大奖赛周末',
                          action: TextButton(
                            onPressed: onOpenSchedule,
                            child: const Text('完整赛程'),
                          ),
                        ),
                        const SizedBox(height: 6),
                        if (featuredRace != null && controller.showsNextSeason)
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              RaceSummaryCard(
                                race: featuredRace,
                                featured: true,
                                onTap: () => _openRace(context, featuredRace),
                              ),
                              const SizedBox(height: 8),
                              RaceCountdownCard(race: featuredRace),
                            ],
                          )
                        else if (featuredRace != null)
                          WeekendLiveSection(
                            race: featuredRace,
                            onTap: () => _openRace(context, featuredRace),
                          )
                        else if (controller.status == ScheduleLoadStatus.error)
                          _ScheduleMessageCard(
                            icon: Icons.cloud_off_rounded,
                            title: '赛程加载失败',
                            message: controller.errorMessage ?? '请检查网络后重试。',
                            actionLabel: '重试',
                            onAction: controller.refresh,
                          )
                        else
                          const Card(
                            child: Padding(
                              padding: EdgeInsets.all(ApexSpacing.gap24),
                              child: Text('正在加载大奖赛赛程…'),
                            ),
                          ),
                        const SizedBox(height: 14),
                        SectionHeader(
                          'F1 围场新闻',
                          action: TextButton(
                            onPressed: () => _openNewsPage(context),
                            child: const Text('全部新闻'),
                          ),
                        ),
                        if (localizationController.isOfflineTranslation)
                          const Padding(
                            padding: EdgeInsets.only(bottom: ApexSpacing.gap8),
                            child: Text('网络不可用，当前使用设备端离线机翻。'),
                          )
                        else if (localizationController.hasPendingTranslations)
                          const Padding(
                            padding: EdgeInsets.only(bottom: ApexSpacing.gap8),
                            child: Text('中文标题与摘要正在逐条翻译…'),
                          )
                        else if (localizationController.hasFailures)
                          const Padding(
                            padding: EdgeInsets.only(bottom: ApexSpacing.gap8),
                            child: Text('部分中文翻译暂不可用，已保留英文原文。'),
                          ),
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                  ..._buildNewsSlivers(context),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  /// Opens the settings of the translation, when the page has them.
  ///
  /// A reader who cannot use the public service brings one of their own,
  /// so the failure of a card leads to the place where that is set.
  VoidCallback? _translationSettingsEntry(BuildContext context) {
    final settings = translationSettings;
    if (settings == null) return null;
    return () => openTranslationSettings(context, settings);
  }

  Future<void> _refresh() async {
    await Future.wait<void>([controller.refresh(), newsController.refresh()]);
  }

  /// The race the home page shows at the top.
  ///
  /// While the season runs it is the next race. When the season is over it
  /// is the opener of the season that comes next, because the last race of
  /// a finished season is not something the user can act on.
  Race? _featuredRace(SeasonData? data) {
    final next = controller.nextSeason;
    if (controller.showsNextSeason && next != null && next.races.isNotEmpty) {
      return next.races.first;
    }
    if (data == null || data.races.isEmpty) return null;
    return data.nextRace ?? data.races.last;
  }

  void _openRace(BuildContext context, Race race) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            RaceDetailPage(race: race, resultRepository: resultRepository),
      ),
    );
  }

  void _openNewsPage(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => NewsPage(
          controller: newsController,
          localizationController: localizationController,
          networkStatusService: networkStatusService,
          translationSettings: translationSettings,
        ),
      ),
    );
  }

  List<Widget> _buildNewsSlivers(BuildContext context) {
    // Every article is listed, and the ones that only one source reported
    // carry a small tag. Nothing is folded away and nothing is counted.
    final articles = newsController.articles;
    if (newsController.articles.isNotEmpty) {
      return [
        if (newsController.status == NewsLoadStatus.error)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(bottom: ApexSpacing.gap10),
              child: DataStateBanner(
                title: '新闻刷新失败，正在显示上次内容',
                message: '已获取文章仍可阅读，联网后可重试刷新。',
                icon: Icons.cloud_off_rounded,
                actionLabel: '重试',
                actionKey: const Key('home-news-retry'),
                onAction: newsController.refresh,
              ),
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
                translation: localizationController.translationFor(article),
                onTap: () => openNewsArticle(
                  context,
                  article,
                  translator: localizationController.translator,
                  onOpenTranslationSettings: _translationSettingsEntry(
                    context,
                  ),
                ),
                onRetryTranslation: () => localizationController.retry(article),
                onOpenTranslationSettings: _translationSettingsEntry(
                  context,
                ),
              ),
            );
          },
        ),
        SliverToBoxAdapter(
          child: NewsLoadMoreIndicator(controller: newsController),
        ),
      ];
    }
    return [
      SliverToBoxAdapter(
        child: DataStatePanel(
          title: switch (newsController.status) {
            NewsLoadStatus.error => '新闻加载失败',
            NewsLoadStatus.ready => '暂无新闻',
            _ => '正在获取新闻',
          },
          message: switch (newsController.status) {
            NewsLoadStatus.error => newsController.errorMessage ?? '请检查网络后重试。',
            NewsLoadStatus.ready => '官方新闻源当前没有返回文章，未生成占位文章。',
            _ => '正在加载 Formula 1 官方新闻，请稍候。',
          },
          icon: newsController.status == NewsLoadStatus.error
              ? Icons.cloud_off_rounded
              : Icons.newspaper_outlined,
          tone: newsController.status == NewsLoadStatus.error
              ? DataStateTone.danger
              : DataStateTone.info,
          actionLabel: newsController.status == NewsLoadStatus.error
              ? '重试新闻'
              : null,
          actionKey: const Key('home-news-retry'),
          onAction: newsController.status == NewsLoadStatus.error
              ? newsController.refresh
              : null,
        ),
      ),
    ];
  }
}

class _ScheduleMessageCard extends StatelessWidget {
  const _ScheduleMessageCard({
    required this.icon,
    required this.title,
    required this.message,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      color: Theme.of(context).colorScheme.surfaceContainer,
      child: Padding(
        padding: const EdgeInsets.all(ApexSpacing.gap22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: Theme.of(context).colorScheme.primary),
            const SizedBox(height: 14),
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(message),
            if (actionLabel != null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                key: const Key('home-schedule-retry'),
                onPressed: onAction,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
