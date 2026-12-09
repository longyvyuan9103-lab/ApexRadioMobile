import 'package:material_ui/material_ui.dart';

import '../data/driver_catalog.dart';
import '../data/f1_media_catalog.dart';
import '../data/formula1/formula1_weekend_repository.dart';
import '../data/schedule_controller.dart';
import '../data/team_catalog.dart';
import '../data/team_roster.dart';
import '../domain/race.dart';
import '../theme/apex_spacing.dart';
import '../theme/apex_theme.dart';
import '../widgets/app_scroll_view.dart';
import '../widgets/ui_primitives.dart';
import '../widgets/data_states.dart';
import '../widgets/driver_editorial_gallery.dart';
import '../widgets/network_media.dart';
import '../widgets/season_performance_section.dart';
import '../widgets/source_badge.dart';
import '../widgets/team_editorial_gallery.dart';
import '../widgets/weekend_track_snapshot.dart';

class PaddockPage extends StatefulWidget {
  const PaddockPage({super.key, required this.controller});

  final ScheduleController controller;

  @override
  State<PaddockPage> createState() => _PaddockPageState();
}

class _PaddockPageState extends State<PaddockPage> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final data = widget.controller.data;
        return Scaffold(
          appBar: AppBar(
            title: const Text('车手与车队'),
            actions: [
              SourceBadge(data == null ? '等待数据' : 'Jolpica 数据'),
              const SizedBox(width: 16),
            ],
          ),
          body: SafeArea(
            child: ContentSurface(
              child: AppScrollView(
                onRefresh: widget.controller.refresh,
                padding: ApexInsets.page,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (widget.controller.isLoading) ...[
                      const LinearProgressIndicator(),
                      const SizedBox(height: 12),
                      const Text('正在联网刷新车手与车队积分…'),
                      const SizedBox(height: 16),
                    ],
                    Text(
                      data == null ? '赛季积分榜' : '${data.season} 赛季积分榜',
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '名次、积分与胜场来自 Jolpica F1；高清人物与赛车图片链接来自 Formula 1 官网。',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 20),
                    SegmentedButton<int>(
                      segments: const [
                        ButtonSegment(
                          value: 0,
                          icon: Icon(Icons.person_rounded),
                          label: Text('车手排名'),
                        ),
                        ButtonSegment(
                          value: 1,
                          icon: Icon(Icons.groups_rounded),
                          label: Text('车队排名'),
                        ),
                      ],
                      selected: {_tab},
                      onSelectionChanged: (selection) {
                        setState(() => _tab = selection.first);
                      },
                    ),
                    const SizedBox(height: 18),
                    ..._buildStandings(data),
                    if (data != null) SeasonPerformanceSection(tab: _tab),
                    const SizedBox(height: 12),
                    Text(
                      '官网图片为远程引用，未随应用重新分发或许可。图片加载失败时保留文字资料与排名。',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        height: 1.5,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  List<Widget> _buildStandings(SeasonData? data) {
    if (data == null) {
      final hasError = widget.controller.status == ScheduleLoadStatus.error;
      return [
        DataStatePanel(
          key: const Key('paddock-data-state'),
          tone: hasError ? DataStateTone.danger : DataStateTone.info,
          title: hasError ? '积分榜加载失败' : '正在获取积分榜',
          message: hasError
              ? widget.controller.errorMessage ?? '请检查网络后重试。'
              : '正在获取本赛季车手和车队积分，请稍候。',
          icon: hasError ? Icons.cloud_off_rounded : Icons.leaderboard_outlined,
          actionLabel: hasError ? '重试' : null,
          actionKey: const Key('paddock-retry'),
          onAction: hasError ? widget.controller.refresh : null,
        ),
      ];
    }
    if (_tab == 0) {
      if (data.standings.isEmpty) {
        return const [
          DataStatePanel(
            key: Key('driver-standings-empty'),
            title: '车手积分待发布',
            message: '当前数据源尚未返回车手积分，未生成模拟排名。',
            icon: Icons.person_off_outlined,
          ),
        ];
      }
      return [
        for (final driver in data.standings)
          Padding(
            padding: const EdgeInsets.only(bottom: ApexSpacing.gap12),
            child: _DriverCard(
              driver: driver,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => DriverDetailPage(
                    driver: driver,
                    season: data.season,
                    currentRace: data.nextRace ?? data.races.lastOrNull,
                  ),
                ),
              ),
            ),
          ),
      ];
    }
    if (data.constructorStandings.isEmpty) {
      return const [
        DataStatePanel(
          key: Key('team-standings-empty'),
          title: '车队积分待发布',
          message: '当前数据源尚未返回车队积分，未生成模拟排名。',
          icon: Icons.groups_outlined,
        ),
      ];
    }
    return [
      for (final team in data.constructorStandings)
        Padding(
          padding: const EdgeInsets.only(bottom: ApexSpacing.gap14),
          child: _TeamCard(
            team: team,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => TeamDetailPage(
                  team: team,
                  data: data,
                  currentRace: data.nextRace ?? data.races.lastOrNull,
                ),
              ),
            ),
          ),
        ),
    ];
  }
}

class _DriverCard extends StatelessWidget {
  const _DriverCard({required this.driver, required this.onTap});

  final DriverStanding driver;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      key: Key('driver-standing-${driver.driverId}'),
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: scheme.surfaceContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 108),
          child: Row(
            children: [
              Container(width: 4, color: teamColor(driver.constructorId)),
              const SizedBox(width: 10),
              SizedBox(
                width: 28,
                child: Text(
                  '${driver.position}',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.w900,
                    color: driver.position <= 3
                        ? scheme.primary
                        : scheme.onSurfaceVariant,
                  ),
                ),
              ),
              SizedBox(
                width: 62,
                height: 108,
                child: ColoredBox(
                  color: teamColor(driver.constructorId).withAlpha(25),
                  child: NetworkMedia(
                    url: F1MediaCatalog.driverImage(driver.driverId),
                    fallbackIcon: Icons.person_rounded,
                    fit: BoxFit.contain,
                    alignment: Alignment.bottomCenter,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${driver.name}${driver.number.isEmpty ? '' : '  #${driver.number}'}',
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w800),
                    ),
                    if (driverChineseName(driver.driverId).isNotEmpty)
                      Text(
                        driverChineseName(driver.driverId),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.bodySmall
                            ?.copyWith(color: scheme.onSurfaceVariant),
                      ),
                    const SizedBox(height: 3),
                    Text(
                      driver.team,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                    Text(
                      '${driver.pointsLabel} 分 · ${driver.wins} 胜',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
              const SizedBox(width: 8),
            ],
          ),
        ),
      ),
    );
  }
}

class _TeamCard extends StatelessWidget {
  const _TeamCard({required this.team, required this.onTap});

  final ConstructorStanding team;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      key: Key('team-standing-${team.constructorId}'),
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: scheme.surfaceContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 108),
          child: Row(
            children: [
              Container(width: 4, color: teamColor(team.constructorId)),
              const SizedBox(width: 10),
              SizedBox(
                width: 28,
                child: Text(
                  '${team.position}',
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    color: scheme.primary,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              SizedBox(
                width: 104,
                height: 84,
                child: ColoredBox(
                  color: teamColor(team.constructorId).withAlpha(20),
                  child: NetworkMedia(
                    url: F1MediaCatalog.teamCarImage(
                      team.constructorId,
                      width: 480,
                    ),
                    fallbackIcon: Icons.directions_car_rounded,
                    fit: BoxFit.contain,
                    maxCacheWidth: 560,
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      teamOfficialName(team),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleSmall
                          ?.copyWith(fontWeight: FontWeight.w800, height: 1.2),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      teamDisplayName(team),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.bodySmall
                          ?.copyWith(color: scheme.onSurfaceVariant),
                    ),
                    Text(
                      '${team.pointsLabel} 分 · ${team.wins} 胜',
                      style: Theme.of(context).textTheme.labelMedium?.copyWith(
                        color: scheme.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.chevron_right_rounded),
              const SizedBox(width: 8),
            ],
          ),
        ),
      ),
    );
  }
}

class DriverDetailPage extends StatelessWidget {
  const DriverDetailPage({
    super.key,
    required this.driver,
    required this.season,
    this.currentRace,
    this.weekendRepository,
  });

  final DriverStanding driver;
  final String season;
  final Race? currentRace;
  final WeekendScheduleRepository? weekendRepository;

  @override
  Widget build(BuildContext context) {
    final color = teamColor(driver.constructorId);
    return Scaffold(
      appBar: AppBar(title: Text(driver.code.isEmpty ? '车手详情' : driver.code)),
      body: SafeArea(
        child: ContentSurface(
          child: AppScrollView(
            padding: ApexInsets.page,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [color.withAlpha(90), color.withAlpha(15)],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Stack(
                      children: [
                        // The two official portraits are the background
                        // of the card. The picture is cropped to the
                        // upper body, and the lower half fades into
                        // the page, so the text lies on the picture
                        // instead of below it.
                        DriverPhotoCarousel(
                          driverId: driver.driverId,
                          height: 320,
                          immersive: true,
                        ),
                        Positioned.fill(
                          child: IgnorePointer(
                            child: DecoratedBox(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    Colors.transparent,
                                    Colors.transparent,
                                    ApexColors.background.withAlpha(150),
                                    ApexColors.background.withAlpha(235),
                                  ],
                                  stops: const [0, 0.4, 0.78, 1],
                                ),
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: 22,
                          right: 22,
                          bottom: 18,
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Text(
                                      driver.name,
                                      key: const Key('driver-detail-name'),
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineSmall
                                          ?.copyWith(
                                            fontWeight: FontWeight.w900,
                                            color: Colors.white,
                                          ),
                                    ),
                                    if (driverChineseName(driver.driverId)
                                        .isNotEmpty)
                                      Text(
                                        driverChineseName(driver.driverId),
                                        key: const Key(
                                          'driver-detail-chinese-name',
                                        ),
                                        style: Theme.of(context)
                                            .textTheme
                                            .bodyMedium
                                            ?.copyWith(
                                              color: Colors.white70,
                                            ),
                                      ),
                                  ],
                                ),
                              ),
                              if (driver.number.isNotEmpty)
                                Text(
                                  '#${driver.number}',
                                  key: const Key('driver-detail-number'),
                                  style: Theme.of(context)
                                      .textTheme
                                      .headlineMedium
                                      ?.copyWith(
                                        color: Colors.white70,
                                        fontWeight: FontWeight.w900,
                                      ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                _StatsRow(
                  items: [
                    ('赛季排名', '${driver.position}'),
                    ('积分', driver.pointsLabel),
                    ('分站冠军', '${driver.wins}'),
                  ],
                ),
                if (currentRace != null) ...[
                  const SizedBox(height: 24),
                  WeekendTrackSnapshot(
                    race: currentRace!,
                    repository: weekendRepository,
                  ),
                ],
                const SizedBox(height: 24),
                _InfoList(
                  entries: [
                    (
                      '车队官方英文全称',
                      teamOfficialNameForId(driver.constructorId, driver.team),
                    ),
                    (
                      '车队中文名称',
                      teamNameForId(driver.constructorId, driver.team),
                    ),
                    ('国籍', nationalityDisplayName(driver.nationality)),
                    ('车手代码', driver.code.isEmpty ? '待提供' : driver.code),
                    ('数据赛季', season),
                  ],
                ),
                const SizedBox(height: 22),
                FilledButton.icon(
                  onPressed: () => openExternalLink(
                    context,
                    F1MediaCatalog.driverProfile(driver.driverId),
                  ),
                  icon: const Icon(Icons.open_in_new_rounded),
                  label: const Text('查看 Formula 1 官方车手页'),
                ),
                const SizedBox(height: 16),
                const _DataAttribution(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class TeamDetailPage extends StatelessWidget {
  const TeamDetailPage({
    super.key,
    required this.team,
    required this.data,
    this.currentRace,
    this.weekendRepository,
  });

  final ConstructorStanding team;
  final SeasonData data;
  final Race? currentRace;
  final WeekendScheduleRepository? weekendRepository;

  @override
  Widget build(BuildContext context) {
    final color = teamColor(team.constructorId);
    final roster = teamRosterFor(data, team.constructorId);
    return Scaffold(
      appBar: AppBar(title: Text(teamDisplayName(team))),
      body: SafeArea(
        child: ContentSurface(
          child: AppScrollView(
            padding: ApexInsets.page,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(ApexSpacing.gap18),
                  decoration: BoxDecoration(
                    color: color.withAlpha(25),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: color.withAlpha(80)),
                  ),
                  child: Column(
                    children: [
                      TeamPhotoCarousel(
                        constructorId: team.constructorId,
                        height: 220,
                      ),
                      Text(
                        teamOfficialName(team),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(fontWeight: FontWeight.w900),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        teamDisplayName(team),
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                _StatsRow(
                  items: [
                    ('赛季排名', '${team.position}'),
                    ('积分', team.pointsLabel),
                    ('分站冠军', '${team.wins}'),
                  ],
                ),
                if (currentRace != null) ...[
                  const SizedBox(height: 24),
                  WeekendTrackSnapshot(
                    race: currentRace!,
                    repository: weekendRepository,
                  ),
                ],
                const SizedBox(height: 22),
                _InfoList(
                  entries: [
                    ('国籍', nationalityDisplayName(team.nationality)),
                    ('数据赛季', data.season),
                    (
                      '当前正式车手',
                      roster.currentDrivers.isEmpty
                          ? '当前积分快照未列出'
                          : '${roster.currentDrivers.length} 人',
                    ),
                  ],
                ),
                if (roster.currentDrivers.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  const SectionHeader('当前正式车手'),
                  const SizedBox(height: 6),
                  Text(
                    '按 Formula 1 当前车队阵容筛选；积分和名次仍来自本赛季快照。',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final driver in roster.currentDrivers)
                    _TeamDriverCard(
                      driver: driver,
                      season: data.season,
                      currentRace: currentRace,
                    ),
                ],
                if (roster.otherSeasonEntries.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  const SectionHeader('赛季内其他参赛记录'),
                  const SizedBox(height: 6),
                  Text(
                    '下列记录不计入当前正式阵容，保留用于说明赛季内实际参赛情况。',
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 12),
                  for (final driver in roster.otherSeasonEntries)
                    _TeamDriverCard(
                      driver: driver,
                      season: data.season,
                      currentRace: currentRace,
                      appearanceNote:
                          roster.noteFor(driver.driverId) ??
                          '赛季内曾代表该队参赛，非当前正式阵容。',
                    ),
                ],
                const SizedBox(height: 22),
                FilledButton.icon(
                  onPressed: () => openExternalLink(
                    context,
                    F1MediaCatalog.teamProfile(team.constructorId),
                  ),
                  icon: const Icon(Icons.open_in_new_rounded),
                  label: const Text('查看 Formula 1 官方车队页'),
                ),
                if (hasDocumentedLineupChange(team.constructorId))
                  TextButton.icon(
                    onPressed: () =>
                        openExternalLink(context, lineupChangeSourceUrl),
                    icon: const Icon(Icons.article_outlined),
                    label: const Text('查看红牛阵容调整官方说明'),
                  ),
                const SizedBox(height: 16),
                const _DataAttribution(),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TeamDriverCard extends StatelessWidget {
  const _TeamDriverCard({
    required this.driver,
    required this.season,
    this.currentRace,
    this.appearanceNote,
  });

  final DriverStanding driver;
  final String season;
  final Race? currentRace;
  final String? appearanceNote;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      child: ListTile(
        leading: CircleAvatar(child: Text(driver.code)),
        title: Text(driver.name),
        subtitle: Text(
          '第 ${driver.position} 名 · ${driver.pointsLabel} 分'
          '${appearanceNote == null ? '' : '\n$appearanceNote'}',
        ),
        isThreeLine: appearanceNote != null,
        trailing: const Icon(Icons.chevron_right_rounded),
        onTap: () => Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => DriverDetailPage(
              driver: driver,
              season: season,
              currentRace: currentRace,
            ),
          ),
        ),
      ),
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.items});

  final List<(String, String)> items;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        for (final (index, item) in items.indexed) ...[
          if (index > 0) const SizedBox(width: 10),
          Expanded(
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: ApexSpacing.gap18, horizontal: ApexSpacing.gap8),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surfaceContainer,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                children: [
                  Text(
                    item.$2,
                    style: Theme.of(context).textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w900),
                  ),
                  const SizedBox(height: 4),
                  Text(item.$1, style: Theme.of(context).textTheme.labelSmall),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _InfoList extends StatelessWidget {
  const _InfoList({required this.entries});

  final List<(String, String)> entries;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          for (final entry in entries)
            ListTile(
              title: Text(entry.$1),
              subtitle: Padding(
                padding: const EdgeInsets.only(top: ApexSpacing.gap4),
                child: Text(entry.$2),
              ),
            ),
        ],
      ),
    );
  }
}

class _DataAttribution extends StatelessWidget {
  const _DataAttribution();

  @override
  Widget build(BuildContext context) {
    return Text(
      '积分：Jolpica F1。人物与赛车图：Formula 1 官网远程素材；图片来源不等于开放许可。',
      style: Theme.of(context).textTheme.bodySmall?.copyWith(
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        height: 1.5,
      ),
    );
  }
}

String teamOfficialName(ConstructorStanding team) {
  return F1MediaCatalog.teamFullName(team.constructorId) ?? team.name;
}

String teamOfficialNameForId(String id, String fallback) {
  return F1MediaCatalog.teamFullName(id) ?? fallback;
}

String teamDisplayName(ConstructorStanding team) {
  return teamNameForId(team.constructorId, team.name);
}

String teamNameForId(String id, String fallback) {
  final chinese = teamChineseName(id);
  return chinese.isEmpty ? fallback : chinese;
}

String nationalityDisplayName(String nationality) {
  return _nationalities[nationality] ??
      (nationality.isEmpty ? '待提供' : nationality);
}

const _nationalities = <String, String>{
  'Italian': '意大利',
  'Dutch': '荷兰',
  'British': '英国',
  'Monegasque': '摩纳哥',
  'Australian': '澳大利亚',
  'French': '法国',
  'New Zealander': '新西兰',
  'Argentine': '阿根廷',
  'Brazilian': '巴西',
  'German': '德国',
  'Spanish': '西班牙',
  'Canadian': '加拿大',
  'Thai': '泰国',
  'Finnish': '芬兰',
  'Mexican': '墨西哥',
  'American': '美国',
  'Austrian': '奥地利',
  'Japanese': '日本',
};

Color teamColor(String id) {
  return _teamColors[id] ?? const Color(0xFF9AA0A6);
}

const _teamColors = <String, Color>{
  'mercedes': Color(0xFF27F4D2),
  'ferrari': Color(0xFFE8002D),
  'red_bull': Color(0xFF3671C6),
  'mclaren': Color(0xFFFF8000),
  'rb': Color(0xFF6692FF),
  'alpine': Color(0xFFFF87BC),
  'haas': Color(0xFFB6BABD),
  'audi': Color(0xFFCACDD2),
  'williams': Color(0xFF64C4FF),
  'aston_martin': Color(0xFF229971),
  'cadillac': Color(0xFFD6B26E),
};
