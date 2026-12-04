import 'package:apex_radio/pages/paddock_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fake_services.dart';

void main() {
  testWidgets('车手两张官方图片可全屏查看并左右切换', (tester) async {
    final driver = buildTestSeason().standings.first;
    await tester.pumpWidget(
      MaterialApp(
        home: DriverDetailPage(driver: driver, season: '2026'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('driver-image-0')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('fullscreen-image-gallery')), findsOneWidget);
    expect(find.byType(InteractiveViewer), findsOneWidget);
    expect(find.text('图片 1 / 2'), findsOneWidget);

    await tester.drag(
      find.byKey(const Key('fullscreen-image-gallery')),
      const Offset(-500, 0),
    );
    await tester.pumpAndSettle();
    expect(find.text('图片 2 / 2'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
