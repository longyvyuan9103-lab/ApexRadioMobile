import 'dart:io';
import 'dart:ui' as ui;

import 'package:apex_radio/widgets/circuit_outline.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('render', (tester) async {
    tester.view.physicalSize = const Size(600, 320);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Row(
            children: [
              RepaintBoundary(
                key: const Key('small'),
                child: const SizedBox(
                  height: 58,
                  width: 64,
                  child: CircuitOutline(circuitId: 'monaco', showCaption: false),
                ),
              ),
              RepaintBoundary(
                key: const Key('big'),
                child: const SizedBox(
                  height: 200,
                  width: 260,
                  child: CircuitOutline(circuitId: 'monaco', showCaption: false),
                ),
              ),
            ],
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    for (final key in const ['small', 'big']) {
      final boundary = tester.renderObject<RenderRepaintBoundary>(
        find.byKey(Key(key)),
      );
      final image = await boundary.toImage(pixelRatio: 3);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      File('build/verify_$key.png').writeAsBytesSync(data!.buffer.asUint8List());
    }
  });
}
