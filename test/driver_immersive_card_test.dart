import 'package:apex_radio/pages/paddock_page.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:network_image_mock/network_image_mock.dart';

import 'support/fake_services.dart';

/// The two official portraits are the background of the card of the
/// driver, and the lower half of the picture fades into the page so
/// the text can lie on it.
void main() {
  testWidgets('车手详情页顶部是沉浸式背景卡，文字压在渐变之上', (tester) async {
    await mockNetworkImagesFor(() async {
      final driver = buildTestSeason().standings.first;
      await tester.pumpWidget(
        MaterialApp(
          home: DriverDetailPage(driver: driver, season: '2026'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('driver-image-gallery')), findsOneWidget);
      expect(find.byKey(const Key('driver-detail-name')), findsOneWidget);
      expect(find.byKey(const Key('driver-detail-number')), findsOneWidget);

      // The name lies on the picture of the card, not below it.
      final name = tester.getRect(
        find.byKey(const Key('driver-detail-name')),
      );
      final gallery = tester.getRect(
        find.byKey(const Key('driver-image-gallery')),
      );
      expect(name.bottom, lessThanOrEqualTo(gallery.bottom));
      expect(name.top, greaterThan(gallery.top));

      expect(tester.takeException(), isNull);
    });
  });

  testWidgets('背景卡的两张照片可以左右滑动', (tester) async {
    await mockNetworkImagesFor(() async {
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

      expect(tester.takeException(), isNull);
    });
  });
}