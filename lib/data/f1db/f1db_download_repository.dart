import 'dart:async';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'f1db_asset_installer.dart';

class F1dbDownloadManifest {
  const F1dbDownloadManifest({
    required this.release,
    required this.commit,
    required this.url,
    required this.fileName,
    required this.zipBytes,
    required this.zipSha256,
    required this.databaseBytes,
    required this.databaseSha256,
  });

  static const pinned = F1dbDownloadManifest(
    release: 'v2026.22.0',
    commit: '4e06358bab6493eec219e9479283cced5f40c8e3',
    url: 'https://github.com/f1db/f1db/releases/download/v2026.22.0/f1db-sqlite.zip',
    fileName: 'f1db-v2026.22.0.db',
    zipBytes: 15746951,
    zipSha256:
        '63baf8bf3c21743f940b8640e14aecc80fe3f4227e9f47b4343571b249e77bf7',
    databaseBytes: 74235904,
    databaseSha256:
        '1703ff219124a07b440112df211c00b2b1d86a72e5a2de181eb608c347f8fcfc',
  );

  final String release;
  final String commit;
  final String url;
  final String fileName;
  final int zipBytes;
  final String zipSha256;
  final int databaseBytes;
  final String databaseSha256;

  int get minimumFreeBytes => zipBytes + databaseBytes * 2 + 8 * 1024 * 1024;
}

class F1dbDownloadResult {
  const F1dbDownloadResult({
    required this.path,
    required this.updated,
    required this.downloadMs,
    required this.extractMs,
    required this.totalMs,
    required this.availableBytes,
    required this.backupCreated,
    required this.pssSamplesKb,
  });

  final String path;
  final bool updated;
  final int downloadMs;
  final int extractMs;
  final int totalMs;
  final int availableBytes;
  final bool backupCreated;
  final Map<String, int?> pssSamplesKb;

  int? get maxPssKb {
    final values = pssSamplesKb.values.whereType<int>();
    return values.isEmpty ? null : values.reduce((a, b) => a > b ? a : b);
  }

  Map<String, Object?> toJson() => {
    'status': 'DOWNLOAD_UPDATE_OK',
    'release': F1dbDownloadManifest.pinned.release,
    'path': path,
    'updated': updated,
    'download_ms': downloadMs,
    'extract_ms': extractMs,
    'total_ms': totalMs,
    'available_bytes': availableBytes,
    'backup_created': backupCreated,
    'pss_samples_kb': pssSamplesKb,
    'max_pss_kb': maxPssKb,
  };
}

abstract interface class F1dbDownloadRunner {
  Future<F1dbDownloadResult> update({bool forceDownload});
}

Future<void> _streamDownload(Uri uri, String destination) async {
  final client = HttpClient()..connectionTimeout = const Duration(seconds: 30);
  try {
    final request = await client.getUrl(uri);
    request.headers.set(HttpHeaders.userAgentHeader, 'ApexRadio-F1DB-POC/0.1');
    request.followRedirects = true;
    request.maxRedirects = 5;
    final response = await request.close().timeout(const Duration(seconds: 30));
    if (response.statusCode != HttpStatus.ok) {
      throw F1dbPocException('官方 ZIP 下载返回 HTTP ${response.statusCode}');
    }
    final sink = File(destination).openWrite();
    var received = 0;
    try {
      await for (final chunk in response.timeout(const Duration(seconds: 30))) {
        received += chunk.length;
        if (received > 100 * 1024 * 1024) {
          throw const F1dbPocException('下载超过 100 MiB 安全上限');
        }
        sink.add(chunk);
      }
      await sink.flush();
    } finally {
      await sink.close();
    }
  } finally {
    client.close();
  }
}

class F1dbDownloadRepository implements F1dbDownloadRunner {
  F1dbDownloadRepository({
    Future<String> Function()? databasesPath,
    Future<void> Function(Uri uri, String path)? download,
    Future<F1dbExtractionResult> Function(String zipPath, String outputPath)?
    extract,
    Future<String> Function(String path)? sha256,
    Future<int> Function(String path)? availableBytes,
    Future<int> Function()? pssKb,
    DateTime Function()? clock,
    this.manifest = F1dbDownloadManifest.pinned,
  }) : _databasesPath = databasesPath ?? getDatabasesPath,
       _download = download ?? _streamDownload,
       _extract = extract ?? F1dbAndroidChannel.extractDatabase,
       _sha256 = sha256 ?? F1dbAndroidChannel.sha256,
       _availableBytes = availableBytes ?? F1dbAndroidChannel.availableBytes,
       _pssKb = pssKb ?? F1dbAndroidChannel.pssKb,
       _clock = clock ?? DateTime.now;

  final Future<String> Function() _databasesPath;
  final Future<void> Function(Uri uri, String path) _download;
  final Future<F1dbExtractionResult> Function(String zipPath, String outputPath)
  _extract;
  final Future<String> Function(String path) _sha256;
  final Future<int> Function(String path) _availableBytes;
  final Future<int> Function() _pssKb;
  final DateTime Function() _clock;
  final F1dbDownloadManifest manifest;

  Future<int?> _samplePss() async {
    try {
      return await _pssKb();
    } catch (_) {
      return null;
    }
  }

  Future<bool> _validDatabase(File file) async {
    try {
      return await file.length() == manifest.databaseBytes &&
          await _sha256(file.path) == manifest.databaseSha256;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<F1dbDownloadResult> update({bool forceDownload = false}) async {
    final totalWatch = Stopwatch()..start();
    final samples = <String, int?>{'before_update': await _samplePss()};
    final directory = Directory(await _databasesPath());
    await directory.create(recursive: true);
    final target = File(p.join(directory.path, manifest.fileName));
    final available = await _availableBytes(directory.path);

    if (!forceDownload && await _validDatabase(target)) {
      samples['after_reuse'] = await _samplePss();
      totalWatch.stop();
      return F1dbDownloadResult(
        path: target.path,
        updated: false,
        downloadMs: 0,
        extractMs: 0,
        totalMs: totalWatch.elapsedMilliseconds,
        availableBytes: available,
        backupCreated: false,
        pssSamplesKb: samples,
      );
    }
    if (available < manifest.minimumFreeBytes) {
      throw F1dbPocException(
        '下载空间不足：需要 ${manifest.minimumFreeBytes} 字节，实际 $available 字节',
      );
    }

    final suffix =
        '${_clock().microsecondsSinceEpoch}-${identityHashCode(this)}';
    final zipFile = File(
      p.join(directory.path, 'f1db-${manifest.release}.download-$suffix.zip'),
    );
    final extracted = File('${target.path}.extracting-$suffix');
    if (await zipFile.exists() || await extracted.exists()) {
      throw const F1dbPocException('下载或解压临时文件已存在，拒绝覆盖');
    }

    final downloadWatch = Stopwatch()..start();
    await _download(Uri.parse(manifest.url), zipFile.path);
    samples['after_download'] = await _samplePss();
    downloadWatch.stop();
    if (await zipFile.length() != manifest.zipBytes ||
        await _sha256(zipFile.path) != manifest.zipSha256) {
      throw const F1dbPocException('下载 ZIP 长度或 SHA-256 不符，旧库未替换');
    }

    final beforeExtract = await _availableBytes(directory.path);
    if (beforeExtract < manifest.databaseBytes + 8 * 1024 * 1024) {
      throw const F1dbPocException('解压前可用空间不足，旧库未替换');
    }
    final extractWatch = Stopwatch()..start();
    final extraction = await _extract(zipFile.path, extracted.path);
    samples['after_extract'] = await _samplePss();
    extractWatch.stop();
    if (extraction.bytes != manifest.databaseBytes ||
        extraction.sha256 != manifest.databaseSha256 ||
        !await _validDatabase(extracted)) {
      throw const F1dbPocException('解压数据库长度或 SHA-256 不符，旧库未替换');
    }

    File? backup;
    if (await target.exists()) {
      backup = File('${target.path}.backup-$suffix');
      await target.rename(backup.path);
    }
    try {
      await extracted.rename(target.path);
    } catch (_) {
      if (backup != null && !await target.exists()) {
        await backup.rename(target.path);
      }
      rethrow;
    }
    if (!await _validDatabase(target)) {
      try {
        if (await target.exists()) {
          await target.rename('${target.path}.failed-$suffix');
        }
      } finally {
        if (backup != null && !await target.exists()) {
          await backup.rename(target.path);
        }
      }
      throw const F1dbPocException('替换后数据库复核失败；错误现场已保留，旧库可用时已恢复');
    }

    samples['after_update'] = await _samplePss();
    totalWatch.stop();
    return F1dbDownloadResult(
      path: target.path,
      updated: true,
      downloadMs: downloadWatch.elapsedMilliseconds,
      extractMs: extractWatch.elapsedMilliseconds,
      totalMs: totalWatch.elapsedMilliseconds,
      availableBytes: available,
      backupCreated: backup != null,
      pssSamplesKb: samples,
    );
  }
}
