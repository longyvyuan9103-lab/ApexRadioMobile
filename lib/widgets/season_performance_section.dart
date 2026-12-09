import 'package:material_ui/material_ui.dart';

import '../data/driver_catalog.dart';
import '../data/jolpica/jolpica_season_performance_repository.dart';
import '../data/season_performance_repository.dart';
import '../domain/season_performance.dart';
import '../theme/apex_spacing.dart';
import 'ui_primitives.dart';

class SeasonPerformanceSection extends StatefulWidget {
  const SeasonPerformanceSection({
    super.key,
    required this.tab,
    this.repository,
  });

  final int tab;
  final SeasonPerformanceRepository? repository;

  @override
  State<SeasonPerformanceSection> createState() =>
      _SeasonPerformanceSectionState();
}

class _SeasonPerformanceSectionState extends State<SeasonPerformanceSection> {
  late final SeasonPerformanceRepository _repository;
  Future<SeasonPerformance>? _future;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? JolpicaSeasonPerformanceRepository();
  }

  void _load() {
    setState(() {
      _future = _repository.fetchCurrentPerformance();
    });
  }

  @override
  void dispose() {
    if (widget.repository == null) _repository.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final future = _future;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 28),
        const SectionHeader('本赛季得分与完赛情况'),
        const SizedBox(height: 8),
        Text(
          '按已发布的每场正赛结果逐条累计；车队数据按车人次统计，不等于车队分站参赛次数。',
          style: Theme.of(context).textTheme.bodySmall?.copyWith(
            color: Theme.of(context).colorScheme.onSurfaceVariant,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 12),
        if (future == null)
          FilledButton.tonalIcon(
            key: const Key('load-season-performance'),
            onPressed: _load,
            icon: const Icon(Icons.table_chart_outlined),
            label: const Text('加载赛季表现表'),
          )
        else
          FutureBuilder<SeasonPerformance>(
            future: future,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Card(
                  elevation: 0,
                  child: Padding(
                    padding: EdgeInsets.all(ApexSpacing.gap20),
                    child: Column(
                      children: [
                        LinearProgressIndicator(),
                        SizedBox(height: 12),
                        Text('正在汇总本赛季每场正赛结果…'),
                      ],
                    ),
                  ),
                );
              }
              final data = snapshot.data;
              if (snapshot.hasError || data == null) {
                return Card(
                  elevation: 0,
                  child: Padding(
                    padding: const EdgeInsets.all(ApexSpacing.gap18),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('赛季表现加载失败，请稍后重试。'),
                        const SizedBox(height: 10),
                        OutlinedButton.icon(
                          key: const Key('season-performance-retry'),
                          onPressed: _load,
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('重试'),
                        ),
                      ],
                    ),
                  ),
                );
              }
              final entries = widget.tab == 0 ? data.drivers : data.teams;
              return _PerformanceTable(
                key: ValueKey('season-performance-${widget.tab}'),
                entries: entries,
                showChineseName: widget.tab == 0,
              );
            },
          ),
      ],
    );
  }
}

class _PerformanceTable extends StatelessWidget {
  const _PerformanceTable({
    super.key,
    required this.entries,
    required this.showChineseName,
  });

  final List<SeasonPerformanceEntry> entries;
  final bool showChineseName;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      child: SingleChildScrollView(
        key: const Key('season-performance-scroll'),
        scrollDirection: Axis.horizontal,
        physics: const ClampingScrollPhysics(),
        child: Table(
          defaultVerticalAlignment: TableCellVerticalAlignment.middle,
          columnWidths: const {
            0: FixedColumnWidth(235),
            1: FixedColumnWidth(85),
            2: FixedColumnWidth(85),
            3: FixedColumnWidth(85),
            4: FixedColumnWidth(85),
            5: FixedColumnWidth(90),
          },
          border: TableBorder(
            horizontalInside: BorderSide(color: scheme.outlineVariant),
          ),
          children: [
            TableRow(
              decoration: BoxDecoration(color: scheme.surfaceContainerHighest),
              children: const [
                _Cell('DRIVER / TEAM', header: true),
                _Cell('出赛', header: true),
                _Cell('完赛', header: true),
                _Cell('未完赛', header: true),
                _Cell('领奖台', header: true),
                _Cell('正赛积分', header: true),
              ],
            ),
            for (var index = 0; index < entries.length; index++)
              TableRow(
                decoration: BoxDecoration(
                  color: index.isEven
                      ? scheme.surface
                      : scheme.surfaceContainer,
                ),
                children: [
                  _Cell(
                    '${entries[index].name}${showChineseName && driverChineseName(entries[index].id).isNotEmpty ? '\n${driverChineseName(entries[index].id)}' : ''}',
                  ),
                  _Cell('${entries[index].starts}'),
                  _Cell('${entries[index].finishes}'),
                  _Cell('${entries[index].dnfs}'),
                  _Cell('${entries[index].podiums}'),
                  _Cell(_points(entries[index].points)),
                ],
              ),
          ],
        ),
      ),
    );
  }

  static String _points(double value) => value == value.roundToDouble()
      ? value.toInt().toString()
      : value.toStringAsFixed(1);
}

class _Cell extends StatelessWidget {
  const _Cell(this.value, {this.header = false});

  final String value;
  final bool header;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: ApexSpacing.gap12, vertical: ApexSpacing.gap14),
      child: Text(
        value,
        style: Theme.of(context).textTheme.bodySmall?.copyWith(
          fontWeight: header ? FontWeight.w900 : FontWeight.w600,
          height: 1.35,
        ),
      ),
    );
  }
}
