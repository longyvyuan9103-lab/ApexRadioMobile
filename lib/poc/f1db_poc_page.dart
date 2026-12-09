import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../data/f1db/f1db_poc_repository.dart';
import '../theme/apex_spacing.dart';

class F1dbPocPage extends StatefulWidget {
  const F1dbPocPage({super.key, this.runner});

  final F1dbPocRunner? runner;

  @override
  State<F1dbPocPage> createState() => _F1dbPocPageState();
}

class _F1dbPocPageState extends State<F1dbPocPage> {
  late final F1dbPocRunner _runner;
  F1dbPocReport? _report;
  Object? _error;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _runner = widget.runner ?? F1dbPocRepository();
    unawaited(_load());
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final report = await _runner.run();
      debugPrint('F1DB_POC_REPORT=${jsonEncode(report.toJson())}');
      if (!mounted) return;
      setState(() {
        _report = report;
        _loading = false;
      });
    } catch (error) {
      debugPrint('F1DB_POC_ERROR=$error');
      if (!mounted) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    unawaited(_runner.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF080E14),
      appBar: AppBar(title: const Text('F1DB Android POC')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(ApexSpacing.gap20),
          child: _loading
              ? const _LoadingView()
              : _error != null
              ? _ErrorView(error: _error!, onRetry: _load)
              : _ReportView(report: _report!),
        ),
      ),
    );
  }
}

class _LoadingView extends StatelessWidget {
  const _LoadingView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.symmetric(vertical: 80),
        child: Column(
          children: [
            CircularProgressIndicator(),
            SizedBox(height: 20),
            Text('正在校验副本并以只读方式查询…'),
          ],
        ),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  const _ErrorView({required this.error, required this.onRetry});

  final Object error;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'POC 未完成',
          key: Key('f1db-poc-error'),
          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 16),
        SelectableText('$error'),
        const SizedBox(height: 20),
        FilledButton(onPressed: onRetry, child: const Text('重试')),
      ],
    );
  }
}

class _ReportView extends StatelessWidget {
  const _ReportView({required this.report});

  final F1dbPocReport report;

  @override
  Widget build(BuildContext context) {
    final installation = report.installation;
    final checks = report.checks;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'ANDROID SQLITE POC PASSED',
          key: const Key('f1db-poc-pass'),
          style: Theme.of(context).textTheme.headlineSmall?.copyWith(
            color: const Color(0xFF65E6C4),
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 8),
        const Text('固定完整库 · 只读连接 · 技术验证，不是正式历年 UI'),
        const SizedBox(height: 24),
        _Section(
          title: '复制与生命周期',
          rows: [
            'Release：v2026.22.0',
            '本次复制：${installation.copied ? '是' : '否，复用已验证副本'}',
            '复制／复用耗时：${installation.elapsedMs} ms',
            '复制前可用空间：${installation.availableBytes} 字节',
            '采样 PSS 峰值：${installation.maxPssKb ?? '不可用'} kB',
          ],
        ),
        _Section(
          title: 'SQLite 与查询',
          rows: [
            'Android SQLite：${report.sqliteVersion}',
            'integrity_check：${report.integrity}（${report.integrityMs} ms）',
            '代表查询：${report.queryMs} ms',
            '赛季：${checks['first_year']}–${checks['last_year']}，共 ${checks['season_count']} 个',
            '2024：${checks['races_2024']} 场比赛',
            '车手冠军：${checks['driver_champion']}，${checks['driver_champion_points']} 分',
            '车队冠军：${checks['constructor_champion']}，${checks['constructor_champion_points']} 分',
          ],
        ),
        _Section(
          title: 'Yas Marina · 2024 第 24 轮',
          rows: [
            '${checks['course_length_km']} km · ${checks['laps']} 圈 · ${checks['distance_km']} km',
            for (final row in report.podium)
              'P${row['position_number']} ${row['full_name']} · ${row['race_time']} · ${row['race_gap'] ?? '头名'}',
          ],
        ),
        _Section(title: 'McLaren 2024 正式阵容', rows: report.mcLarenDrivers),
        _Section(
          title: '安全边界',
          rows: [
            'query_only：已开启',
            '只读写入尝试：${report.writeRejected ? '已拒绝' : '未拒绝'}',
            '禁止业务表数量：${checks['forbidden_table_count']}',
            '查询后数据库哈希不变：${report.databaseUnchanged ? '是' : '否'}',
          ],
        ),
      ],
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.title, required this.rows});

  final String title;
  final List<String> rows;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: ApexSpacing.gap20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          for (final row in rows)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: ApexSpacing.gap3),
              child: SelectableText(row),
            ),
        ],
      ),
    );
  }
}
