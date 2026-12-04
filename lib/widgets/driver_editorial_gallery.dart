import 'package:material_ui/material_ui.dart';

import '../data/f1_media_catalog.dart';
import 'official_profile_gallery.dart';

class DriverPhotoCarousel extends StatelessWidget {
  const DriverPhotoCarousel({
    super.key,
    required this.driverId,
    this.height = 300,
  });

  final String driverId;
  final double height;

  @override
  Widget build(BuildContext context) {
    return OfficialProfileGallery(
      images: F1MediaCatalog.driverGallery(driverId),
      fallbackIcon: Icons.person_rounded,
      galleryKey: const Key('driver-image-gallery'),
      imageKeyPrefix: 'driver-image',
      height: height,
    );
  }
}
