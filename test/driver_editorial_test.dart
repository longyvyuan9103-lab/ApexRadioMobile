import 'dart:io';

import 'package:apex_radio/data/driver_editorial_repository.dart';
import 'package:apex_radio/widgets/driver_editorial_gallery.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:network_image_mock/network_image_mock.dart';

void main() {
  test('真实官方车手页提取三张大写真并排除新闻缩略图', () {
    final source = File(
      'docs/verification/real-data/f1-driver-antonelli-profile.html',
    ).readAsStringSync();

    final images = DriverEditorialRepository.parseGallery(source);

    expect(images, hasLength(3));
    expect(images.first, contains('2268884816.webp'));
    expect(images.every((url) => url.contains('w_3200')), isTrue);
    expect(images.any((url) => url.contains('w_352')), isFalse);
  });

  test('车手图库合并定妆照并限制为 5 至 8 张', () {
    final images = DriverEditorialRepository.mergeGallery(
      'norris',
      List.generate(
        7,
        (index) =>
            'https://media.formula1.com/image/upload/c_fit,w_3200,h_1800/'
            'q_auto/v1/trackside-images/2026/test/photo-$index.webp',
      ),
    );

    expect(images.length, 8);
    expect(images.first, contains('/common/f1/2026/mclaren/lannor01/'));
    expect(images.toSet().length, images.length);
  });

  testWidgets('车手顶部只展示两张 Formula 1 官方镜像照片', (tester) async {
    await mockNetworkImagesFor(() async {
      await tester.pumpWidget(
        MaterialApp(
          home: const Scaffold(
            body: DriverPhotoCarousel(driverId: 'antonelli'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1 / 2'), findsOneWidget);
      expect(find.byKey(const Key('driver-image-0')), findsOneWidget);
      await tester.fling(
        find.byKey(const Key('driver-image-gallery')),
        const Offset(-600, 0),
        1200,
      );
      await tester.pumpAndSettle();
      expect(find.text('2 / 2'), findsOneWidget);
      expect(find.byKey(const Key('driver-image-1')), findsOneWidget);
      await tester.tap(find.byKey(const Key('driver-image-1')));
      await tester.pumpAndSettle();
      expect(find.text('图片 2 / 2'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
