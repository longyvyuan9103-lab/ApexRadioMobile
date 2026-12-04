import 'dart:io';

import 'package:apex_radio/data/f1db/f1db_asset_installer.dart';
import 'package:apex_radio/data/f1db/f1db_download_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _zipText = 'official zip fixture';
const _databaseText = 'fixture database';
const _previousDatabaseText = 'previous db data';

class _Harness {
  _Harness(
    this.directory, {
    int? availableBytes,
    Future<void> Function(Uri uri, String path)? download,
    Future<F1dbExtractionResult> Function(String zipPath, String outputPath)?
    extract,
    Future<String> Function(String path)? sha256,
  }) {
    manifest = F1dbDownloadManifest(
      release: 'test',
      commit: 'fixture-commit',
      url: 'https://example.invalid/f1db-sqlite.zip',
      fileName: 'fixture-v1.db',
      zipBytes: _zipText.codeUnits.length,
      zipSha256: 'zip-hash',
      databaseBytes: _databaseText.codeUnits.length,
      databaseSha256: 'database-hash',
    );
    repository = F1dbDownloadRepository(
      manifest: manifest,
      databasesPath: () async => directory.path,
      download: download ?? _defaultDownload,
      extract: extract ?? _defaultExtract,
      availableBytes: (_) async => availableBytes ?? 20 * 1024 * 1024,
      sha256: sha256 ?? defaultHash,
      pssKb: () async => 100,
      clock: () => DateTime.fromMicrosecondsSinceEpoch(123),
    );
  }

  final Directory directory;
  late final F1dbDownloadManifest manifest;
  late final F1dbDownloadRepository repository;
  int downloadCount = 0;
  int extractCount = 0;

  String get targetPath => p.join(directory.path, manifest.fileName);

  String get zipPath => p.join(
    directory.path,
    'f1db-test.download-123-${identityHashCode(repository)}.zip',
  );

  String get extractedPath =>
      '$targetPath.extracting-123-${identityHashCode(repository)}';

  Future<void> _defaultDownload(Uri uri, String path) async {
    downloadCount++;
    await File(path).writeAsString(_zipText, flush: true);
  }

  Future<F1dbExtractionResult> _defaultExtract(
    String zipPath,
    String outputPath,
  ) async {
    extractCount++;
    await File(outputPath).writeAsString(_databaseText, flush: true);
    return const F1dbExtractionResult(bytes: 16, sha256: 'database-hash');
  }

  static Future<String> defaultHash(String path) async {
    final content = await File(path).readAsString();
    if (content == _zipText) return 'zip-hash';
    if (content == _databaseText || content == _previousDatabaseText) {
      return 'database-hash';
    }
    return 'wrong-hash';
  }

  Future<String> targetContent() => File(targetPath).readAsString();

  List<File> filesContaining(String marker) => directory
      .listSync()
      .whereType<File>()
      .where((file) => file.path.contains(marker))
      .toList();
}

void main() {
  late Directory directory;

  setUp(() async {
    directory = Directory(
      p.join(
        'build',
        'f1db-download-tests',
        DateTime.now().microsecondsSinceEpoch.toString(),
      ),
    );
    await directory.create(recursive: true);
  });

  tearDown(() async {
    if (await directory.exists()) await directory.delete(recursive: true);
  });

  test('首次下载、校验、解压并原子生成正式副本', () async {
    final harness = _Harness(directory);

    final result = await harness.repository.update();

    expect(result.updated, isTrue);
    expect(result.backupCreated, isFalse);
    expect(harness.downloadCount, 1);
    expect(harness.extractCount, 1);
    expect(await harness.targetContent(), _databaseText);
    expect(await File(harness.zipPath).readAsString(), _zipText);
    expect(await File(harness.extractedPath).exists(), isFalse);
  });

  test('有效本地副本直接复用且不访问网络', () async {
    await _Harness(directory).repository.update();
    final harness = _Harness(directory);

    final result = await harness.repository.update();

    expect(result.updated, isFalse);
    expect(result.downloadMs, 0);
    expect(result.extractMs, 0);
    expect(harness.downloadCount, 0);
    expect(harness.extractCount, 0);
    expect(await harness.targetContent(), _databaseText);
  });

  test('ZIP 哈希错误不会替换有效旧库', () async {
    await _Harness(directory).repository.update();
    final harness = _Harness(
      directory,
      download: (uri, path) async {
        await File(path).writeAsString('corrupt zip', flush: true);
      },
    );

    await expectLater(
      harness.repository.update(forceDownload: true),
      throwsA(isA<F1dbPocException>()),
    );
    expect(await harness.targetContent(), _databaseText);
    expect(harness.extractCount, 0);
    expect(harness.filesContaining('.backup-'), isEmpty);
  });

  test('解压数据库哈希错误不会替换有效旧库', () async {
    await _Harness(directory).repository.update();
    final harness = _Harness(
      directory,
      extract: (zipPath, outputPath) async {
        await File(outputPath).writeAsString('corrupt database', flush: true);
        return const F1dbExtractionResult(bytes: 16, sha256: 'database-hash');
      },
    );

    await expectLater(
      harness.repository.update(forceDownload: true),
      throwsA(isA<F1dbPocException>()),
    );
    expect(await harness.targetContent(), _databaseText);
    expect(harness.filesContaining('.backup-'), isEmpty);
  });

  test('下载中断保留诊断分片且有效旧库不变', () async {
    await _Harness(directory).repository.update();
    final harness = _Harness(
      directory,
      download: (uri, path) async {
        await File(path).writeAsString('offi', flush: true);
        throw StateError('simulated interrupted download');
      },
    );

    await expectLater(
      harness.repository.update(forceDownload: true),
      throwsA(isA<StateError>()),
    );
    expect(await harness.targetContent(), _databaseText);
    expect(await File(harness.zipPath).readAsString(), 'offi');
    expect(harness.extractCount, 0);
  });

  test('空间不足在下载前失败且旧库不变', () async {
    await _Harness(directory).repository.update();
    final harness = _Harness(directory, availableBytes: 0);

    await expectLater(
      harness.repository.update(forceDownload: true),
      throwsA(isA<F1dbPocException>()),
    );
    expect(harness.downloadCount, 0);
    expect(harness.extractCount, 0);
    expect(await harness.targetContent(), _databaseText);
  });

  test('强制更新保留有效旧库备份', () async {
    await _Harness(directory).repository.update();
    final target = File(p.join(directory.path, 'fixture-v1.db'));
    await target.writeAsString(_previousDatabaseText, flush: true);
    final harness = _Harness(directory);

    final result = await harness.repository.update(forceDownload: true);

    expect(result.updated, isTrue);
    expect(result.backupCreated, isTrue);
    expect(await harness.targetContent(), _databaseText);
    final backups = harness.filesContaining('.backup-');
    expect(backups, hasLength(1));
    expect(await backups.single.readAsString(), _previousDatabaseText);
  });

  test('无效旧库先保留为备份再替换', () async {
    await File(p.join(directory.path, 'fixture-v1.db'))
        .writeAsString('bad', flush: true);
    final harness = _Harness(directory);

    final result = await harness.repository.update();

    expect(result.updated, isTrue);
    expect(result.backupCreated, isTrue);
    expect(await harness.targetContent(), _databaseText);
    final backups = harness.filesContaining('.backup-');
    expect(backups, hasLength(1));
    expect(await backups.single.readAsString(), 'bad');
  });

  test('替换后复核失败会保留错误现场并恢复旧库', () async {
    final targetPath = p.join(directory.path, 'fixture-v1.db');
    await File(targetPath).writeAsString(_previousDatabaseText, flush: true);
    final harness = _Harness(
      directory,
      sha256: (path) async {
        if (path == targetPath) return 'post-replace-failure';
        return _Harness.defaultHash(path);
      },
    );

    await expectLater(
      harness.repository.update(forceDownload: true),
      throwsA(isA<F1dbPocException>()),
    );
    expect(await harness.targetContent(), _previousDatabaseText);
    expect(harness.filesContaining('.backup-'), isEmpty);
    final failed = harness.filesContaining('.failed-');
    expect(failed, hasLength(1));
    expect(await failed.single.readAsString(), _databaseText);
  });
}
