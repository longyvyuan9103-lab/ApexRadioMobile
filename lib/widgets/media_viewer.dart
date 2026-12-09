import 'dart:async';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import '../theme/apex_spacing.dart';

import 'network_media.dart';

Future<void> openMediaViewer(
  BuildContext context,
  List<String> urls, {
  int initialIndex = 0,
}) {
  if (urls.isEmpty) return Future.value();
  return showGeneralDialog<void>(
    context: context,
    barrierDismissible: true,
    barrierLabel: '关闭图片',
    barrierColor: Colors.transparent,
    transitionDuration: const Duration(milliseconds: 180),
    pageBuilder: (context, animation, secondaryAnimation) =>
        MediaViewerPage(urls: urls, initialIndex: initialIndex),
    transitionBuilder: (context, animation, secondaryAnimation, child) =>
        FadeTransition(opacity: animation, child: child),
  );
}

class MediaViewerPage extends StatefulWidget {
  const MediaViewerPage({super.key, required this.urls, this.initialIndex = 0});

  final List<String> urls;
  final int initialIndex;

  @override
  State<MediaViewerPage> createState() => _MediaViewerPageState();
}

class _MediaViewerPageState extends State<MediaViewerPage> {
  late final PageController _controller;
  late int _index;
  Timer? _hintTimer;
  bool _showHint = true;

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex.clamp(0, widget.urls.length - 1);
    _controller = PageController(initialPage: _index);
    _hintTimer = Timer(const Duration(milliseconds: 1800), () {
      if (mounted) setState(() => _showHint = false);
    });
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.transparent,
      body: Stack(
        children: [
          Positioned.fill(
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
              child: ColoredBox(color: Colors.black.withAlpha(145)),
            ),
          ),
          SafeArea(
            child: Stack(
              children: [
                PageView.builder(
                  key: const Key('fullscreen-image-gallery'),
                  controller: _controller,
                  itemCount: widget.urls.length,
                  onPageChanged: (value) => setState(() => _index = value),
                  itemBuilder: (context, index) => _DoubleTapImage(
                    key: Key('media-viewer-image-$index'),
                    url: widget.urls[index],
                  ),
                ),
                Positioned(
                  top: 8,
                  left: 16,
                  child: Text(
                    '图片 ${_index + 1} / ${widget.urls.length}',
                    style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: Colors.white.withAlpha(205),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Positioned(
                  top: 2,
                  right: 8,
                  child: IconButton(
                    key: const Key('media-viewer-close'),
                    tooltip: '关闭',
                    onPressed: () => Navigator.of(context).pop(),
                    color: Colors.white,
                    icon: const Icon(Icons.close_rounded),
                  ),
                ),
                Positioned(
                  left: 24,
                  right: 24,
                  bottom: 26,
                  child: IgnorePointer(
                    ignoring: !_showHint,
                    child: AnimatedOpacity(
                      key: const Key('media-viewer-hint'),
                      opacity: _showHint ? 1 : 0,
                      duration: const Duration(milliseconds: 220),
                      child: Center(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: Colors.black.withAlpha(135),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: const Padding(
                            padding: EdgeInsets.symmetric(
                              horizontal: ApexSpacing.gap16,
                              vertical: ApexSpacing.gap8,
                            ),
                            child: Text(
                              '双击放大 · 再次双击还原 · 左右滑动切换',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DoubleTapImage extends StatefulWidget {
  const _DoubleTapImage({super.key, required this.url});

  final String url;

  @override
  State<_DoubleTapImage> createState() => _DoubleTapImageState();
}

class _DoubleTapImageState extends State<_DoubleTapImage> {
  bool _zoomed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onDoubleTap: () => setState(() => _zoomed = !_zoomed),
      child: ClipRect(
        child: AnimatedScale(
          key: const Key('media-viewer-zoom-scale'),
          scale: _zoomed ? 2 : 1,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          child: NetworkMedia(
            url: widget.url,
            fallbackIcon: Icons.image_rounded,
            fit: BoxFit.contain,
            maxCacheWidth: 2400,
          ),
        ),
      ),
    );
  }
}
