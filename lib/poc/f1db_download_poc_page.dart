import 'dart:async';
import 'dart:convert';

import 'package:material_ui/material_ui.dart';

import '../data/f1db/f1db_download_repository.dart';
import '../data/f1db/f1db_poc_repository.dart';
import '../theme/apex_spacing.dart';

class F1dbDownloadPocPage extends StatefulWidget {
  const F1dbDownloadPocPage({super.key, this.downloader, this.verifier});

  final F1dbDownloadRunner? downloader;
  final F1dbPocRunner? verifier;

  @override
  State<F1dbDownloadPocPage> createState() => _F1dbDownloadPocPageState();
}

class _F1dbDownloadPocPageState extends State<F1dbDownloadPocPage> {
  late final F1dbDownloadRunner _downloader;
  late final F1dbPocRunner _verifier;
  F1dbDownloadResult? _download;
  F1dbPocReport? _verification;
  Object? _error;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _downloader = widget.downloader ?? F1dbDownloadRepository();
    _verifier = widget.verifier ?? F1dbPocRepository();
  }

  Future<void> _run(bool forceDownload) async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      await _verifier.close();
      if (!mounted) return;
      final download = await _downloader.update(forceDownload: forceDownload);
      debugPrint('F1DB_DOWNLOAD_REPORT=${jsonEncode(download.toJson())}');
      if (!mounted) return;
      final verification = await _verifier.run();
      debugPrint('F1DB_DOWNLOAD_VERIFIED=${verification.integrity}');
      if (!mounted) {
        await _verifier.close();
        return;
      }
      setState(() {
        _download = download;
        _verification = verification;
        _loading = false;
      });
    } catch (error) {
      debugPrint('F1DB_DOWNLOAD_ERROR=$error');
      if (!mounted) return;
      setState(() {
        _error = error;
        _loading = false;
      });
    }
  }

  @override
  void dispose() {
    unawaited(_verifier.close());
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF080E14),
      appBar: AppBar(title: const Text('F1DB 按需下载 POC')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(ApexSpacing.gap20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                '固定官方 ZIP · 用户主动下载',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'v2026.22.0 · ZIP 15,746,951 字节\n'
                '流式下载与解压，固定 SHA-256，旧库备份，只读复核。',
              ),
              const SizedBox(height: 20),
              FilledButton(
                key: const Key('f1db-download-check'),
                onPressed: _loading ? null : () => _run(false),
                child: const Text('检查本地副本／按需下载'),
              ),
              const SizedBox(height: 8),
              OutlinedButton(
                key: const Key('f1db-download-force'),
                onPressed: _loading ? null : () => _run(true),
                child: const Text('强制重新下载固定版本'),
              ),
              if (_loading) ...[
                const SizedBox(height: 28),
                const Center(child: CircularProgressIndicator()),
                const SizedBox(height: 12),
                const Text('正在下载、校验并以只读方式复核…', textAlign: TextAlign.center),
              ],
              if (_error != null) ...[
                const SizedBox(height: 24),
                Text(
                  '下载或验证未完成',
                  key: const Key('f1db-download-error'),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                SelectableText('$_error'),
              ],
              if (_download != null && _verification != null) ...[
                const SizedBox(height: 24),
                _ResultView(download: _download!, verification: _verification!),
              ],
              const SizedBox(height: 24),
              const _LicenseView(),
            ],
          ),
        ),
      ),
    );
  }
}

class _ResultView extends StatelessWidget {
  const _ResultView({required this.download, required this.verification});

  final F1dbDownloadResult download;
  final F1dbPocReport verification;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'DOWNLOAD + READONLY POC PASSED',
          key: const Key('f1db-download-pass'),
          style: Theme.of(context).textTheme.titleLarge?.copyWith(
            color: const Color(0xFF65E6C4),
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        SelectableText(
          '本次网络更新：${download.updated ? '是' : '否，复用本地副本'}\n'
          '下载：${download.downloadMs} ms · 解压：${download.extractMs} ms\n'
          '总更新流程：${download.totalMs} ms\n'
          '旧库备份：${download.backupCreated ? '已保留' : '无需创建'}\n'
          '最高采样 PSS：${download.maxPssKb ?? '不可用'} kB\n'
          '完整性：${verification.integrity}（${verification.integrityMs} ms）\n'
          '代表查询：${verification.queryMs} ms\n'
          '只读写入拒绝：${verification.writeRejected ? '是' : '否'}\n'
          '查询后哈希不变：${verification.databaseUnchanged ? '是' : '否'}',
        ),
      ],
    );
  }
}

class _LicenseView extends StatelessWidget {
  const _LicenseView();

  @override
  Widget build(BuildContext context) {
    return const Card(
      child: Padding(
        padding: EdgeInsets.all(ApexSpacing.gap16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('数据与许可', style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            SelectableText(
              'F1DB · Marcel Overdijk 与贡献者\n'
              '固定 Release v2026.22.0，数据库内容未修改。\n'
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
