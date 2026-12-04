import 'package:apex_radio/data/f1db/f1db_asset_installer.dart';
import 'package:apex_radio/data/f1db/f1db_download_repository.dart';
import 'package:apex_radio/data/f1db/f1db_poc_repository.dart';
import 'package:apex_radio/pages/f1db_download_poc_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _FakeDownloader implements F1dbDownloadRunner {
  _FakeDownloader(this.events, {this.error, this.delay});

  final List<String> events;
  final Object? error;
  final Duration? delay;
  int calls = 0;
  bool? forced;

  @override
  Future<F1dbDownloadResult> update({bool forceDownload = false}) async {
    calls++;
    forced = forceDownload;
    events.add('download');
    final wait = delay;
    if (wait != null) await Future<void>.delayed(wait);
    final failure = error;
    if (failure != null) throw failure;
    return const F1dbDownloadResult(
      path: 'fixture.db',
      updated: true,
      downloadMs: 10,
      extractMs: 20,
      totalMs: 30,
      availableBytes: 1000,
      backupCreated: false,
      pssSamplesKb: {'before_update': 100, 'after_update': 120},
    );
  }
}

class _FakeVerifier implements F1dbPocRunner {
  _FakeVerifier(this.events);

  final List<String> events;
  int closeCalls = 0;
  int runCalls = 0;

  @override
  Future<void> close() async {
    closeCalls++;
    events.add('close');
  }

  @override
  Future<F1dbPocReport> run() async {
    runCalls++;
    events.add('verify');
    return const F1dbPocReport(
      installation: F1dbAssetInstallResult(
        path: 'fixture.db',
        copied: false,
        elapsedMs: 1,
        availableBytes: 1000,
        pssSamplesKb: {},
      ),
      sqliteVersion: 'test-sqlite',
      integrity: 'ok',
      integrityMs: 2,
      queryMs: 3,
      checks: {},
      podium: [],
      mcLarenDrivers: [],
      writeRejected: true,
      databaseUnchanged: true,
    );
  }
}

void main() {
  testWidgets('初始不自动下载，点击后先关闭旧连接再更新和验证', (tester) async {
    final events = <String>[];
    final downloader = _FakeDownloader(events);
    final verifier = _FakeVerifier(events);
    await tester.pumpWidget(
      MaterialApp(
        home: F1dbDownloadPocPage(downloader: downloader, verifier: verifier),
      ),
    );
    await tester.pump();

    expect(downloader.calls, 0);
    expect(verifier.runCalls, 0);
    expect(verifier.closeCalls, 0);

    await tester.tap(find.byKey(const Key('f1db-download-check')));
    await tester.pumpAndSettle();

    expect(downloader.calls, 1);
    expect(downloader.forced, isFalse);
    expect(verifier.closeCalls, 1);
    expect(verifier.runCalls, 1);
    expect(events, ['close', 'download', 'verify']);
    expect(find.byKey(const Key('f1db-download-pass')), findsOneWidget);
  });

  testWidgets('强制更新按钮传递强制参数', (tester) async {
    final events = <String>[];
    final downloader = _FakeDownloader(events);
    final verifier = _FakeVerifier(events);
    await tester.pumpWidget(
      MaterialApp(
        home: F1dbDownloadPocPage(downloader: downloader, verifier: verifier),
      ),
    );

    await tester.tap(find.byKey(const Key('f1db-download-force')));
    await tester.pumpAndSettle();

    expect(downloader.calls, 1);
    expect(downloader.forced, isTrue);
    expect(find.byKey(const Key('f1db-download-pass')), findsOneWidget);
  });

  testWidgets('页面 dispose 会关闭验证器', (tester) async {
    final events = <String>[];
    final verifier = _FakeVerifier(events);
    await tester.pumpWidget(
      MaterialApp(
        home: F1dbDownloadPocPage(
          downloader: _FakeDownloader(events),
          verifier: verifier,
        ),
      ),
    );

    await tester.pumpWidget(const SizedBox.shrink());

    expect(verifier.closeCalls, 1);
  });

  testWidgets('下载期间 dispose 后不会在完成时重新打开验证器', (tester) async {
    final events = <String>[];
    final downloader = _FakeDownloader(
      events,
      delay: const Duration(seconds: 1),
    );
    final verifier = _FakeVerifier(events);
    await tester.pumpWidget(
      MaterialApp(
        home: F1dbDownloadPocPage(downloader: downloader, verifier: verifier),
      ),
    );

    await tester.tap(find.byKey(const Key('f1db-download-check')));
    await tester.pump();
    expect(downloader.calls, 1);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));

    expect(verifier.closeCalls, 2);
    expect(verifier.runCalls, 0);
  });

  testWidgets('下载失败显示真实异常且不执行只读验证', (tester) async {
    final events = <String>[];
    final downloader = _FakeDownloader(
      events,
      error: StateError('official download unavailable'),
    );
    final verifier = _FakeVerifier(events);
    await tester.pumpWidget(
      MaterialApp(
        home: F1dbDownloadPocPage(downloader: downloader, verifier: verifier),
      ),
    );

    await tester.tap(find.byKey(const Key('f1db-download-check')));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('f1db-download-error')), findsOneWidget);
    expect(
      find.textContaining('official download unavailable'),
      findsOneWidget,
    );
    expect(verifier.runCalls, 0);
    expect(find.byKey(const Key('f1db-download-pass')), findsNothing);
  });
}
