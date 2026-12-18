import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../core/time_format.dart';
import '../data/circuit_catalog.dart';
import '../data/circuit_images.dart';
import '../data/circuit_records.dart';
import '../data/driver_catalog.dart';
import '../data/f1db/f1db_archive_repository.dart';
import '../data/f1db/f1db_download_repository.dart';
import '../data/team_catalog.dart';
import '../domain/archive.dart';
import '../domain/race.dart';
import '../domain/session_result.dart';
import '../theme/apex_spacing.dart';
import '../theme/apex_theme.dart';
import '../widgets/app_scroll_view.dart';
import '../widgets/bilingual_text.dart';
import '../widgets/circuit_outline.dart';
import '../widgets/ui_primitives.dart';
import '../widgets/race_display.dart';
import '../widgets/race_time.dart';
import '../widgets/source_badge.dart';
import 'session_result_page.dart';

class ArchivePage extends StatefulWidget {
  const ArchivePage({super.key, this.repository});

  final ArchiveRepository? repository;

  @override
  State<ArchivePage> createState() => _ArchivePageState();
}

class _ArchivePageState extends State<ArchivePage> {
  late final ArchiveRepository _repository =
      widget.repository ?? F1dbArchiveRepository();
  final List<ArchiveSeason> _seasons = [];
  List<ArchiveRace> _races = const [];
  F1dbDownloadResult? _download;
  Object? _error;
  int? _selectedYear;
  bool _preparing = false;
  bool _ready = false;
  bool _loadingRaces = false;
  int _generation = 0;

  Future<void> _prepare() async {
    final generation = ++_generation;
    setState(() {
      _preparing = true;
      _error = null;
    });
    try {
      final download = await _repository.prepare();
      if (!_isCurrent(generation)) return;
      final seasons = await _repository.seasons();
      if (!_isCurrent(generation)) return;
      if (seasons.isEmpty) {
        throw StateError('历年数据库没有赛季记录');
      }
      final year = _selectedYear ?? seasons.first.year;
      final races = await _repository.races(year);
      if (!_isCurrent(generation)) return;
      setState(() {
        _download = download;
        _seasons
          ..clear()
          ..addAll(seasons);
        _selectedYear = year;
        _races = races;
        _ready = true;
        _preparing = false;
      });
    } catch (error) {
      if (!_isCurrent(generation)) return;
      setState(() {
        _error = error;
        _preparing = false;
      });
    }
  }

  bool _isCurrent(int generation) => mounted && generation == _generation;

  Future<void> _selectSeason(int year, {bool force = false}) async {
    if (!force && year == _selectedYear && _races.isNotEmpty) return;
    final generation = ++_generation;
    setState(() {
      _selectedYear = year;
      _loadingRaces = true;
      _error = null;
    });
    try {
      final races = await _repository.races(year);
      if (!_isCurrent(generation)) return;
      setState(() {
        _races = races;
        _loadingRaces = false;
      });
    } catch (error) {
      if (!_isCurrent(generation)) return;
      setState(() {
        _error = error;
        _loadingRaces = false;
      });
    }
  }

  Future<void> _reloadRaces() async {
    final year = _selectedYear;
    if (year != null) await _selectSeason(year, force: true);
  }

  @override
  void dispose() {
    _generation++;
    unawaited(_repository.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('历年赛季'),
        actions: const [SourceBadge('F1DB 本地只读'), SizedBox(width: 16)],
      ),
      body: SafeArea(
        child: ContentSurface(
          child: AppScrollView(
            onRefresh: _ready ? _reloadRaces : null,
            padding: ApexInsets.page,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '从 1950 开始的赛事档案',
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                Text(
                  '按赛季查看冠军、分站、排位赛与正赛成绩。数据保存在本机，准备完成后查询不依赖实时网络。',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: 20),
                if (!_ready)
                  _PrepareCard(loading: _preparing, onPressed: _prepare),
                if (_error != null) ...[
                  const SizedBox(height: 12),
                  _ErrorCard(
                    error: _error!,
                    onRetry: _ready && _selectedYear != null
                        ? _reloadRaces
                        : _prepare,
                  ),
                ],
                if (_ready) ...[
                  _SeasonSelector(
                    seasons: _seasons,
                    selectedYear: _selectedYear!,
                    loading: _loadingRaces,
                    onSelected: (year) => unawaited(_selectSeason(year)),
                  ),
                  const SizedBox(height: 12),
                  _ArchiveReadyBanner(updated: _download?.updated == true),
                  const SizedBox(height: 20),
                  _ChampionCard(season: _seasonFor(_selectedYear!)),
                  const SizedBox(height: 24),
                  SectionHeader('${_selectedYear!} 年分站 · ${_races.length} 场'),
                  const SizedBox(height: 12),
                  if (_loadingRaces) const LinearProgressIndicator(),
                  if (!_loadingRaces && _races.isEmpty)
                    const StatusMessage(
                      title: '暂无分站记录',
                      message: '这个赛季的固定数据库没有返回分站，不生成模拟赛程。',
                    ),
                  if (!_loadingRaces)
                    for (final race in _races)
                      Padding(
                        padding: const EdgeInsets.only(bottom: ApexSpacing.gap12),
                        child: _RaceCard(
                          race: race,
                          onTap: () => _openRace(race),
                        ),
                      ),
                ],
                const SizedBox(height: 24),
                const _ArchiveLicenseCard(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  ArchiveSeason _seasonFor(int year) =>
      _seasons.firstWhere((season) => season.year == year);

  void _openRace(ArchiveRace race) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ArchiveRacePage(race: race, repository: _repository),
      ),
    );
  }
}

class _PrepareCard extends StatelessWidget {
  const _PrepareCard({required this.loading, required this.onPressed});

  final bool loading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(ApexSpacing.gap20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: scheme.primary.withAlpha(24),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(Icons.storage_rounded, color: scheme.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    '首次使用需要准备约 74 MB 数据',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              '仅在点击后检查本地副本；没有有效副本时下载约 15.7 MB 官方 ZIP。校验和解压完成后保留可离线查询的数据库。',
              style: Theme.of(context).textTheme.bodyMedium
                  ?.copyWith(color: scheme.onSurfaceVariant),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('archive-prepare'),
              onPressed: loading ? null : onPressed,
              icon: const Icon(Icons.download_rounded),
              label: Text(loading ? '正在准备历年数据…' : '准备历年数据'),
            ),
            if (loading) ...[
              const SizedBox(height: 14),
              const LinearProgressIndicator(),
              const SizedBox(height: 8),
              const Text('正在复用或下载、校验并检查数据库完整性。'),
            ],
          ],
        ),
      ),
    );
  }
}

class _ArchiveReadyBanner extends StatelessWidget {
  const _ArchiveReadyBanner({required this.updated});

  final bool updated;

  @override
  Widget build(BuildContext context) {
    final success = context.apexSemanticColors.success;
    return Container(
      key: const Key('archive-ready-status'),
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: ApexSpacing.gap12, vertical: ApexSpacing.gap10),
      decoration: BoxDecoration(
        color: success.withAlpha(18),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: success.withAlpha(80)),
      ),
      child: Row(
        children: [
          Icon(Icons.verified_rounded, size: 18, color: success),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              updated ? '固定数据库已下载并通过完整性检查' : '已复用本地数据库并通过完整性检查',
              style: Theme.of(context).textTheme.bodySmall
                  ?.copyWith(color: success, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.errorContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: scheme.error.withAlpha(110)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(ApexSpacing.gap18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.cloud_off_rounded, color: scheme.error),
                const SizedBox(width: 8),
                Text(
                  '历年数据暂时不可用',
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: scheme.onErrorContainer),
                ),
              ],
            ),
            const SizedBox(height: 8),
            SelectableText('$error', key: const Key('archive-error')),
            const SizedBox(height: 12),
            FilledButton.icon(
              key: const Key('archive-retry'),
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

class _SeasonSelector extends StatelessWidget {
  const _SeasonSelector({
    required this.seasons,
    required this.selectedYear,
    required this.loading,
    required this.onSelected,
  });

  final List<ArchiveSeason> seasons;
  final int selectedYear;
  final bool loading;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<int>(
      key: const Key('archive-season-selector'),
      initialValue: selectedYear,
      decoration: const InputDecoration(
        labelText: '选择赛季',
        border: OutlineInputBorder(),
      ),
      items: [
        for (final season in seasons)
          DropdownMenuItem(
            value: season.year,
            child: Text('${season.year} 赛季 · ${season.raceCount} 场'),
          ),
      ],
      onChanged: loading
          ? null
          : (value) {
              if (value != null) onSelected(value);
            },
    );
  }
}

class _ChampionCard extends StatelessWidget {
  const _ChampionCard({required this.season});

  final ArchiveSeason season;

  @override
  Widget build(BuildContext context) {
    final driver = season.driverChampion;
    final constructor = season.constructorChampion;
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(ApexSpacing.gap16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader('赛季冠军'),
            const SizedBox(height: 8),
            ListTile(
              contentPadding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
              leading: const Icon(Icons.emoji_events_rounded),
              title: driver == null
                  ? const Text('车手冠军待提供')
                  : BilingualText(
                      english: driver.name,
                      chinese: driverChineseName(driver.id),
                    ),
              subtitle: Text(
                driver == null ? '固定数据库没有该记录' : '${driver.pointsLabel} 分',
              ),
            ),
            ListTile(
              contentPadding: EdgeInsets.zero,
              visualDensity: VisualDensity.compact,
              leading: const Icon(Icons.groups_rounded),
              title: constructor == null
                  ? const Text('该赛季无车队冠军记录')
                  : BilingualText(
                      english: constructor.name,
                      chinese: teamChineseName(constructor.id),
                    ),
              subtitle: Text(
                constructor == null
                    ? '早期赛季可能尚未设立车队锦标赛'
                    : '${constructor.pointsLabel} 分',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RaceCard extends StatelessWidget {
  const _RaceCard({required this.race, required this.onTap});

  final ArchiveRace race;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final circuitChinese = circuitChineseName(race.circuitName);
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      child: ListTile(
        key: Key('archive-race-${race.year}-${race.round}'),
        contentPadding: const EdgeInsets.all(ApexSpacing.gap12),
        visualDensity: VisualDensity.compact,
        leading: CircleAvatar(child: Text('${race.round}')),
        title: BilingualText(
          english: race.grandPrixName,
          chinese: raceChineseName(race.grandPrixName),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${race.scheduleLabel}\n${race.circuitName}'),
            if (circuitChinese.isNotEmpty)
              Text(
                circuitChinese,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
        isThreeLine: true,
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: onTap,
      ),
    );
  }
}

class ArchiveRacePage extends StatelessWidget {
  const ArchiveRacePage({
    super.key,
    required this.race,
    required this.repository,
  });

  final ArchiveRace race;
  final ArchiveRepository repository;

  @override
  Widget build(BuildContext context) {
    final circuitId = race.circuitId.replaceAll('-', '_');
    final modernCircuitImage = race.year >= 2018
        ? officialDetailedCircuitImage(circuitId, season: '${race.year}')
        : null;
    final facts = circuitFactsFor(circuitId, season: '${race.year}');
    final record = circuitRaceLapRecord(circuitId);
    final currentRace = race.toRace();
    return Scaffold(
      appBar: AppBar(title: Text('${race.year} 第 ${race.round} 轮')),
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
                        color: Theme.of(context).colorScheme.primary,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const Spacer(),
                    const StatusPill('F1DB 已收录', color: Color(0xFFE10600)),
                  ],
                ),
                const SizedBox(height: 10),
                BilingualText(
                  english: race.grandPrixName,
                  chinese: raceChineseName(race.grandPrixName),
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                Text(race.officialName),
                const SizedBox(height: 6),
                Text(
                  '${race.placeName} · ${race.countryName}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                _ArchiveCircuitVisual(
                  imageUrl: modernCircuitImage,
                  circuitId: circuitId,
                  allowLocalOutline: race.year >= 2018 && facts != null,
                ),
                const SizedBox(height: 20),
                Card(
                  elevation: 0,
                  child: Column(
                    children: [
                      ListTile(
                        visualDensity: VisualDensity.compact,
                        leading: const Icon(Icons.calendar_today_rounded),
                        title: const Text('比赛日期'),
                        subtitle: Text(race.date),
                      ),
                      ListTile(
                        visualDensity: VisualDensity.compact,
                        leading: const Icon(Icons.schedule_rounded),
                        title: const Text('比赛时间'),
                        subtitle: Text(
                          _archiveTimingDescription(
                            '比赛',
                            race.raceStart,
                            race.date,
                            race.circuitId,
                          ),
                        ),
                      ),
                      ListTile(
                        visualDensity: VisualDensity.compact,
                        leading: const Icon(Icons.timer_outlined),
                        title: const Text('排位赛时间'),
                        subtitle: Text(
                          _archiveTimingDescription(
                            '排位赛',
                            race.qualifyingStart,
                            race.qualifyingDate,
                            race.circuitId,
                          ),
                        ),
                      ),
                      ListTile(
                        visualDensity: VisualDensity.compact,
                        leading: const Icon(Icons.route_rounded),
                        title: const Text('赛道'),
                        subtitle: BilingualText(
                          english: race.circuitName,
                          chinese: circuitChineseName(race.circuitName),
                        ),
                      ),
                      ListTile(
                        visualDensity: VisualDensity.compact,
                        leading: const Icon(Icons.layers_outlined),
                        title: const Text('赛道布局'),
                        subtitle: Text(
                          race.circuitLayoutId.isEmpty
                              ? '未查询到布局编号'
                              : race.circuitLayoutId,
                        ),
                      ),
                      ListTile(
                        visualDensity: VisualDensity.compact,
                        leading: const Icon(Icons.location_on_outlined),
                        title: const Text('赛道经纬度'),
                        subtitle: Text(race.coordinatesLabel),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _ArchiveCircuitStats(race: race),
                if (record != null) ...[
                  const SizedBox(height: 12),
                  Card(
                    elevation: 0,
                    margin: EdgeInsets.zero,
                    child: ListTile(
                      leading: const Icon(Icons.military_tech_outlined),
                      title: const Text('Formula 1 官方正赛最快圈纪录'),
                      subtitle: Text(
                        '${record.driver} · ${record.lapTime} · ${record.year} 年',
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                const SectionHeader('快速查看赛事环节'),
                const SizedBox(height: 8),
                Row(
                  children: [
                    OutlinedButton.icon(
                      key: const Key('archive-open-qualifying-result'),
                      onPressed: () => _openQualifyingResults(context),
                      icon: const Icon(Icons.timer_outlined),
                      label: const Text('排位赛'),
                    ),
                    const SizedBox(width: 10),
                    FilledButton.icon(
                      key: const Key('archive-open-race-result'),
                      onPressed: () => _openResults(context),
                      icon: const Icon(Icons.emoji_events_outlined),
                      label: const Text('正赛'),
                    ),
                  ],
                ),
                const SizedBox(height: 22),
                const SectionHeader('大奖赛周末阶段'),
                const SizedBox(height: 8),
                const Text('时间、成绩状态和来源均按 F1DB 固定数据库显示；未收录时不生成模拟值。'),
                const SizedBox(height: 10),
                Card(
                  elevation: 0,
                  margin: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (final session in currentRace.sessions)
                        _ArchiveSessionTile(
                          session: session,
                          timing: _archiveTimingDescription(
                            session.name,
                            session.start,
                            session.name == '排位赛'
                                ? race.qualifyingDate
                                : race.date,
                            race.circuitId,
                          ),
                          onTap: session.name == '正赛'
                              ? () => _openResults(context)
                              : session.name == '排位赛'
                              ? () => _openQualifyingResults(context)
                              : null,
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const Text(
                  '当前历年模块提供排位赛和正赛成绩；练习赛与冲刺赛仍待后续接入。'
                  '赛道技术参数、布局编号、地点与经纬度来自 F1DB；'
                  '官方赛道图仅对已核实的现代赛道展示，历史布局不另行推断。',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openResults(BuildContext context) {
    final currentRace = race.toRace();
    final session = currentRace.sessions.firstWhere(
      (session) => session.name == '正赛',
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SessionResultPage(
          race: currentRace,
          session: session,
          type: SessionResultType.race,
          season: '${race.year}',
          resultRepository: repository,
          sourceLabel: F1dbArchiveRepository.sourceName,
          loadingLabel: '正在读取本地历年成绩…',
          timingDescription: _archiveTimingDescription(
            '正赛',
            race.raceStart,
            race.date,
            race.circuitId,
          ),
          sourceDescription: '成绩来源：F1DB v2026.22.0，本地只读查询。与第一名差距保留上游语义；与前一名差距仅在同圈数且绝对总时间完整时计算。已核实的车手显示官方头像与三字缩写，其余使用车队色缩写；车手列固定，其余列可左右滑动。',
        ),
      ),
    );
  }

  void _openQualifyingResults(BuildContext context) {
    final currentRace = race.toRace();
    final session = currentRace.sessions.firstWhere(
      (session) => session.name == '排位赛',
    );
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SessionResultPage(
          race: currentRace,
          session: session,
          type: SessionResultType.qualifying,
          season: '${race.year}',
          resultRepository: repository,
          sourceLabel: F1dbArchiveRepository.sourceName,
          loadingLabel: '正在读取本地历年排位赛…',
          timingDescription: _archiveTimingDescription(
            '排位赛',
            race.qualifyingStart,
            race.qualifyingDate,
            race.circuitId,
          ),
          sourceDescription: '排位赛来源：F1DB v2026.22.0，本地只读查询。Q1、Q2、Q3 分别按对应阶段单圈时间排序；没有有效时间的阶段不生成模拟成绩。已核实的车手显示官方头像与三字缩写，其余使用车队色缩写；车手列固定，其余列可左右滑动。',
        ),
      ),
    );
  }
}

class _ArchiveCircuitVisual extends StatelessWidget {
  const _ArchiveCircuitVisual({
    required this.imageUrl,
    required this.circuitId,
    required this.allowLocalOutline,
  });

  final String? imageUrl;
  final String circuitId;
  final bool allowLocalOutline;

  @override
  Widget build(BuildContext context) {
    final source = imageUrl;
    final scheme = Theme.of(context).colorScheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(ApexSpacing.gap12, ApexSpacing.gap10, ApexSpacing.gap12, ApexSpacing.gap12),
      decoration: BoxDecoration(
        color: scheme.surfaceContainer,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: scheme.outlineVariant),
      ),
      child: Column(
        children: [
          AspectRatio(
            aspectRatio: 1.45,
            child: source != null
                ? Image.network(
                    source,
                    fit: BoxFit.contain,
                    errorBuilder: (context, error, stackTrace) =>
                        _fallback(context),
                  )
                : _fallback(context),
          ),
          const SizedBox(height: 6),
          Text(
            source == null
                ? '未查询到该届对应赛道图'
                : 'Formula 1 官方彩色赛道图 · 历史布局以 F1DB 布局编号为准',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.labelSmall
                ?.copyWith(color: scheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _fallback(BuildContext context) {
    if (allowLocalOutline) {
      return CircuitOutline(circuitId: circuitId, showCaption: false);
    }
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.map_outlined,
            size: 42,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 8),
          const Text('该赛季赛道图未查询到'),
        ],
      ),
    );
  }
}

class _ArchiveCircuitStats extends StatelessWidget {
  const _ArchiveCircuitStats({required this.race});

  final ArchiveRace race;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = (constraints.maxWidth - 8) / 2;
        return Wrap(
          spacing: ApexSpacing.gap8,
          runSpacing: ApexSpacing.gap8,
          children: [
            SizedBox(
              width: width,
              child: _ArchiveStat(
                '赛道长度',
                '${race.courseLengthKm.toStringAsFixed(3)} km',
              ),
            ),
            SizedBox(
              width: width,
              child: _ArchiveStat('正赛圈数', '${race.laps} 圈'),
            ),
            SizedBox(
              width: width,
              child: _ArchiveStat(
                '官方总里程',
                '${race.distanceKm.toStringAsFixed(3)} km',
              ),
            ),
            SizedBox(
              width: width,
              child: _ArchiveStat(
                '弯角数',
                race.turns == null ? '未查询到' : '${race.turns} 个',
              ),
            ),
          ],
        );
      },
    );
  }
}

class _ArchiveStat extends StatelessWidget {
  const _ArchiveStat(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: ApexSpacing.gap14, horizontal: ApexSpacing.gap8),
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
          const SizedBox(height: 4),
          Text(label, style: Theme.of(context).textTheme.labelSmall),
        ],
      ),
    );
  }
}

class _ArchiveSessionTile extends StatelessWidget {
  const _ArchiveSessionTile({
    required this.session,
    required this.timing,
    required this.onTap,
  });

  final RaceSession session;
  final String timing;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      key: Key('archive-session-${session.name}'),
      dense: true,
      visualDensity: VisualDensity.compact,
      leading: Icon(
        onTap == null ? Icons.schedule_outlined : Icons.timeline_rounded,
      ),
      title: Text(session.name),
      subtitle: Text('$timing\n${onTap == null ? '成绩待接入' : 'F1DB 成绩可查询'}'),
      trailing: Icon(
        onTap == null ? Icons.more_horiz_rounded : Icons.chevron_right_rounded,
      ),
      onTap: onTap,
    );
  }
}

String _archiveTimingDescription(
  String label,
  DateTime? start,
  String date,
  String circuitId,
) {
  if (start == null) {
    if (date.isEmpty) return '$label时间：未查询到';
    return '$label时间：未查询到具体时刻（F1DB 日期 $date）';
  }
  final normalizedCircuitId = circuitId.replaceAll('-', '_');
  final utcDate = formatIsoDate(start);
  final utcTime = formatClockTime(start);
  return '$label时间：$utcDate $utcTime UTC\n'
      '赛道当地：${circuitTimeLabel(start, normalizedCircuitId)}\n'
      '北京时间：${beijingTimeLabel(start)}';
}

class _ArchiveLicenseCard extends StatelessWidget {
  const _ArchiveLicenseCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      elevation: 0,
      child: Padding(
        padding: EdgeInsets.all(ApexSpacing.gap16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SectionHeader('数据与许可'),
            SizedBox(height: 8),
            SelectableText(
              'F1DB · Marcel Overdijk 与贡献者\n'
              '固定 Release v2026.22.0；数据库内容未修改。\n'
              '许可：Creative Commons Attribution 4.0 International\n'
              'https://github.com/f1db/f1db\n'
              'https://creativecommons.org/licenses/by/4.0/\n'
              'F1DB 许可不覆盖 Formula 1 商标、新闻或图片。',
            ),
          ],
        ),
      ),
    );
  }
}
