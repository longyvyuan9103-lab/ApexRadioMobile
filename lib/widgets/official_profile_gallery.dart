import 'package:material_ui/material_ui.dart';
import '../theme/apex_spacing.dart';

import 'media_viewer.dart';
import 'network_media.dart';

class OfficialProfileGallery extends StatefulWidget {
  const OfficialProfileGallery({
    super.key,
    required this.images,
    required this.fallbackIcon,
    required this.galleryKey,
    required this.imageKeyPrefix,
    this.height = 300,
    this.fit = BoxFit.contain,
    this.alignment = Alignment.bottomCenter,
    this.counterAtTop = false,
  });

  final List<String> images;
  final IconData fallbackIcon;
  final Key galleryKey;
  final String imageKeyPrefix;
  final double height;
  final BoxFit fit;
  final Alignment alignment;

  /// True when the counter of the images sits at the top of the card.
  ///
  /// The immersive card leaves its lower half to the text that lies on
  /// it, so the counter moves up.
  final bool counterAtTop;

  @override
  State<OfficialProfileGallery> createState() => _OfficialProfileGalleryState();
}

class _OfficialProfileGalleryState extends State<OfficialProfileGallery> {
  late final PageController _controller;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _controller = PageController();
  }

  @override
  void didUpdateWidget(covariant OfficialProfileGallery oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.images.length != widget.images.length ||
        oldWidget.images.join() != widget.images.join()) {
      _index = 0;
      if (_controller.hasClients) _controller.jumpToPage(0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final images = widget.images;
    if (images.isEmpty) {
      return SizedBox(
        height: widget.height,
        width: double.infinity,
        child: NetworkMedia(
          url: null,
          fallbackIcon: widget.fallbackIcon,
          fit: widget.fit,
        ),
      );
    }
    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          PageView.builder(
            key: widget.galleryKey,
            controller: _controller,
            physics: const ClampingScrollPhysics(),
            allowImplicitScrolling: true,
            itemCount: images.length,
            onPageChanged: (value) => setState(() => _index = value),
            itemBuilder: (context, index) => GestureDetector(
              key: Key('${widget.imageKeyPrefix}-$index'),
              onTap: () =>
                  openMediaViewer(context, images, initialIndex: index),
              child: NetworkMedia(
                url: images[index],
                fallbackIcon: widget.fallbackIcon,
                fit: widget.fit,
                alignment: widget.alignment,
              ),
            ),
          ),
          Positioned(
            right: 12,
            top: widget.counterAtTop ? 10 : null,
            bottom: widget.counterAtTop ? null : 10,
            child: IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black.withAlpha(115),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: ApexSpacing.gap9,
                    vertical: ApexSpacing.gap4,
                  ),
                  child: Text(
                    '${_index + 1} / ${images.length}',
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: Colors.white,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
