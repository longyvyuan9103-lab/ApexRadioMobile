import 'package:apex_radio/data/team_editorial_repository.dart';
import 'package:apex_radio/widgets/team_editorial_gallery.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:network_image_mock/network_image_mock.dart';

void main() {
  test('车队官方页只保留大尺寸赛事风采并限制为八张', () {
    final source = List.generate(
      10,
      (index) =>
          'https://media.formula1.com/image/upload/c_fit,w_3200,h_1800/'
          'q_auto/v1/trackside-images/2026/test/team-$index.webp',
    ).join(' ');
    final images = TeamEditorialRepository.parseGallery(
      '$source '
      'https://media.formula1.com/image/upload/e_trim,w_160,h_90/'
      'q_auto/v1/sponsors/example.webp',
    );

    expect(images, hasLength(8));
    expect(images.every((url) => url.contains('w_3200')), isTrue);
    expect(images.any((url) => url.contains('/sponsors/')), isFalse);
  });

  testWidgets('车队顶部只展示两张 Formula 1 官方赛车镜像照片', (tester) async {
    await mockNetworkImagesFor(() async {
      await tester.pumpWidget(
        MaterialApp(
          home: const Scaffold(
            body: TeamPhotoCarousel(constructorId: 'mclaren'),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1 / 2'), findsOneWidget);
      expect(find.byKey(const Key('team-image-0')), findsOneWidget);
      await tester.fling(
        find.byKey(const Key('team-image-gallery')),
        const Offset(-600, 0),
        1200,
      );
      await tester.pumpAndSettle();
      expect(find.text('2 / 2'), findsOneWidget);
      expect(find.byKey(const Key('team-image-1')), findsOneWidget);
      await tester.tap(find.byKey(const Key('team-image-1')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('fullscreen-image-gallery')), findsOneWidget);
      expect(find.text('图片 2 / 2'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
