import 'dart:ui' as ui;

import 'package:apex_radio/widgets/circuit_outline.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// 一个闭合的小回路，用来直接驱动绘制层。
List<List<Offset>> _squareLoop() => [
  const [
    Offset(0, 0),
    Offset(100, 0),
    Offset(100, 60),
    Offset(50, 80),
    Offset(0, 60),
    Offset(0, 0),
  ],
];

CircuitOutlinePainter _painter({
  List<List<Offset>>? lines,
  Color color = const Color(0xFFE10600),
  Color edgeColor = const Color(0xFF5A0400),
  Color highlightColor = const Color(0xFFFF9A93),
  Color shadowColor = const Color(0x33000000),
  bool showStartMarker = true,
}) => CircuitOutlinePainter(
  lines: lines ?? _squareLoop(),
  color: color,
  edgeColor: edgeColor,
  highlightColor: highlightColor,
  shadowColor: shadowColor,
  showStartMarker: showStartMarker,
);

void main() {
  group('CircuitOutline 组件', () {
    testWidgets('showCaption 为 false 时渲染赛道轮廓且不抛异常', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 58,
              width: 64,
              child: const CircuitOutline(
                circuitId: 'monaco',
                showCaption: false,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.byType(CircuitOutline), findsOneWidget);
      expect(tester.takeException(), isNull);
      // 轮廓加载完成后应出现 CustomPaint 画布。
      expect(find.byType(CustomPaint), findsWidgets);
    });

    testWidgets('未知赛道降级为提示文案而不是崩溃', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 58,
              width: 64,
              child: CircuitOutline(
                circuitId: 'not_a_real_circuit',
                showCaption: false,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(tester.takeException(), isNull);
      expect(find.text('赛道轮廓暂不可用'), findsOneWidget);
    });

    testWidgets('巴林赛道渲染真实轮廓而不是占位文案', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SizedBox(
              height: 58,
              width: 64,
              child: CircuitOutline(
                circuitId: 'bahrain',
                showCaption: false,
              ),
            ),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(tester.takeException(), isNull);
      // 2027 赛季的巴林站有轮廓资产，不应落到占位文案。
      expect(find.text('赛道轮廓暂不可用'), findsNothing);
      expect(find.text('赛道轮廓加载失败'), findsNothing);
      expect(find.byType(CustomPaint), findsWidgets);
    });

    testWidgets('showCaption 为 true 时保留语义标签与说明文案', (tester) async {
      final handle = tester.binding.ensureSemantics();
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: CircuitOutline(circuitId: 'monaco'),
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(tester.takeException(), isNull);
      expect(
        find.text('真实赛道轮廓：bacinger/f1-circuits · MIT · 非官方数据'),
        findsOneWidget,
      );
      expect(
        find.bySemanticsLabel('真实赛道轮廓，非官方示意图'),
        findsOneWidget,
      );
      handle.dispose();
    });
  });

  group('CircuitOutlinePainter 绘制层', () {
    test('paint 可在 PictureRecorder 的 Canvas 上执行而不抛异常', () {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      final painter = _painter();

      expect(() => painter.paint(canvas, const Size(64, 58)), returnsNormally);

      recorder.endRecording().dispose();
    });

    test('paint 在空尺寸与空轮廓下安全返回', () {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);
      final painter = _painter(lines: const []);

      expect(() => painter.paint(canvas, const Size(64, 58)), returnsNormally);
      expect(
        () => _painter().paint(canvas, Size.zero),
        returnsNormally,
      );

      recorder.endRecording().dispose();
    });

    test('paint 绘制起跑点白点与阴影层', () {
      final recorder = ui.PictureRecorder();
      final canvas = Canvas(recorder);

      _painter(showStartMarker: true).paint(canvas, const Size(64, 58));
      final withMarker = recorder.endRecording();
      expect(withMarker, isNotNull);
      withMarker.dispose();

      final plainRecorder = ui.PictureRecorder();
      _painter(showStartMarker: false).paint(
        Canvas(plainRecorder),
        const Size(64, 58),
      );
      final withoutMarker = plainRecorder.endRecording();
      expect(withoutMarker, isNotNull);
      withoutMarker.dispose();
    });

    test('shouldRepaint 在颜色变化时返回 true', () {
      final base = _painter();
      final recolored = _painter(color: const Color(0xFF00D26A));

      expect(base.shouldRepaint(recolored), isTrue);
      expect(recolored.shouldRepaint(base), isTrue);
    });

    test('shouldRepaint 在派生色变化时返回 true', () {
      final base = _painter();

      expect(
        base.shouldRepaint(_painter(edgeColor: const Color(0xFF111111))),
        isTrue,
      );
      expect(
        base.shouldRepaint(
          _painter(highlightColor: const Color(0xFFFFFFFF)),
        ),
        isTrue,
      );
      expect(
        base.shouldRepaint(_painter(shadowColor: const Color(0x55000000))),
        isTrue,
      );
    });

    test('shouldRepaint 在轮廓线条变化时返回 true', () {
      final base = _painter();
      final moved = _painter(
        lines: [
          const [
            Offset(5, 5),
            Offset(120, 5),
            Offset(120, 70),
            Offset(60, 90),
            Offset(5, 70),
            Offset(5, 5),
          ],
        ],
      );

      expect(base.shouldRepaint(moved), isTrue);
    });

    test('shouldRepaint 在起跑点开关变化时返回 true', () {
      expect(
        _painter(showStartMarker: true)
            .shouldRepaint(_painter(showStartMarker: false)),
        isTrue,
      );
    });

    test('shouldRepaint 在颜色与线条都不变时返回 false', () {
      final base = _painter();
      final same = _painter();

      expect(base.shouldRepaint(same), isFalse);
      expect(same.shouldRepaint(base), isFalse);
    });

    test('小尺寸下线宽仍保证外层描边清晰可见', () {
      for (final minDimension in const [40.0, 58.0, 64.0, 70.0]) {
        final widths = CircuitOutlinePainter.strokeWidthsFor(minDimension);
        expect(widths.edge, greaterThanOrEqualTo(3.0));
        expect(widths.edge, greaterThan(widths.body));
        expect(widths.body, greaterThan(widths.core));
        expect(widths.shadowOffset, inInclusiveRange(1.0, 2.0));
      }
    });

    test('大尺寸下线宽按比例放大但仍有上限', () {
      final small = CircuitOutlinePainter.strokeWidthsFor(58);
      final large = CircuitOutlinePainter.strokeWidthsFor(240);

      expect(large.edge, greaterThan(small.edge));
      expect(large.body, greaterThan(small.body));
      expect(large.edge, lessThanOrEqualTo(12.0));
      expect(large.body, lessThanOrEqualTo(7.0));
    });
  });
}
