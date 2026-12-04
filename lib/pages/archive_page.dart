import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/circuit_catalog.dart';
import '../data/driver_catalog.dart';
import '../data/f1db/f1db_archive_repository.dart';
import '../data/f1db/f1db_download_repository.dart';
import '../data/team_catalog.dart';
import '../domain/archive.dart';
import '../domain/session_result.dart';
import '../widgets/app_scroll_view.dart';
import '../widgets/bilingual_text.dart';
import '../widgets/common.dart';
import '../widgets/race_display.dart';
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
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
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
                  '按赛季查看冠军、分站与正赛成绩。数据保存在本机，准备完成后查询不依赖实时网络。',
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
                  Text(
                    _download?.updated == true
                        ? '固定数据库已下载并通过完整性检查'
                        : '已复用本地数据库并通过完整性检查',
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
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
                        padding: const EdgeInsets.only(bottom: 12),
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
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('首次使用需要准备约 74 MB 数据'),
            const SizedBox(height: 8),
            const Text(
              '仅在点击后检查本地副本；没有有效副本时下载约 15.7 MB 官方 ZIP。校验和解压完成后保留可离线查询的数据库。',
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

class _ErrorCard extends StatelessWidget {
  const _ErrorCard({required this.error, required this.onRetry});

  final Object error;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    return Card(
      color: Theme.of(context).colorScheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('历年数据暂时不可用'),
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
        padding: const EdgeInsets.all(16),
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
        contentPadding: const EdgeInsets.all(12),
        visualDensity: VisualDensity.compact,
        leading: CircleAvatar(child: Text('${race.round}')),
        title: BilingualText(
          english: race.grandPrixName,
          chinese: raceChineseName(race.grandPrixName),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('${race.date}\n${race.circuitName}'),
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
    return Scaffold(
      appBar: AppBar(title: Text('${race.year} 第 ${race.round} 轮')),
      body: SafeArea(
        child: ContentSurface(
          child: AppScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                BilingualText(
                  english: race.grandPrixName,
                  chinese: raceChineseName(race.grandPrixName),
                  style: Theme.of(context).textTheme.headlineSmall
                      ?.copyWith(fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 8),
                Text(race.officialName),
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
                        leading: const Icon(Icons.route_rounded),
                        title: const Text('赛道'),
                        subtitle: BilingualText(
                          english: race.circuitName,
                          chinese: circuitChineseName(race.circuitName),
                        ),
                      ),
                      ListTile(
                        visualDensity: VisualDensity.compact,
                        leading: const Icon(Icons.straighten_rounded),
                        title: const Text('长度／圈数／官方里程'),
                        subtitle: Text(
                          '${race.courseLengthKm.toStringAsFixed(3)} km · '
                          '${race.laps} 圈 · ${race.distanceKm.toStringAsFixed(3)} km',
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  key: const Key('archive-open-race-result'),
                  onPressed: () => _openResults(context),
                  icon: const Icon(Icons.emoji_events_outlined),
                  label: const Text('查看正赛成绩'),
                ),
                const SizedBox(height: 16),
                const Text('当前最小历年模块提供正赛成绩；练习赛、排位赛和冲刺赛将在后续按上游类型接入。'),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _openResults(BuildContext context) {
    final currentRace = race.toRace();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SessionResultPage(
          race: currentRace,
          session: currentRace.sessions.single,
          type: SessionResultType.race,
          season: '${race.year}',
          resultRepository: repository,
          sourceLabel: F1dbArchiveRepository.sourceName,
          loadingLabel: '正在读取本地历年成绩…',
          sourceDescription: '成绩来源：F1DB v2026.22.0，本地只读查询。与第一名差距保留上游语义；与前一名差距仅在同圈数且绝对总时间完整时计算。车手列固定，其余列可左右滑动。',
        ),
      ),
    );
  }
}

class _ArchiveLicenseCard extends StatelessWidget {
  const _ArchiveLicenseCard();

  @override
  Widget build(BuildContext context) {
    return const Card(
      elevation: 0,
      child: Padding(
        padding: EdgeInsets.all(16),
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
