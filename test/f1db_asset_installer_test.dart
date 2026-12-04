import 'dart:io';

import 'package:apex_radio/data/f1db/f1db_asset_installer.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;

const _fixtureText = 'fixture database';

class _FixtureBundle extends CachingAssetBundle {
  _FixtureBundle(this.bytes);

  final Uint8List bytes;
  int loadCount = 0;

  @override
  Future<ByteData> load(String key) async {
    loadCount++;
    return ByteData.sublistView(Uint8List.fromList(bytes));
  }
}

class _Harness {
  _Harness(
    this.directory, {
    int? availableBytes,
    Future<String> Function(String path)? sha256,
    Future<void> Function(String path, Uint8List bytes)? writeBytes,
  }) : bytes = Uint8List.fromList(_fixtureText.codeUnits),
       bundle = _FixtureBundle(Uint8List.fromList(_fixtureText.codeUnits)),
       manifest = F1dbAssetManifest(
         release: 'test',
         assetPath: 'fixture.db',
         fileName: 'fixture-v1.db',
         sizeBytes: _fixtureText.codeUnits.length,
         sha256: 'fixture-hash',
       ) {
    installer = F1dbAssetInstaller(
      assetBundle: bundle,
      manifest: manifest,
      databasesPath: () async => directory.path,
      availableBytes: (_) async => availableBytes ?? 20 * 1024 * 1024,
      sha256: sha256 ?? _defaultHash,
      writeBytes: writeBytes,
      pssKb: () async {
        final index = pssIndex < _pssValues.length - 1
            ? pssIndex++
            : _pssValues.length - 1;
        return _pssValues[index];
      },
      clock: () => DateTime.fromMicrosecondsSinceEpoch(123),
    );
  }

  static const _pssValues = [100, 180, 150];
  static Future<String> _defaultHash(String path) async {
    final content = String.fromCharCodes(await File(path).readAsBytes());
    return content == _fixtureText ? 'fixture-hash' : 'wrong-hash';
  }

  final Directory directory;
  final Uint8List bytes;
  final _FixtureBundle bundle;
  final F1dbAssetManifest manifest;
  late final F1dbAssetInstaller installer;
  int pssIndex = 0;

  String get targetPath => p.join(directory.path, manifest.fileName);

  String get temporaryPath =>
      '$targetPath.copying-123-${identityHashCode(installer)}';

  Future<String> targetContent() => File(targetPath).readAsString();
}

void main() {
  late Directory directory;

  setUp(() async {
    directory = Directory(
      p.join(
        'build',
        'f1db-installer-tests',
        DateTime.now().microsecondsSinceEpoch.toString(),
      ),
    );
    await directory.create(recursive: true);
  });

  tearDown(() async {
    if (await directory.exists()) await directory.delete(recursive: true);
  });

  test('首次原子复制并采样 PSS，第二次复用已验证副本', () async {
    final harness = _Harness(directory);

    final first = await harness.installer.install();
    final second = await harness.installer.install();

    expect(first.copied, isTrue);
    expect(second.copied, isFalse);
    expect(harness.bundle.loadCount, 1);
    expect(await harness.targetContent(), _fixtureText);
    expect(first.maxPssKb, 180);
    expect(first.pssSamplesKb['after_asset_load'], 180);
  });

  test('损坏临时文件会报错且不替换有效旧库', () async {
    final harness = _Harness(directory);
    await harness.installer.install();
    await File(harness.temporaryPath).writeAsString('corrupt');

    await expectLater(
      harness.installer.install(forceCopy: true),
      throwsA(isA<F1dbPocException>()),
    );
    expect(await harness.targetContent(), _fixtureText);
  });

  test('临时文件哈希不符会报错且不替换有效旧库', () async {
    await _Harness(directory).installer.install();
    final harness = _Harness(
      directory,
      sha256: (path) async {
        if (path.contains('.copying-')) return 'wrong-hash';
        return _Harness._defaultHash(path);
      },
    );

    await expectLater(
      harness.installer.install(forceCopy: true),
      throwsA(isA<F1dbPocException>()),
    );
    expect(await harness.targetContent(), _fixtureText);
  });

  test('复制中断保留部分临时文件和有效旧库', () async {
    await _Harness(directory).installer.install();
    final harness = _Harness(
      directory,
      writeBytes: (path, bytes) async {
        await File(path).writeAsBytes(bytes.take(4).toList(), flush: true);
        throw StateError('simulated interrupted copy');
      },
    );

    await expectLater(
      harness.installer.install(forceCopy: true),
      throwsA(isA<StateError>()),
    );
    expect(await harness.targetContent(), _fixtureText);
    expect(await File(harness.temporaryPath).length(), 4);
  });

  test('空间不足在载入 Asset 前失败且旧库不变', () async {
    await _Harness(directory).installer.install();
    final harness = _Harness(directory, availableBytes: 0);

    await expectLater(
      harness.installer.install(forceCopy: true),
      throwsA(isA<F1dbPocException>()),
    );
    expect(harness.bundle.loadCount, 0);
    expect(await harness.targetContent(), _fixtureText);
  });

  test('空间不足不影响已验证副本的直接复用', () async {
    await _Harness(directory).installer.install();
    final harness = _Harness(directory, availableBytes: 0);

    final result = await harness.installer.install();

    expect(result.copied, isFalse);
    expect(harness.bundle.loadCount, 0);
    expect(await harness.targetContent(), _fixtureText);
  });

  test('无效旧库先保留为备份再替换', () async {
    await File(p.join(directory.path, 'fixture-v1.db')).writeAsString('bad');
    final harness = _Harness(directory);

    final result = await harness.installer.install();

    expect(result.copied, isTrue);
    expect(await harness.targetContent(), _fixtureText);
    final backups = directory
        .listSync()
        .where((entry) => entry.path.contains('.invalid-'))
        .toList();
    expect(backups, hasLength(1));
    expect(await File(backups.single.path).readAsString(), 'bad');
  });

  test('Asset 长度不符不会生成正式副本', () async {
    final harness = _Harness(directory);
    final wrongManifest = F1dbAssetManifest(
      release: 'test',
      assetPath: 'fixture.db',
      fileName: 'wrong-size.db',
      sizeBytes: _fixtureText.codeUnits.length + 1,
      sha256: 'fixture-hash',
    );
    final installer = F1dbAssetInstaller(
      assetBundle: harness.bundle,
      manifest: wrongManifest,
      databasesPath: () async => directory.path,
      availableBytes: (_) async => 20 * 1024 * 1024,
      sha256: _Harness._defaultHash,
      pssKb: () async => 100,
      clock: () => DateTime.fromMicrosecondsSinceEpoch(123),
    );

    await expectLater(installer.install(), throwsA(isA<F1dbPocException>()));
    expect(
      await File(p.join(directory.path, 'wrong-size.db')).exists(),
      isFalse,
    );
  });
}
