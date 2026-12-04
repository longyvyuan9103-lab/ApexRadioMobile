import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:url_launcher/url_launcher.dart';

class NetworkMedia extends StatelessWidget {
  const NetworkMedia({
    super.key,
    this.url,
    required this.fallbackIcon,
    this.fit = BoxFit.cover,
    this.alignment = Alignment.center,
    this.maxCacheWidth = 1280,
    this.fallbackUrl,
  });

  final String? url;
  final String? fallbackUrl;
  final IconData fallbackIcon;
  final BoxFit fit;
  final Alignment alignment;
  final int maxCacheWidth;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final source = url;
    if (source == null) return _Placeholder(icon: fallbackIcon);
    return LayoutBuilder(
      builder: (context, constraints) {
        final logicalWidth = constraints.hasBoundedWidth
            ? constraints.maxWidth
            : MediaQuery.sizeOf(context).width;
        final deviceWidth =
            (logicalWidth * MediaQuery.devicePixelRatioOf(context)).round();
        final cacheWidth = deviceWidth.clamp(256, maxCacheWidth);
        return CachedNetworkImage(
          imageUrl: source,
          fit: fit,
          alignment: alignment,
          filterQuality: FilterQuality.medium,
          memCacheWidth: cacheWidth,
          maxWidthDiskCache: maxCacheWidth,
          fadeInDuration: const Duration(milliseconds: 120),
          placeholder: (context, url) => ColoredBox(
            color: scheme.surfaceContainerHigh,
            child: _Placeholder(icon: fallbackIcon),
          ),
          errorWidget: (context, url, error) {
            final fallback = fallbackUrl;
            if (fallback != null && fallback != source) {
              return NetworkMedia(
                url: fallback,
                fallbackIcon: fallbackIcon,
                fit: fit,
                alignment: alignment,
                maxCacheWidth: maxCacheWidth,
              );
            }
            return ColoredBox(
              color: scheme.surfaceContainerHigh,
              child: _Placeholder(icon: fallbackIcon),
            );
          },
        );
      },
    );
  }
}

class _Placeholder extends StatelessWidget {
  const _Placeholder({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Icon(
        icon,
        size: 36,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
      ),
    );
  }
}

Future<void> openExternalLink(BuildContext context, String? source) async {
  final uri = source == null ? null : Uri.tryParse(source);
  if (uri == null || !uri.isScheme('https')) {
    _showLinkError(context, '当前没有可打开的来源链接。');
    return;
  }
  try {
    final opened = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!opened && context.mounted) {
      _showLinkError(context, '无法打开浏览器，请稍后重试。');
    }
  } on Object {
    if (context.mounted) _showLinkError(context, '无法打开浏览器，请稍后重试。');
  }
}

void _showLinkError(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}
