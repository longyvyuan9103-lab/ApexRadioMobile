import 'package:material_ui/material_ui.dart';

import '../data/f1_media_catalog.dart';
import 'official_profile_gallery.dart';

class DriverPhotoCarousel extends StatelessWidget {
  const DriverPhotoCarousel({
    super.key,
    required this.driverId,
    this.height = 300,
    this.immersive = false,
  });

  final String driverId;
  final double height;

  /// True when the photo becomes the background of the card.
  ///
  /// The picture is then cropped to the upper body and fills the whole
  /// card, so the text of the page can lie on the lower half of it.
  final bool immersive;

  @override
  Widget build(BuildContext context) {
    return OfficialProfileGallery(
      images: F1MediaCatalog.driverGallery(driverId),
      fallbackIcon: Icons.person_rounded,
      galleryKey: const Key('driver-image-gallery'),
      imageKeyPrefix: 'driver-image',
      height: height,
      fit: immersive ? BoxFit.cover : BoxFit.contain,
      alignment: immersive ? Alignment.topCenter : Alignment.bottomCenter,
      counterAtTop: immersive,
    );
  }
}
