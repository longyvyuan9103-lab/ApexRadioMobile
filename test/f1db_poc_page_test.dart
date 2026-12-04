import 'dart:async';

import 'package:apex_radio/data/f1db/f1db_poc_repository.dart';
import 'package:apex_radio/pages/f1db_poc_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

class _PendingRunner implements F1dbPocRunner {
  bool closed = false;

  @override
  Future<F1dbPocReport> run() => Completer<F1dbPocReport>().future;

  @override
  Future<void> close() async {
    closed = true;
  }
}

class _FailingRunner implements F1dbPocRunner {
  @override
  Future<F1dbPocReport> run() async => throw StateError('test open failure');

  @override
  Future<void> close() async {}
}

void main() {
  testWidgets('POC 页面 dispose 会关闭唯一 Repository 所有者', (tester) async {
    final runner = _PendingRunner();
    await tester.pumpWidget(MaterialApp(home: F1dbPocPage(runner: runner)));

    expect(find.text('正在校验副本并以只读方式查询…'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());

    expect(runner.closed, isTrue);
  });

  testWidgets('打开失败显示真实错误和重试入口', (tester) async {
    await tester.pumpWidget(
      MaterialApp(home: F1dbPocPage(runner: _FailingRunner())),
    );
    await tester.pump();

    expect(find.byKey(const Key('f1db-poc-error')), findsOneWidget);
    expect(find.textContaining('test open failure'), findsOneWidget);
    expect(find.text('重试'), findsOneWidget);
  });
}
