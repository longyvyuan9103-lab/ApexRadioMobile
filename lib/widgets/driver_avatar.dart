import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';

class DriverAvatar extends StatelessWidget {
  const DriverAvatar({
    super.key,
    required this.code,
    required this.teamColor,
    this.imageUrl,
    this.size = 38,
  });

  final String code;
  final Color teamColor;
  final String? imageUrl;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = _DriverMonogram(code: code, teamColor: teamColor);
    final source = imageUrl;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: teamColor, width: 1.5),
      ),
      clipBehavior: Clip.antiAlias,
      child: source == null
          ? fallback
          : CachedNetworkImage(
              imageUrl: source,
              fit: BoxFit.cover,
              alignment: Alignment.topCenter,
              memCacheWidth: (size * MediaQuery.devicePixelRatioOf(context))
                  .round()
                  .clamp(72, 240),
              maxWidthDiskCache: 360,
              fadeInDuration: const Duration(milliseconds: 100),
              placeholder: (_, _) => fallback,
              errorWidget: (_, _, _) => fallback,
            ),
    );
  }
}

class _DriverMonogram extends StatelessWidget {
  const _DriverMonogram({required this.code, required this.teamColor});

  final String code;
  final Color teamColor;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: Color.alphaBlend(
        teamColor.withAlpha(120),
        Theme.of(context).colorScheme.surfaceContainerHighest,
      ),
      child: Center(
        child: Text(
          code,
          maxLines: 1,
          style: Theme.of(context).textTheme.labelSmall?.copyWith(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            letterSpacing: -0.2,
          ),
        ),
      ),
    );
  }
}
