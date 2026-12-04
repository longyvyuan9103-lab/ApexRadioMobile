import 'package:material_ui/material_ui.dart';

import '../data/f1_media_catalog.dart';
import 'official_profile_gallery.dart';

class TeamPhotoCarousel extends StatelessWidget {
  const TeamPhotoCarousel({
    super.key,
    required this.constructorId,
    this.height = 220,
  });

  final String constructorId;
  final double height;

  @override
  Widget build(BuildContext context) {
    return OfficialProfileGallery(
      images: F1MediaCatalog.teamCarGallery(constructorId),
      fallbackIcon: Icons.directions_car_rounded,
      galleryKey: const Key('team-image-gallery'),
      imageKeyPrefix: 'team-image',
      height: height,
    );
  }
}
