import 'package:material_ui/material_ui.dart';

import '../data/news_controller.dart';
import '../data/news_localization_controller.dart';
import '../data/race_result_repository.dart';
import '../data/schedule_controller.dart';
import '../domain/race.dart';
import '../widgets/app_scroll_view.dart';
import '../widgets/common.dart';
import '../widgets/news_cards.dart';
import '../widgets/race_summary_card.dart';
import '../widgets/source_badge.dart';
import 'news_page.dart';
import 'race_detail_page.dart';

class HomePage extends StatelessWidget {
  const HomePage({
    super.key,
    required this.controller,
    required this.newsController,
    required this.localizationController,
    required this.resultRepository,
    required this.onOpenSchedule,
  });

  final ScheduleController controller;
  final NewsController newsController;
  final NewsLocalizationController localizationController;
  final RaceResultRepository resultRepository;
  final VoidCallback onOpenSchedule;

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
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
                slivers: [
                  SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '赛程与围场新闻',
                          key: const Key('home-title'),
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 6),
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
                        const SizedBox(height: 18),
                        SectionHeader(
                          '大奖赛周末',
                          action: TextButton(
                            onPressed: onOpenSchedule,
                            child: const Text('完整赛程'),
                          ),
                        ),
                        const SizedBox(height: 8),
                        if (featuredRace != null)
                          RaceSummaryCard(
                            key: const Key('home-featured-race'),
                            race: featuredRace,
                            featured: true,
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
                              padding: EdgeInsets.all(24),
                              child: Text('正在加载大奖赛赛程…'),
                            ),
                          ),
                        const SizedBox(height: 26),
                        SectionHeader(
                          'F1 围场新闻',
                          action: TextButton(
                            onPressed: () => _openNewsPage(context),
                            child: const Text('全部新闻'),
                          ),
                        ),
                        if (localizationController.hasPendingTranslations)
                          const Padding(
                            padding: EdgeInsets.only(bottom: 8),
                            child: Text('中文标题与摘要正在逐条翻译…'),
                          )
                        else if (localizationController.hasFailures)
                          const Padding(
                            padding: EdgeInsets.only(bottom: 8),
                            child: Text('部分中文翻译暂不可用，已保留英文原文。'),
                          ),
                        const SizedBox(height: 10),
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

  Future<void> _refresh() async {
    await Future.wait<void>([controller.refresh(), newsController.refresh()]);
  }

  Race? _featuredRace(SeasonData? data) {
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
        ),
      ),
    );
  }

  List<Widget> _buildNewsSlivers(BuildContext context) {
    if (newsController.articles.isNotEmpty) {
      return [
        if (newsController.status == NewsLoadStatus.error)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(bottom: 10),
              child: Text('新闻刷新失败，当前显示上次获取的内容。'),
            ),
          ),
        SliverList.builder(
          itemCount: newsController.articles.length,
          itemBuilder: (context, index) {
            final article = newsController.articles[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: NewsCard(
                article: article,
                translation: localizationController.translationFor(article),
                onTap: () => openNewsArticle(context, article),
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
        child: Card(
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(switch (newsController.status) {
                  NewsLoadStatus.error =>
                    newsController.errorMessage ?? '新闻加载失败，请重试。',
                  NewsLoadStatus.ready => '新闻源当前没有返回文章。',
                  _ => '正在加载 Formula 1 官方新闻…',
                }),
                if (newsController.status == NewsLoadStatus.error)
                  TextButton.icon(
                    key: const Key('home-news-retry'),
                    onPressed: newsController.refresh,
                    icon: const Icon(Icons.refresh_rounded),
                    label: const Text('重试新闻'),
                  ),
              ],
            ),
          ),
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
        padding: const EdgeInsets.all(22),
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
