import 'package:material_ui/material_ui.dart';

import '../data/cached_race_result_repository.dart';
import '../data/composite_race_result_repository.dart';
import '../data/driver_catalog.dart';
import '../data/race_repository.dart';
import '../data/race_result_repository.dart';
import '../data/team_catalog.dart';
import '../domain/race.dart';
import '../domain/session_result.dart';
import '../widgets/app_scroll_view.dart';
import '../widgets/bilingual_text.dart';
import '../widgets/common.dart';
import '../widgets/race_display.dart';
import '../widgets/race_time.dart';
import '../widgets/source_badge.dart';

class SessionResultPage extends StatefulWidget {
  const SessionResultPage({
    super.key,
    required this.race,
    required this.session,
    required this.type,
    this.season = 'current',
    this.resultRepository,
    this.sourceLabel,
    this.loadingLabel = '正在联网获取已发布成绩…',
    this.sourceDescription,
  });

  final Race race;
  final RaceSession session;
  final SessionResultType type;
  final String season;
  final RaceResultRepository? resultRepository;
  final String? sourceLabel;
  final String loadingLabel;
  final String? sourceDescription;

  @override
  State<SessionResultPage> createState() => _SessionResultPageState();
}

class _SessionResultPageState extends State<SessionResultPage> {
  late final RaceResultRepository _repository;
  late Future<SessionResult> _result;
  int _qualifyingPart = 0;

  @override
  void initState() {
    super.initState();
    _repository =
        widget.resultRepository ??
        CachedRaceResultRepository(CompositeRaceResultRepository());
    _load();
  }

  void _load({bool force = false}) {
    _result = _repository.fetchResult(
      season: widget.season,
      round: widget.race.round,
      type: widget.type,
      sessionStart: widget.session.start,
      force: force,
    );
  }

  Future<void> _refresh() async {
    setState(() => _load(force: true));
    try {
      await _result;
    } on Object {
      // FutureBuilder presents the error; refresh itself must not rethrow it.
    }
  }

  @override
  void dispose() {
    if (widget.resultRepository == null) _repository.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final usesOpenF1 =
        widget.type.isPractice || widget.type == SessionResultType.qualifying;
    return Scaffold(
      appBar: AppBar(
        title: Text('${widget.session.name}成绩'),
        actions: [
          SourceBadge(
            widget.sourceLabel ?? (usesOpenF1 ? 'OpenF1 数据' : 'Jolpica 数据'),
          ),
          const SizedBox(width: 16),
        ],
      ),
      body: SafeArea(
        child: ContentSurface(
          child: AppScrollView(
            onRefresh: _refresh,
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            child: FutureBuilder<SessionResult>(
              future: _result,
              builder: (context, snapshot) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BilingualText(
                      english: widget.race.name,
                      chinese: raceChineseName(widget.race.name),
                      style: Theme.of(context).textTheme.headlineSmall
                          ?.copyWith(fontWeight: FontWeight.w900),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '第 ${widget.race.round} 轮 · ${widget.session.name}\n'
                      '赛道当地 ${circuitTimeLabel(widget.session.start, widget.race.circuitId, hasExplicitTime: widget.session.hasExplicitTime)}\n'
                      '北京时间 ${beijingTimeLabel(widget.session.start, hasExplicitTime: widget.session.hasExplicitTime)}',
                    ),
                    const SizedBox(height: 20),
                    ..._buildContent(snapshot),
                    const SizedBox(height: 18),
                    Text(
                      widget.sourceDescription ??
                          (widget.type.isPractice
                              ? '练习赛来源：OpenF1。Best Lap 是该车手最佳单圈，Gap 是与头名单圈差距；不是正赛总时间。车手列固定，其余列可左右滑动。'
                              : widget.type == SessionResultType.qualifying
                              ? '排位赛来源：OpenF1。Q1、Q2、Q3 分别展示该阶段单圈时间；未晋级或无有效时间的阶段不生成模拟成绩。车手列固定，其余列可左右滑动。'
                              : '成绩来源：Jolpica F1。与第一名差距保留接口语义；与前一名差距仅在同圈数且绝对总时间完整时计算。车手列固定，其余列可左右滑动。'),
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                        height: 1.55,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _buildContent(AsyncSnapshot<SessionResult> snapshot) {
    if (snapshot.connectionState != ConnectionState.done) {
      return [
        const LinearProgressIndicator(),
        const SizedBox(height: 18),
        Text(widget.loadingLabel),
      ];
    }
    if (snapshot.hasError) {
      final error = snapshot.error;
      return [
        Card(
          elevation: 0,
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(Icons.cloud_off_rounded),
                const SizedBox(height: 12),
                Text(
                  error is RaceDataException ? error.message : '成绩加载失败，请稍后重试。',
                ),
                const SizedBox(height: 12),
                FilledButton.icon(
                  key: const Key('session-result-retry'),
                  onPressed: () => setState(_load),
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('重新加载'),
                ),
              ],
            ),
          ),
        ),
      ];
    }
    final result = snapshot.data;
    if (result == null || result.entries.isEmpty) {
      return const [
        StatusMessage(
          title: '成绩待发布',
          message: '数据源尚未返回这个阶段的正式成绩。未使用计划时间生成模拟排名。',
        ),
      ];
    }
    return [
      Text(
        '成绩已发布 · ${result.entries.length} 条记录',
        key: const Key('session-result-published'),
        style: Theme.of(context).textTheme.titleMedium
            ?.copyWith(fontWeight: FontWeight.w800),
      ),
      const SizedBox(height: 14),
      if (result.type == SessionResultType.qualifying) ...[
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: SegmentedButton<int>(
            key: const Key('qualifying-segments'),
            segments: const [
              ButtonSegment(value: 0, label: Text('Q1')),
              ButtonSegment(value: 1, label: Text('Q2')),
              ButtonSegment(value: 2, label: Text('Q3')),
            ],
            selected: {_qualifyingPart},
            onSelectionChanged: (selection) =>
                setState(() => _qualifyingPart = selection.first),
          ),
        ),
        const SizedBox(height: 12),
        _QualifyingTable(entries: result.entries, part: _qualifyingPart),
      ] else if (result.type.isPractice)
        _PracticeTable(entries: result.entries)
      else
        _RaceTable(entries: result.entries),
    ];
  }
}

class StatusMessage extends StatelessWidget {
  const StatusMessage({super.key, required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 0,
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(message, style: const TextStyle(height: 1.5)),
          ],
        ),
      ),
    );
  }
}

class _QualifyingTable extends StatelessWidget {
  const _QualifyingTable({required this.entries, required this.part});

  final List<SessionResultEntry> entries;
  final int part;

  @override
  Widget build(BuildContext context) {
    String time(SessionResultEntry entry) => switch (part) {
      1 => entry.q2,
      2 => entry.q3,
      _ => entry.q1,
    };
    final rows =
        entries.where((entry) {
          if (part == 1) return entry.q2.isNotEmpty;
          if (part == 2) return entry.q3.isNotEmpty;
          return true;
        }).toList()..sort((a, b) {
          final aTime = _lapSeconds(time(a));
          final bTime = _lapSeconds(time(b));
          if (aTime == null && bTime == null) return 0;
          if (aTime == null) return 1;
          if (bTime == null) return -1;
          return aTime.compareTo(bTime);
        });
    return _ResultsTable(
      key: Key('qualifying-table-q${part + 1}'),
      headers: const ['POS', 'NO', 'DRIVER', 'TEAM', 'TIME', 'GAP'],
      widths: const [48, 52, 192, 150, 108, 96],
      drivers: rows,
      rows: [
        for (var index = 0; index < rows.length; index++)
          _qualifyingRow(rows[index], time(rows[index]), index, rows),
      ],
      emptyMessage: '这一阶段没有已发布的成绩。',
    );
  }

  List<String> _qualifyingRow(
    SessionResultEntry entry,
    String value,
    int index,
    List<SessionResultEntry> rows,
  ) {
    String gap = '—';
    if (index > 0 && value.isNotEmpty) {
      final current = _lapSeconds(value);
      final leader = _lapSeconds(timeFor(rows.first));
      if (current != null && leader != null) {
        gap = '+${(current - leader).toStringAsFixed(3)}s';
      }
    }
    return [
      value.isEmpty ? '—' : '${index + 1}',
      entry.number.isEmpty ? '—' : entry.number,
      entry.driverName,
      entry.teamName,
      value.isEmpty ? '时间待发布' : value,
      gap,
    ];
  }

  String timeFor(SessionResultEntry entry) => switch (part) {
    1 => entry.q2,
    2 => entry.q3,
    _ => entry.q1,
  };
}

class _PracticeTable extends StatelessWidget {
  const _PracticeTable({required this.entries});

  final List<SessionResultEntry> entries;

  @override
  Widget build(BuildContext context) {
    return _ResultsTable(
      key: const Key('practice-results-table'),
      headers: const ['POS', 'NO', 'DRIVER', 'TEAM', 'BEST LAP', 'GAP', 'LAPS'],
      widths: const [48, 52, 192, 150, 108, 96, 56],
      drivers: entries,
      rows: [
        for (final entry in entries)
          [
            entry.positionLabel,
            entry.number,
            entry.driverName,
            entry.teamName,
            entry.fastestLapLabel.isEmpty ? '—' : entry.fastestLapLabel,
            entry.gapToLeaderLabel.isEmpty ? '—' : entry.gapToLeaderLabel,
            entry.laps?.toString() ?? '—',
          ],
      ],
    );
  }
}

class _RaceTable extends StatelessWidget {
  const _RaceTable({required this.entries});

  final List<SessionResultEntry> entries;

  @override
  Widget build(BuildContext context) {
    return _ResultsTable(
      key: const Key('race-results-table'),
      headers: const [
        'POS',
        'NO',
        'DRIVER',
        'TEAM',
        'TIME / STATUS',
        'LEADER',
        'PREVIOUS',
        'FASTEST LAP',
        'GRID',
        'LAPS',
        'PTS',
      ],
      widths: const [48, 52, 192, 150, 126, 92, 96, 124, 56, 52, 52],
      drivers: entries,
      rows: [
        for (var index = 0; index < entries.length; index++)
          _raceRow(entries[index], index == 0 ? null : entries[index - 1]),
      ],
    );
  }

  List<String> _raceRow(
    SessionResultEntry entry,
    SessionResultEntry? previous,
  ) {
    final total = entry.totalTimeMillis;
    final time = total == null
        ? (entry.totalTimeLabel.isNotEmpty &&
                  !entry.totalTimeLabel.startsWith('+')
              ? entry.totalTimeLabel
              : _statusLabel(entry.status))
        : formatRaceDuration(total);
    final fastest = entry.fastestLapLabel.isEmpty
        ? '—'
        : '${entry.fastestLapLabel}${entry.fastestLapNumber == null ? '' : '\nLap ${entry.fastestLapNumber}'}';
    return [
      entry.positionLabel,
      entry.number.isEmpty ? '—' : entry.number,
      entry.driverName,
      entry.teamName,
      time,
      entry.gapToLeaderLabel.isEmpty ? '—' : entry.gapToLeaderLabel,
      gapToPrevious(entry, previous) ?? '—',
      fastest,
      entry.grid == null ? '—' : 'P${entry.grid}',
      entry.laps?.toString() ?? '—',
      entry.points == null ? '—' : formatResultPoints(entry.points!),
    ];
  }
}

class _ResultsTable extends StatelessWidget {
  const _ResultsTable({
    super.key,
    required this.headers,
    required this.widths,
    required this.drivers,
    required this.rows,
    this.emptyMessage = '暂无成绩',
  }) : assert(headers.length == widths.length),
       assert(rows.length == drivers.length);

  final List<String> headers;
  final List<double> widths;
  final List<SessionResultEntry> drivers;
  final List<List<String>> rows;
  final String emptyMessage;

  @override
  Widget build(BuildContext context) {
    if (rows.isEmpty) {
      return StatusMessage(title: '成绩待发布', message: emptyMessage);
    }
    final scheme = Theme.of(context).colorScheme;
    final driverWidth = widths[2];
    final border = TableBorder(
      horizontalInside: BorderSide(color: scheme.outlineVariant),
    );
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      color: scheme.surfaceContainer,
      child: SizedBox(
        width: double.infinity,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              key: const Key('sticky-driver-column'),
              width: driverWidth,
              decoration: BoxDecoration(
                border: Border(right: BorderSide(color: scheme.outlineVariant)),
              ),
              child: Table(
                defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                columnWidths: {0: FixedColumnWidth(driverWidth)},
                border: border,
                children: [
                  TableRow(
                    decoration: BoxDecoration(
                      color: scheme.surfaceContainerHighest,
                    ),
                    children: const [_Cell('DRIVER', header: true)],
                  ),
                  for (var rowIndex = 0; rowIndex < rows.length; rowIndex++)
                    TableRow(
                      decoration: BoxDecoration(
                        color: _rowColor(scheme, rowIndex),
                      ),
                      children: [
                        _DriverCell(
                          key: Key('sticky-driver-$rowIndex'),
                          entry: drivers[rowIndex],
                        ),
                      ],
                    ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                key: const Key('session-results-scroll'),
                scrollDirection: Axis.horizontal,
                physics: const ClampingScrollPhysics(),
                child: Table(
                  defaultVerticalAlignment: TableCellVerticalAlignment.middle,
                  columnWidths: {
                    for (final entry in _scrollableColumns(
                      widths,
                    ).asMap().entries)
                      entry.key: FixedColumnWidth(entry.value),
                  },
                  border: border,
                  children: [
                    TableRow(
                      decoration: BoxDecoration(
                        color: scheme.surfaceContainerHighest,
                      ),
                      children: [
                        for (final header in _scrollableColumns(headers))
                          _Cell(header, header: true),
                      ],
                    ),
                    for (var rowIndex = 0; rowIndex < rows.length; rowIndex++)
                      TableRow(
                        decoration: BoxDecoration(
                          color: _rowColor(scheme, rowIndex),
                        ),
                        children: [
                          for (final cell in _scrollableColumns(
                            rows[rowIndex],
                          ).asMap().entries)
                            cell.key == 2
                                ? _TeamCell(
                                    key: Key('session-results-team-$rowIndex'),
                                    entry: drivers[rowIndex],
                                  )
                                : _Cell(cell.value),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

List<T> _scrollableColumns<T>(List<T> values) => [
  ...values.take(2),
  ...values.skip(3),
];

Color _rowColor(ColorScheme scheme, int rowIndex) =>
    rowIndex.isEven ? scheme.surface : scheme.surfaceContainer;

class _DriverCell extends StatelessWidget {
  const _DriverCell({super.key, required this.entry});

  final SessionResultEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final chinese = driverChineseName(entry.driverId);
    final detail = [
      if (entry.driverCode.isNotEmpty) entry.driverCode,
      if (chinese.isNotEmpty) chinese,
    ].join(' · ');
    return SizedBox(
      height: 64,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              entry.driverName,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w800,
                height: 1.2,
              ),
            ),
            if (detail.isNotEmpty) ...[
              const SizedBox(height: 3),
              Text(
                detail,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.15,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _TeamCell extends StatelessWidget {
  const _TeamCell({super.key, required this.entry});

  final SessionResultEntry entry;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return SizedBox(
      height: 64,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
        child: Align(
          alignment: Alignment.centerLeft,
          child: BilingualText(
            english: entry.teamName,
            chinese: teamChineseName(entry.constructorId),
            maxLines: 2,
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w600,
              height: 1.2,
            ),
            chineseStyle: theme.textTheme.labelSmall?.copyWith(
              color: theme.colorScheme.onSurfaceVariant,
              height: 1.15,
            ),
          ),
        ),
      ),
    );
  }
}

class _Cell extends StatelessWidget {
  const _Cell(this.value, {this.header = false});

  final String value;
  final bool header;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: header ? 40 : 64,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        child: Align(
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style:
                (header
                        ? Theme.of(context).textTheme.labelSmall
                        : Theme.of(context).textTheme.bodySmall)
                    ?.copyWith(
                      fontWeight: header ? FontWeight.w900 : FontWeight.w600,
                      height: 1.25,
                      letterSpacing: header ? 0.35 : 0,
                    ),
          ),
        ),
      ),
    );
  }
}

double? _lapSeconds(String value) {
  final parts = value.split(':');
  if (parts.length != 2) return null;
  final minutes = int.tryParse(parts[0]);
  final seconds = double.tryParse(parts[1]);
  if (minutes == null || seconds == null) return null;
  return minutes * 60 + seconds;
}

String _statusLabel(String status) => switch (status) {
  'Finished' => '已完赛',
  'Retired' => '退赛',
  'Disqualified' => '取消成绩',
  '' => '状态待发布',
  _ => status,
};

String formatResultPoints(double points) {
  if (points == points.roundToDouble()) return points.toInt().toString();
  return points.toStringAsFixed(1);
}
