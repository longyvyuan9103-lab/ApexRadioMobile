import 'package:material_ui/material_ui.dart';

import '../data/circuit_catalog.dart';
import '../data/circuit_images.dart';
import '../data/circuit_records.dart';
import '../data/race_result_repository.dart';
import '../domain/race.dart';
import '../domain/session_result.dart';
import '../widgets/app_scroll_view.dart';
import '../widgets/circuit_outline.dart';
import '../widgets/ui_primitives.dart';
import '../widgets/network_media.dart';
import '../widgets/race_display.dart';
import '../widgets/race_session_highlights.dart';
import '../widgets/race_time.dart';
import '../theme/apex_spacing.dart';
import 'session_result_page.dart';

class RaceDetailPage extends StatelessWidget {
  const RaceDetailPage({
    super.key,
    required this.race,
    this.season = 'current',
    this.resultRepository,
  });

  final Race race;
  final String season;
  final RaceResultRepository? resultRepository;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final facts = circuitFactsFor(race.circuitId, season: race.season);
    final record = circuitRaceLapRecord(race.circuitId);
    final detailedImage = officialDetailedCircuitImage(
      race.circuitId,
      season: race.season,
    );
    final raceSeason = int.tryParse(race.season) ?? 0;
    return Scaffold(
      appBar: AppBar(title: const Text('大奖赛详情')),
      body: SafeArea(
        child: ContentSurface(
          child: AppScrollView(
            padding: ApexInsets.page,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'ROUND ${race.round.toString().padLeft(2, '0')}',
                      style: Theme.of(context).textTheme.labelLarge?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const Spacer(),
                    StatusPill(
                      _raceStatusLabel(),
                      color: _raceStatusColor(scheme),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Text(
                  raceDisplayName(race),
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 6),
                Text(race.name, style: Theme.of(context).textTheme.bodySmall),
                const SizedBox(height: 6),
                Text('${race.circuit}\n${race.location} · ${race.country}'),
                const SizedBox(height: 16),
                if (race.sessions.isNotEmpty) ...[
                  Row(
                    children: [
                      Icon(
                        Icons.flag_outlined,
                        size: 20,
                        color: scheme.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '快速查看赛事环节',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    key: const Key('race-session-shortcuts'),
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final (index, session)
                            in _quickSessions().indexed) ...[
                          if (index > 0) const SizedBox(width: 8),
                          OutlinedButton(
                            key: Key('race-session-shortcut-${session.name}'),
                            onPressed: _resultType(session) == null
                                ? null
                                : () => _openSession(context, session),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  _resultType(session) == null
                                      ? Icons.schedule_outlined
                                      : Icons.timeline_rounded,
                                  size: 18,
                                ),
                                const SizedBox(width: 7),
                                Column(
                                  mainAxisSize: MainAxisSize.min,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(_shortSessionLabel(session.name)),
                                    Text(
                                      _sessionStatusLabel(session),
                                      style: Theme.of(context)
                                          .textTheme
                                          .labelSmall
                                          ?.copyWith(
                                            color: scheme.onSurfaceVariant,
                                          ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                if (facts != null)
                  Container(
                    padding: const EdgeInsets.fromLTRB(ApexSpacing.gap14, ApexSpacing.gap8, ApexSpacing.gap14, ApexSpacing.gap12),
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainer,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: scheme.outlineVariant),
                    ),
                    child: detailedImage == null
                        ? CircuitOutline(circuitId: race.circuitId)
                        : _OfficialCircuitImage(
                            url: detailedImage,
                            circuitId: race.circuitId,
                          ),
                  )
                else
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(ApexSpacing.gap20),
                      child: Text('这条赛道的轮廓与官方技术参数待核验。'),
                    ),
                  ),
                if (resultRepository != null) ...[
                  const SizedBox(height: 12),
                  PolePositionCard(
                    race: race,
                    season: season,
                    repository: resultRepository!,
                  ),
                  SeasonFastestLapCard(
                    race: race,
                    season: season,
                    repository: resultRepository!,
                  ),
                ],
                const SizedBox(height: 16),
                if (facts != null) ...[
                  _CircuitStats(facts: facts, season: raceSeason),
                  const SizedBox(height: 12),
                ],
                if (record != null) ...[
                  Card(
                    elevation: 0,
                    margin: EdgeInsets.zero,
                    child: ListTile(
                      leading: const Icon(Icons.military_tech_outlined),
                      title: const Text('官方正赛最快圈纪录'),
                      subtitle: Padding(
                        padding: const EdgeInsets.only(top: ApexSpacing.gap6),
                        child: Text(
                          '${record.driver} · ${record.lapTime} · ${record.year} 年',
                          key: const Key('circuit-race-lap-record'),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                Card(
                  elevation: 0,
                  margin: EdgeInsets.zero,
                  child: ListTile(
                    leading: const Icon(Icons.location_on_outlined),
                    title: const Text('赛道经纬度'),
                    subtitle: Text(race.coordinatesLabel),
                  ),
                ),
                const SizedBox(height: 28),
                const SectionHeader('大奖赛周末阶段'),
                const SizedBox(height: 6),
                Text(
                  '点击练习赛、排位赛、正赛或冲刺赛查看数据源已发布成绩。未发布时保留空状态。',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant, height: 1.5),
                ),
                const SizedBox(height: 12),
                Card(
                  elevation: 0,
                  margin: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (final session in race.sessions)
                        _SessionTile(
                          session: session,
                          status: _sessionStatusLabel(session),
                          onTap: _resultType(session) == null
                              ? null
                              : () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => SessionResultPage(
                                      race: race,
                                      session: session,
                                      type: _resultType(session)!,
                                      season: season,
                                      resultRepository: resultRepository,
                                    ),
                                  ),
                                ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Text(
                  '“已完赛”与“未开始”来自当前赛历日期分类；实时比赛中、延迟开赛和赛会状态尚未接入，不依据计划时间推断。赛程与赛道经纬度：Jolpica F1；练习赛：OpenF1；官方技术参数、正赛最快圈纪录与彩色赛道图：Formula 1，核验于 2026-12-08。',
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: scheme.onSurfaceVariant, height: 1.55),
                ),
                if (facts != null) ...[
                  const SizedBox(height: 18),
                  OutlinedButton.icon(
                    key: const Key('circuit-official-source'),
                    onPressed: () =>
                        openExternalLink(context, facts.officialUrl),
                    icon: const Icon(Icons.open_in_new_rounded),
                    label: const Text('查看 Formula 1 官方赛道页'),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openSession(BuildContext context, RaceSession session) {
    final type = _resultType(session);
    if (type == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SessionResultPage(
          race: race,
          session: session,
          type: type,
          season: season,
          resultRepository: resultRepository,
        ),
      ),
    );
  }

  List<RaceSession> _quickSessions() => race.sessions
      .where((session) => session.name == '排位赛' || session.name == '正赛')
      .toList();

  String _shortSessionLabel(String name) => switch (name) {
    '第一次练习' => '一练',
    '第二次练习' => '二练',
    '第三次练习' => '三练',
    '排位赛' => '排位赛',
    '正赛' => '正赛',
    '冲刺赛' => '冲刺',
    _ => name,
  };

  String _raceStatusLabel() {
    if (race.status == RaceStatus.completed) return '已完赛';
    if (race.status == RaceStatus.next) {
      final start = race.start;
      if (start != null && _isToday(start)) return '比赛日 · 状态待确认';
      return '下一站';
    }
    return '未开始';
  }

  Color _raceStatusColor(ColorScheme scheme) {
    if (race.status == RaceStatus.completed) return scheme.onSurfaceVariant;
    if (race.status == RaceStatus.next) return scheme.secondary;
    return scheme.tertiary;
  }

  bool _isToday(DateTime value) {
    final local = value.toLocal();
    final now = DateTime.now();
    return local.year == now.year &&
        local.month == now.month &&
        local.day == now.day;
  }

  SessionResultType? _resultType(RaceSession session) {
    return switch (session.name) {
      '正赛' => SessionResultType.race,
      '排位赛' => SessionResultType.qualifying,
      '冲刺赛' => SessionResultType.sprint,
      '第一次练习' => SessionResultType.practice1,
      '第二次练习' => SessionResultType.practice2,
      '第三次练习' => SessionResultType.practice3,
      _ => null,
    };
  }

  String _sessionStatusLabel(RaceSession session) {
    final start = session.start;
    if (start == null) return '时间待定';
    if (DateTime.now().isBefore(start)) return '未开始';
    if (_resultType(session) == null) return '成绩待接入';
    return '成绩可查询';
  }
}

class _OfficialCircuitImage extends StatelessWidget {
  const _OfficialCircuitImage({required this.url, required this.circuitId});

  final String url;
  final String circuitId;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(16),
          child: AspectRatio(
            aspectRatio: 1.45,
            child: Image.network(
              url,
              fit: BoxFit.contain,
              loadingBuilder: (context, child, progress) {
                if (progress == null) return child;
                return const Center(child: CircularProgressIndicator());
              },
              errorBuilder: (context, error, stackTrace) =>
                  CircuitOutline(circuitId: circuitId, showCaption: false),
            ),
          ),
        ),
        const SizedBox(height: 5),
        Text(
          'Formula 1 官方彩色赛道图 · 弯角与区域以原图标识为准',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.labelSmall
              ?.copyWith(color: Theme.of(context).colorScheme.onSurfaceVariant),
        ),
      ],
    );
  }
}

class _SessionTile extends StatelessWidget {
  const _SessionTile({
    required this.session,
    required this.status,
    required this.onTap,
  });

  final RaceSession session;
  final String status;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      key: Key('race-session-${session.name}'),
      dense: true,
      visualDensity: VisualDensity.compact,
      minVerticalPadding: 8,
      leading: Icon(
        onTap == null ? Icons.schedule_rounded : Icons.emoji_events_outlined,
        size: 20,
      ),
      title: Text(session.name),
      subtitle: Text(
        '北京时间 ${beijingTimeLabel(session.start, hasExplicitTime: session.hasExplicitTime)} · $status',
        maxLines: 2,
      ),
      trailing: Icon(
        onTap == null ? Icons.more_horiz_rounded : Icons.chevron_right_rounded,
      ),
      onTap: onTap,
    );
  }
}

class _CircuitStats extends StatelessWidget {
  const _CircuitStats({required this.facts, required this.season});

  final CircuitFacts facts;

  /// The season of the race the values are shown for.
  final int season;

  /// True when the lap count and the race distance come from an earlier
  /// season, because the official page of the season does not publish them
  /// yet.
  bool get _isFromEarlierSeason =>
      season > 0 &&
      facts.lapsDistanceSeason > 0 &&
      facts.lapsDistanceSeason != season;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(child: _Stat('赛道长度', facts.lengthLabel)),
            const SizedBox(width: 8),
            Expanded(child: _Stat('正赛圈数', facts.lapsLabel)),
            const SizedBox(width: 8),
            Expanded(child: _Stat('官方总里程', facts.raceDistanceLabel)),
          ],
        ),
        if (_isFromEarlierSeason) ...[
          const SizedBox(height: 8),
          Text(
            '圈数与正赛距离取自 ${facts.lapsDistanceSeason} 赛季官方页公布值，'
            '$season 赛季官方页尚未公布。',
            key: const Key('circuit-laps-distance-source'),
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Theme.of(context).colorScheme.onSurfaceVariant,
              height: 1.5,
            ),
          ),
        ],
      ],
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: ApexSpacing.gap16, horizontal: ApexSpacing.gap6),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainer,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            value,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 5),
          Text(label, style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    );
  }
}
