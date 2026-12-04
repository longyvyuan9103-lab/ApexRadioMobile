import 'package:material_ui/material_ui.dart';

import '../data/driver_editorial_repository.dart';
import 'common.dart';
import 'media_viewer.dart';
import 'network_media.dart';

class DriverEditorialGallery extends StatefulWidget {
  const DriverEditorialGallery({
    super.key,
    required this.driverId,
    this.repository,
  });

  final String driverId;
  final DriverEditorialRepository? repository;

  @override
  State<DriverEditorialGallery> createState() => _DriverEditorialGalleryState();
}

class _DriverEditorialGalleryState extends State<DriverEditorialGallery> {
  late final DriverEditorialRepository _repository;
  late Future<List<String>> _gallery;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? DriverEditorialRepository();
    _gallery = _repository.fetchGallery(widget.driverId);
  }

  void _retry() {
    setState(() => _gallery = _repository.fetchGallery(widget.driverId));
  }

  @override
  void dispose() {
    if (widget.repository == null) _repository.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<String>>(
      future: _gallery,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return const SizedBox(
            height: 140,
            child: Center(child: CircularProgressIndicator()),
          );
        }
        if (snapshot.hasError) {
          return Card(
            elevation: 0,
            child: ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('围场写真暂时未能加载'),
              subtitle: const Text('定妆照与车手资料不受影响。'),
              trailing: IconButton(
                key: const Key('driver-editorial-retry'),
                tooltip: '重试写真',
                onPressed: _retry,
                icon: const Icon(Icons.refresh_rounded),
              ),
            ),
          );
        }
        final images = snapshot.data ?? const <String>[];
        if (images.isEmpty) return const SizedBox.shrink();
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SectionHeader('围场写真'),
            const SizedBox(height: 6),
            Text(
              '来自 Formula 1 官方车手页 · 左右滑动 · 点击全屏查看',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Theme.of(context).colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 190,
              child: ListView.separated(
                key: const Key('driver-editorial-gallery'),
                scrollDirection: Axis.horizontal,
                physics: const ClampingScrollPhysics(),
                itemCount: images.length,
                separatorBuilder: (_, _) => const SizedBox(width: 12),
                itemBuilder: (context, index) => GestureDetector(
                  key: Key('driver-editorial-image-$index'),
                  onTap: () =>
                      openMediaViewer(context, images, initialIndex: index),
                  child: SizedBox(
                    width: 300,
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: NetworkMedia(
                        url: _thumbnail(images[index]),
                        fallbackIcon: Icons.photo_rounded,
                        maxCacheWidth: 960,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  static String _thumbnail(String source) {
    const original = 'c_fit,w_3200,h_1800';
    if (source.contains(original)) {
      return source.replaceFirst(original, 'c_fill,w_800,h_500');
    }
    return source.replaceFirst(
      '/image/upload/',
      '/image/upload/c_fill,w_800,h_500/',
    );
  }
}
