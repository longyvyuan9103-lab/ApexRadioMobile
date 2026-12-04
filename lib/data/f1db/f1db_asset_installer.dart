import 'dart:io';

import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

class F1dbAssetManifest {
  const F1dbAssetManifest({
    required this.release,
    required this.assetPath,
    required this.fileName,
    required this.sizeBytes,
    required this.sha256,
  });

  static const pinned = F1dbAssetManifest(
    release: 'v2026.22.0',
    assetPath: 'assets/f1db/f1db-v2026.22.0.db',
    fileName: 'f1db-v2026.22.0.db',
    sizeBytes: 74235904,
    sha256: '1703ff219124a07b440112df211c00b2b1d86a72e5a2de181eb608c347f8fcfc',
  );

  final String release;
  final String assetPath;
  final String fileName;
  final int sizeBytes;
  final String sha256;

  int get minimumFreeBytes => sizeBytes * 2 + 8 * 1024 * 1024;
}

class F1dbPocException implements Exception {
  const F1dbPocException(this.message);

  final String message;

  @override
  String toString() => 'F1dbPocException: $message';
}

class F1dbAssetInstallResult {
  const F1dbAssetInstallResult({
    required this.path,
    required this.copied,
    required this.elapsedMs,
    required this.availableBytes,
    required this.pssSamplesKb,
  });

  final String path;
  final bool copied;
  final int elapsedMs;
  final int availableBytes;
  final Map<String, int?> pssSamplesKb;

  int? get maxPssKb {
    final values = pssSamplesKb.values.whereType<int>();
    return values.isEmpty ? null : values.reduce((a, b) => a > b ? a : b);
  }

  Map<String, Object?> toJson() => {
    'path': path,
    'copied': copied,
    'elapsed_ms': elapsedMs,
    'available_bytes': availableBytes,
    'pss_samples_kb': pssSamplesKb,
    'max_pss_kb': maxPssKb,
  };
}

class F1dbExtractionResult {
  const F1dbExtractionResult({required this.bytes, required this.sha256});

  final int bytes;
  final String sha256;
}

class F1dbAndroidChannel {
  static const _channel = MethodChannel('dev.apexradio.apex_radio/f1db_poc');

  static Future<String> sha256(String path) async {
    return await _channel.invokeMethod<String>('sha256', {'path': path}) ?? '';
  }

  static Future<int> availableBytes(String path) async {
    return await _channel.invokeMethod<int>('availableBytes', {'path': path}) ??
        0;
  }

  static Future<int> pssKb() async {
    return await _channel.invokeMethod<int>('pssKb') ?? 0;
  }

  static Future<F1dbExtractionResult> extractDatabase(
    String zipPath,
    String outputPath,
  ) async {
    final result = await _channel.invokeMethod<Map<Object?, Object?>>(
      'extractF1db',
      {'zipPath': zipPath, 'outputPath': outputPath},
    );
    if (result == null) {
      throw const F1dbPocException('原生解压没有返回结果');
    }
    final map = result.map((key, value) => MapEntry(key.toString(), value));
    return F1dbExtractionResult(
      bytes: (map['bytes'] as num).toInt(),
      sha256: map['sha256'] as String,
    );
  }
}

class F1dbAssetInstaller {
  F1dbAssetInstaller({
    AssetBundle? assetBundle,
    Future<String> Function()? databasesPath,
    Future<String> Function(String path)? sha256,
    Future<int> Function(String path)? availableBytes,
    Future<int> Function()? pssKb,
    Future<void> Function(String path, Uint8List bytes)? writeBytes,
    DateTime Function()? clock,
    this.manifest = F1dbAssetManifest.pinned,
  }) : _assetBundle = assetBundle ?? rootBundle,
       _databasesPath = databasesPath ?? getDatabasesPath,
       _sha256 = sha256 ?? F1dbAndroidChannel.sha256,
       _availableBytes = availableBytes ?? F1dbAndroidChannel.availableBytes,
       _pssKb = pssKb ?? F1dbAndroidChannel.pssKb,
       _writeBytes = writeBytes ?? _writeFile,
       _clock = clock ?? DateTime.now;

  final AssetBundle _assetBundle;
  final Future<String> Function() _databasesPath;
  final Future<String> Function(String path) _sha256;
  final Future<int> Function(String path) _availableBytes;
  final Future<int> Function() _pssKb;
  final Future<void> Function(String path, Uint8List bytes) _writeBytes;
  final DateTime Function() _clock;
  final F1dbAssetManifest manifest;

  Future<String> hashFile(String path) => _sha256(path);

  static Future<void> _writeFile(String path, Uint8List bytes) async {
    await File(path).writeAsBytes(bytes, flush: true);
  }

  Future<int?> _samplePss() async {
    try {
      return await _pssKb();
    } catch (_) {
      return null;
    }
  }

  Future<bool> _valid(File file) async {
    try {
      return await file.length() == manifest.sizeBytes &&
          await _sha256(file.path) == manifest.sha256;
    } catch (_) {
      return false;
    }
  }

  Future<F1dbAssetInstallResult> install({bool forceCopy = false}) async {
    final stopwatch = Stopwatch()..start();
    final samples = <String, int?>{'before_copy': await _samplePss()};
    final directory = Directory(await _databasesPath());
    await directory.create(recursive: true);
    final target = File(p.join(directory.path, manifest.fileName));
    final available = await _availableBytes(directory.path);

    if (!forceCopy && await _valid(target)) {
      samples['after_reuse_validation'] = await _samplePss();
      stopwatch.stop();
      return F1dbAssetInstallResult(
        path: target.path,
        copied: false,
        elapsedMs: stopwatch.elapsedMilliseconds,
        availableBytes: available,
        pssSamplesKb: samples,
      );
    }
    if (available < manifest.minimumFreeBytes) {
      throw F1dbPocException(
        '可用空间不足：需要至少 ${manifest.minimumFreeBytes} 字节，实际 $available 字节',
      );
    }

    final suffix =
        '${_clock().microsecondsSinceEpoch}-${identityHashCode(this)}';
    final temporary = File('${target.path}.copying-$suffix');
    if (await temporary.exists()) {
      throw const F1dbPocException('复制临时文件已存在，拒绝覆盖未确认的临时数据');
    }

    final data = await _assetBundle.load(manifest.assetPath);
    samples['after_asset_load'] = await _samplePss();
    if (data.lengthInBytes != manifest.sizeBytes) {
      throw F1dbPocException(
        'Asset 长度不符：预期 ${manifest.sizeBytes}，实际 ${data.lengthInBytes}',
      );
    }
    final bytes = data.buffer.asUint8List(
      data.offsetInBytes,
      data.lengthInBytes,
    );
    await _writeBytes(temporary.path, bytes);
    samples['after_temp_write'] = await _samplePss();

    if (!await _valid(temporary)) {
      throw const F1dbPocException('临时数据库哈希或长度不符，正式副本未被替换');
    }

    File? invalidBackup;
    if (await target.exists()) {
      invalidBackup = File('${target.path}.invalid-$suffix');
      await target.rename(invalidBackup.path);
    }
    try {
      await temporary.rename(target.path);
    } catch (_) {
      if (invalidBackup != null && !await target.exists()) {
        await invalidBackup.rename(target.path);
      }
      rethrow;
    }

    stopwatch.stop();
    return F1dbAssetInstallResult(
      path: target.path,
      copied: true,
      elapsedMs: stopwatch.elapsedMilliseconds,
      availableBytes: available,
      pssSamplesKb: samples,
    );
  }
}
