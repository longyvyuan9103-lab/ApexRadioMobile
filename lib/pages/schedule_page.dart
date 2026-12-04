import 'package:material_ui/material_ui.dart';

import '../data/race_result_repository.dart';
import '../data/schedule_controller.dart';
import '../domain/race.dart';
import '../widgets/app_scroll_view.dart';
import '../widgets/common.dart';
import '../widgets/data_states.dart';
import '../widgets/app_refresh_indicator.dart';
import '../widgets/race_summary_card.dart';
import '../widgets/source_badge.dart';
import '../widgets/weekend_live_section.dart';
import 'archive_page.dart';
import 'race_detail_page.dart';

class SchedulePage extends StatefulWidget {
  const SchedulePage({
    super.key,
    required this.controller,
    required this.resultRepository,
  });

  final ScheduleController controller;
  final RaceResultRepository resultRepository;

  @override
  State<SchedulePage> createState() => _SchedulePageState();
}

class _SchedulePageState extends State<SchedulePage> {
  int _filter = 0;
  late final ScrollController _scrollController = ScrollController();

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final data = widget.controller.data;
        return Scaffold(
          appBar: AppBar(
            title: const Text('赛事日程'),
            actions: [
              SourceBadge(data == null ? '等待数据' : '在线数据'),
              IconButton(
                key: const Key('schedule-open-archive'),
                tooltip: '历年赛季',
                onPressed: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const ArchivePage()),
                ),
                icon: const Icon(Icons.history_rounded),
              ),
              IconButton(
                key: const Key('schedule-refresh'),
                tooltip: '刷新赛程',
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
              child: data == null
                  ? _buildInitialState()
                  : _buildSchedule(context, data),
            ),
          ),
        );
      },
    );
  }

  Widget _buildInitialState() {
    if (widget.controller.status == ScheduleLoadStatus.error) {
      return DataErrorPanel(
        message: widget.controller.errorMessage ?? '请稍后重试。',
        onRetry: widget.controller.refresh,
      );
    }
    return const DataLoadingPanel(label: '正在获取赛季赛程与积分榜');
  }

  Widget _buildSchedule(BuildContext context, SeasonData data) {
    final races = data.races.where((race) {
      return switch (_filter) {
        1 => race.status != RaceStatus.completed,
        2 => race.status == RaceStatus.completed,
        _ => true,
      };
    }).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.controller.isLoading) const LinearProgressIndicator(),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${data.season} 赛季',
                style: Theme.of(context).textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              Text(
                '${data.sourceName} · ${data.races.length} 场 · 赛道当地与北京时间',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 5),
              Text(
                '下拉或右上角联网刷新 · 最近获取 ${TimeOfDay.fromDateTime(data.fetchedAt.toLocal()).format(context)}',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 18),
              SegmentedButton<int>(
                segments: const [
                  ButtonSegment(value: 0, label: Text('全部')),
                  ButtonSegment(value: 1, label: Text('待赛')),
                  ButtonSegment(value: 2, label: Text('已赛')),
                ],
                selected: {_filter},
                onSelectionChanged: (selection) {
                  setState(() => _filter = selection.first);
                },
              ),
            ],
          ),
        ),
        Expanded(
          child: AppRefreshIndicator(
            controller: _scrollController,
            onRefresh: widget.controller.refresh,
            child: AppScrollbar(
              controller: _scrollController,
              child: races.isEmpty
                  ? ListView(
                      controller: _scrollController,
                      physics: appScrollPhysics,
                      padding: const EdgeInsets.all(32),
                      children: [
                        DataStatePanel(
                          key: const Key('schedule-empty'),
                          title: '当前筛选条件下没有比赛',
                          message: _filter == 2
                              ? '本赛季尚未有已结束的比赛，或数据源暂未发布赛程。'
                              : '调整筛选条件查看其他比赛，不生成模拟赛程。',
                          icon: Icons.event_busy_rounded,
                          actionLabel: _filter == 0 ? null : '查看全部',
                          onAction: _filter == 0
                              ? null
                              : () => setState(() => _filter = 0),
                        ),
                      ],
                    )
                  : ListView.separated(
                      key: const Key('race-list'),
                      controller: _scrollController,
                      physics: appScrollPhysics,
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                      itemCount: races.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 9),
                      itemBuilder: (context, index) {
                        final race = races[index];
                        final key = Key('schedule-race-${race.round}');
                        if (race.status == RaceStatus.next) {
                          return WeekendLiveSection(
                            key: key,
                            race: race,
                            featured: false,
                            showCountdown: false,
                            onTap: () => _showRaceDetails(context, race),
                          );
                        }
                        return RaceSummaryCard(
                          key: key,
                          race: race,
                          onTap: () => _showRaceDetails(context, race),
                        );
                      },
                    ),
            ),
          ),
        ),
      ],
    );
  }

  void _showRaceDetails(BuildContext context, Race race) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => RaceDetailPage(
          race: race,
          resultRepository: widget.resultRepository,
        ),
      ),
    );
  }
}
