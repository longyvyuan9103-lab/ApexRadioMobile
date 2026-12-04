import 'package:apex_radio/app.dart';
import 'package:apex_radio/pages/main_shell.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fake_services.dart';

Widget _buildApp() {
  return ApexRadioApp(
    raceRepository: FakeRaceRepository(),
    newsRepository: FakeNewsRepository(),
    newsTranslator: FakeNewsTranslator(),
    mediaPicker: FakeMediaPicker(),
    autoLoadSchedule: false,
  );
}

void main() {
  testWidgets('品牌首屏在延时和淡入后进入 MainShell', (tester) async {
    await tester.pumpWidget(_buildApp());

    expect(find.byKey(const Key('brand-splash')), findsOneWidget);
    expect(find.byType(MainShell), findsNothing);

    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byKey(const Key('brand-splash')), findsNothing);
    expect(find.byType(MainShell), findsOneWidget);
  });

  testWidgets('品牌首屏提前 dispose 会取消 Timer', (tester) async {
    await tester.pumpWidget(_buildApp());
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(seconds: 2));

    expect(tester.takeException(), isNull);
  });

  testWidgets('360 x 640 窄屏品牌首屏无溢出', (tester) async {
    tester.view.physicalSize = const Size(360, 640);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(_buildApp());

    expect(find.byKey(const Key('brand-splash')), findsOneWidget);
    expect(tester.getSize(find.byType(Image)).width, lessThanOrEqualTo(300));
    expect(tester.takeException(), isNull);

    await tester.pump(const Duration(milliseconds: 1500));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
  });
}
