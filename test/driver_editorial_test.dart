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

  testWidgets('两张额外写真可横向展示并点击全屏查看', (tester) async {
    await mockNetworkImagesFor(() async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: DriverEditorialGallery(
              driverId: 'antonelli',
              repository: _FakeEditorialRepository(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('围场写真'), findsOneWidget);
      expect(find.byKey(const Key('driver-editorial-image-0')), findsOneWidget);
      expect(find.byKey(const Key('driver-editorial-image-1')), findsOneWidget);
      await tester.tap(find.byKey(const Key('driver-editorial-image-0')));
      await tester.pumpAndSettle();
      expect(find.text('图片 1 / 2'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

class _FakeEditorialRepository implements DriverEditorialRepository {
  @override
  Future<List<String>> fetchGallery(String driverId) async => const [
    'https://media.formula1.com/image/upload/t_16by9Centre/c_fit,w_3200,h_1800/q_auto/v1/trackside-images/2026/test/photo-1.webp',
    'https://media.formula1.com/image/upload/t_16by9South/c_fit,w_3200,h_1800/q_auto/v1/trackside-images/2026/test/photo-2.webp',
  ];

  @override
  void dispose() {}
}
