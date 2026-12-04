import 'package:material_ui/material_ui.dart';

import '../data/news_controller.dart';
import '../data/news_localization_controller.dart';
import '../widgets/app_scroll_view.dart';
import '../widgets/common.dart';
import '../widgets/news_cards.dart';
import '../widgets/source_badge.dart';

class NewsPage extends StatelessWidget {
  const NewsPage({
    super.key,
    required this.controller,
    required this.localizationController,
  });

  final NewsController controller;
  final NewsLocalizationController localizationController;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([controller, localizationController]),
      builder: (context, _) {
        return Scaffold(
          appBar: AppBar(
            title: const Text('围场新闻'),
            actions: [
              SourceBadge(controller.articles.isEmpty ? '等待数据' : '官方分页'),
              IconButton(
                key: const Key('news-refresh'),
                tooltip: '联网刷新新闻',
                onPressed: controller.isLoading ? null : controller.refresh,
                icon: const Icon(Icons.refresh_rounded),
              ),
              const SizedBox(width: 8),
            ],
          ),
          body: SafeArea(
            child: ContentSurface(
              child: AppScrollView(
                onRefresh: controller.refresh,
                onLoadMore: controller.loadMore,
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
                slivers: [
                  SliverToBoxAdapter(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (controller.isLoading) ...[
                          const LinearProgressIndicator(),
                          const SizedBox(height: 14),
                          const Text('正在联网刷新 Formula 1 新闻…'),
                          const SizedBox(height: 14),
                        ],
                        Text(
                          '来自围场，及时掌握。',
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          controller.fetchedAt == null
                              ? 'Formula 1 官方新闻 · 下拉刷新 · 底部上滑加载更多'
                              : 'Formula 1 官方新闻 · 最近获取 ${_timeLabel(controller.fetchedAt!)} · 底部上滑加载更多',
                          style: Theme.of(context).textTheme.bodyMedium
                              ?.copyWith(
                                color: Theme.of(context)
                                    .colorScheme
                                    .onSurfaceVariant,
                              ),
                        ),
                        const SizedBox(height: 22),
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
    if (controller.articles.isNotEmpty) {
      return [
        if (controller.status == NewsLoadStatus.error)
          SliverToBoxAdapter(
            child: _NewsError(
              message: controller.errorMessage ?? '刷新失败，正在显示上次内容。',
              onRetry: controller.refresh,
            ),
          ),
        SliverList.builder(
          itemCount: controller.articles.length,
          itemBuilder: (context, index) {
            final article = controller.articles[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: NewsCard(
                article: article,
                translation: localizationController.translationFor(article),
                onTap: () => openNewsArticle(context, article),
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
          child: _NewsError(
            message: controller.errorMessage ?? '请检查网络后重试。',
            onRetry: controller.refresh,
          ),
        ),
      ];
    }
    if (controller.status == NewsLoadStatus.ready) {
      return const [
        SliverToBoxAdapter(
          child: Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('新闻源当前没有返回文章。'),
            ),
          ),
        ),
      ];
    }
    return [
      SliverList.builder(
        itemCount: 3,
        itemBuilder: (context, index) => const Card(
          margin: EdgeInsets.only(bottom: 16),
          child: SizedBox(height: 150),
        ),
      ),
    ];
  }

  static String _timeLabel(DateTime value) {
    final local = value.toLocal();
    final hour = local.hour.toString().padLeft(2, '0');
    final minute = local.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

class _NewsError extends StatelessWidget {
  const _NewsError({required this.message, required this.onRetry});

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(Icons.cloud_off_rounded),
            const SizedBox(height: 12),
            Text(message, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('news-retry'),
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('重试'),
            ),
          ],
        ),
      ),
    );
  }
}
