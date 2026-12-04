import 'package:apex_radio/pages/paddock_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:network_image_mock/network_image_mock.dart';

import 'support/fake_services.dart';

void main() {
  testWidgets(
    '车手两张官方图片可左右切换并以双击透明浮层查看',
    (tester) => mockNetworkImagesFor(() async {
      final driver = buildTestSeason().standings.first;
      await tester.pumpWidget(
        MaterialApp(
          home: DriverDetailPage(driver: driver, season: '2026'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1 / 2'), findsOneWidget);
      await tester.fling(
        find.byKey(const Key('driver-image-gallery')),
        const Offset(-600, 0),
        1200,
      );
      await tester.pumpAndSettle();
      expect(find.text('2 / 2'), findsOneWidget);

      await tester.tap(find.byKey(const Key('driver-image-1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('fullscreen-image-gallery')), findsOneWidget);
      expect(find.byType(BackdropFilter), findsOneWidget);
      expect(find.byType(InteractiveViewer), findsNothing);
      expect(find.text('双击放大 · 再次双击还原 · 左右滑动切换'), findsOneWidget);
      expect(find.text('图片 2 / 2'), findsOneWidget);

      final image = find.byKey(const Key('media-viewer-image-1'));
      await tester.tap(image);
      await tester.pump(const Duration(milliseconds: 50));
      await tester.tap(image);
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('media-viewer-zoom-scale')), findsOneWidget);
      expect(
        tester
            .widget<AnimatedScale>(
              find.byKey(const Key('media-viewer-zoom-scale')),
            )
            .scale,
        2,
      );

      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      final hint = tester.widget<AnimatedOpacity>(
        find.byKey(const Key('media-viewer-hint')),
      );
      expect(hint.opacity, 0);

      await tester.drag(
        find.byKey(const Key('fullscreen-image-gallery')),
        const Offset(500, 0),
      );
      await tester.pumpAndSettle();
      expect(find.text('图片 1 / 2'), findsOneWidget);
      expect(tester.takeException(), isNull);
    }),
  );
}
