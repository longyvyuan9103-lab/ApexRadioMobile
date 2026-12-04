import 'package:material_ui/material_ui.dart';

import '../data/driver_catalog.dart';
import '../data/driver_editorial_repository.dart';
import '../data/f1_media_catalog.dart';
import '../data/schedule_controller.dart';
import '../data/team_catalog.dart';
import '../data/team_roster.dart';
import '../domain/race.dart';
import '../widgets/app_scroll_view.dart';
import '../widgets/common.dart';
import '../widgets/driver_editorial_gallery.dart';
import '../widgets/media_viewer.dart';
import '../widgets/network_media.dart';
import '../widgets/season_performance_section.dart';
import '../widgets/source_badge.dart';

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
                padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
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
      return [
        Card(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              widget.controller.status == ScheduleLoadStatus.error
                  ? widget.controller.errorMessage ?? '积分加载失败，请下拉重试。'
                  : '正在加载积分榜…',
            ),
          ),
        ),
      ];
    }
    if (_tab == 0) {
      if (data.standings.isEmpty) {
        return const [
          Card(
            child: Padding(
              padding: EdgeInsets.all(24),
              child: Text('当前数据源尚未发布车手积分。'),
            ),
          ),
        ];
      }
      return [
        for (final driver in data.standings)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _DriverCard(
              driver: driver,
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) =>
                      DriverDetailPage(driver: driver, season: data.season),
                ),
              ),
            ),
          ),
      ];
    }
    if (data.constructorStandings.isEmpty) {
      return const [
        Card(
          child: Padding(
            padding: EdgeInsets.all(24),
            child: Text('当前数据源尚未发布车队积分。'),
          ),
        ),
      ];
    }
    return [
      for (final team in data.constructorStandings)
        Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: _TeamCard(
            team: team,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => TeamDetailPage(team: team, data: data),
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: 124,
          child: Row(
            children: [
              Container(width: 4, color: teamColor(driver.constructorId)),
              const SizedBox(width: 14),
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
                width: 72,
                height: 124,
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
              const SizedBox(width: 14),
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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: InkWell(
        onTap: onTap,
        child: Column(
          children: [
            SizedBox(
              height: 124,
              width: double.infinity,
              child: ColoredBox(
                color: teamColor(team.constructorId).withAlpha(20),
                child: NetworkMedia(
                  url: F1MediaCatalog.teamCarImage(
                    team.constructorId,
                    width: 640,
                  ),
                  fallbackIcon: Icons.directions_car_rounded,
                  fit: BoxFit.contain,
                  maxCacheWidth: 720,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 12, 16),
              child: Row(
                children: [
                  Text(
                    '${team.position}',
                    style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                      color: scheme.primary,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          teamOfficialName(team),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w900),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          teamDisplayName(team),
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                        Text(
                          '${team.pointsLabel} 分 · ${team.wins} 胜',
                          style: Theme.of(context).textTheme.bodySmall
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded),
                ],
              ),
            ),
          ],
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
    this.editorialRepository,
  });

  final DriverStanding driver;
  final String season;
  final DriverEditorialRepository? editorialRepository;

  @override
  Widget build(BuildContext context) {
    final color = teamColor(driver.constructorId);
    return Scaffold(
      appBar: AppBar(title: Text(driver.code.isEmpty ? '车手详情' : driver.code)),
      body: SafeArea(
        child: ContentSurface(
          child: AppScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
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
                    borderRadius: BorderRadius.circular(26),
                  ),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 300,
                        width: double.infinity,
                        child: PageView.builder(
                          key: const Key('driver-image-gallery'),
                          physics: const ClampingScrollPhysics(),
                          allowImplicitScrolling: true,
                          itemCount: F1MediaCatalog.driverGallery(
                            driver.driverId,
                          ).length,
                          itemBuilder: (context, index) => GestureDetector(
                            key: Key('driver-image-$index'),
                            onTap: () => openMediaViewer(
                              context,
                              F1MediaCatalog.driverGallery(
                                driver.driverId,
                                fullResolution: true,
                              ),
                              initialIndex: index,
                            ),
                            child: NetworkMedia(
                              url: F1MediaCatalog.driverGallery(
                                driver.driverId,
                              )[index],
                              fallbackIcon: Icons.person_rounded,
                              fit: BoxFit.contain,
                              alignment: Alignment.bottomCenter,
                            ),
                          ),
                        ),
                      ),
                      Text(
                        '左右滑动查看 2 张 Formula 1 官方图片',
                        style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.fromLTRB(22, 8, 22, 22),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    driver.name,
                                    style: Theme.of(context)
                                        .textTheme
                                        .headlineSmall
                                        ?.copyWith(fontWeight: FontWeight.w900),
                                  ),
                                  if (driverChineseName(driver.driverId)
                                      .isNotEmpty)
                                    Text(
                                      driverChineseName(driver.driverId),
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyMedium
                                          ?.copyWith(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                    ),
                                ],
                              ),
                            ),
                            if (driver.number.isNotEmpty)
                              Text(
                                '#${driver.number}',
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
                const SizedBox(height: 24),
                _StatsRow(
                  items: [
                    ('赛季排名', '${driver.position}'),
                    ('积分', driver.pointsLabel),
                    ('分站冠军', '${driver.wins}'),
                  ],
                ),
                const SizedBox(height: 24),
                DriverEditorialGallery(
                  driverId: driver.driverId,
                  repository: editorialRepository,
                ),
                const SizedBox(height: 20),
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
  const TeamDetailPage({super.key, required this.team, required this.data});

  final ConstructorStanding team;
  final SeasonData data;

  @override
  Widget build(BuildContext context) {
    final color = teamColor(team.constructorId);
    final roster = teamRosterFor(data, team.constructorId);
    return Scaffold(
      appBar: AppBar(title: Text(teamDisplayName(team))),
      body: SafeArea(
        child: ContentSurface(
          child: AppScrollView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: color.withAlpha(25),
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(color: color.withAlpha(80)),
                  ),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 220,
                        width: double.infinity,
                        child: NetworkMedia(
                          url: F1MediaCatalog.teamCarImage(team.constructorId),
                          fallbackIcon: Icons.directions_car_rounded,
                          fit: BoxFit.contain,
                        ),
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
                    _TeamDriverCard(driver: driver, season: data.season),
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
    this.appearanceNote,
  });

  final DriverStanding driver;
  final String season;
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
            builder: (_) => DriverDetailPage(driver: driver, season: season),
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
              padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 8),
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
                padding: const EdgeInsets.only(top: 4),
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
