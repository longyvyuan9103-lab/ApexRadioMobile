import 'package:material_ui/material_ui.dart';

import '../data/race_header_images.dart';
import '../domain/race.dart';
import '../theme/apex_spacing.dart';
import '../theme/apex_theme.dart';
import 'circuit_outline.dart';
import 'ui_primitives.dart';
import 'network_media.dart';
import 'race_display.dart';
import 'race_time.dart';

class RaceSummaryCard extends StatelessWidget {
  const RaceSummaryCard({
    super.key,
    required this.race,
    required this.onTap,
    this.featured = false,
    this.statusLabelOverride,
    this.statusColorOverride,
    this.onSubscribe,
  });

  final Race race;
  final VoidCallback onTap;
  final bool featured;
  final String? statusLabelOverride;
  final Color? statusColorOverride;

  /// Subscribes this race weekend, when the page offers it.
  ///
  /// The action is optional, so every other place that shows a card is
  /// unchanged.
  final VoidCallback? onSubscribe;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (defaultLabel, defaultColor) = switch (race.status) {
      RaceStatus.completed => ('已结束', scheme.primary),
      RaceStatus.next => ('下一站', scheme.secondary),
      RaceStatus.upcoming => ('未开始', scheme.tertiary),
    };
    final label = statusLabelOverride ?? defaultLabel;
    final color = statusColorOverride ?? defaultColor;
    final cardColor = Color.alphaBlend(
      color.withAlpha(featured ? 34 : 18),
      featured ? scheme.surfaceContainerHigh : ApexColors.background,
    );
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: cardColor,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: color.withAlpha(featured ? 95 : 58)),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: SizedBox(
          height: featured ? 176 : 96,
          child: Stack(
            children: [
              Positioned.fill(
                child: NetworkMedia(
                  key: featured
                      ? const Key('featured-race-photo')
                      : Key('race-photo-${race.round}'),
                  url: raceHeaderImage(race.circuitId),
                  fallbackIcon: Icons.sports_motorsports_rounded,
                  fit: BoxFit.cover,
                  maxCacheWidth: featured ? 1600 : 960,
                ),
              ),
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.centerLeft,
                      end: Alignment.centerRight,
                      colors: featured
                          ? [
                              ApexColors.background.withAlpha(218),
                              ApexColors.background.withAlpha(158),
                              ApexColors.background.withAlpha(72),
                            ]
                          : [
                              ApexColors.background.withAlpha(238),
                              ApexColors.background.withAlpha(202),
                              ApexColors.background.withAlpha(126),
                            ],
                      stops: const [0, 0.58, 1],
                    ),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: 4,
                child: ColoredBox(color: color),
              ),
              if (featured)
                Positioned(
                  top: 12,
                  right: 14,
                  child: StatusPill(label, color: color),
                ),
              Positioned.fill(
                child: Padding(
                  padding: EdgeInsets.fromLTRB(
                    featured ? ApexSpacing.gap16 : ApexSpacing.gap14,
                    featured ? ApexSpacing.gap12 : ApexSpacing.gap8,
                    featured ? ApexSpacing.gap14 : ApexSpacing.gap10,
                    featured ? ApexSpacing.gap12 : ApexSpacing.gap8,
                  ),
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final circuitWidth = featured
                          ? (constraints.maxWidth * 0.38).clamp(92.0, 150.0)
                          : 64.0;
                      return Row(
                        children: [
                          SizedBox(
                            width: circuitWidth,
                            height: featured ? constraints.maxHeight : 58,
                            child: CircuitOutline(
                              circuitId: race.circuitId,
                              showCaption: false,
                            ),
                          ),
                          SizedBox(width: featured ? 16 : 10),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Expanded(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Text.rich(
                                          TextSpan(
                                            children: [
                                              TextSpan(
                                                text: '第${race.round}站  ',
                                                style: Theme.of(context)
                                                    .textTheme
                                                    .labelMedium
                                                    ?.copyWith(
                                                      color: color,
                                                      fontWeight:
                                                          FontWeight.w900,
                                                    ),
                                              ),
                                              TextSpan(
                                                text: raceDisplayName(race),
                                              ),
                                            ],
                                          ),
                                          maxLines: 1,
                                          style:
                                              (featured
                                                      ? Theme.of(context)
                                                            .textTheme
                                                            .titleLarge
                                                      : Theme.of(context)
                                                            .textTheme
                                                            .titleMedium)
                                                  ?.copyWith(
                                                    fontWeight: FontWeight.w900,
                                                  ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                SizedBox(height: featured ? 8 : 4),
                                Text(
                                  featured
                                      ? '当地 ${circuitTimeLabel(race.start, race.circuitId, hasExplicitTime: race.hasExplicitTime, includeOffset: false)}\n'
                                            '北京 ${beijingTimeLabel(race.start, hasExplicitTime: race.hasExplicitTime)}'
                                      : '北京 ${beijingTimeLabel(race.start, hasExplicitTime: race.hasExplicitTime)}\n'
                                            '赛道 ${circuitTimeLabel(race.start, race.circuitId, hasExplicitTime: race.hasExplicitTime, includeOffset: false)}',
                                  style: Theme.of(context).textTheme.bodySmall
                                      ?.copyWith(
                                        color: scheme.onSurfaceVariant,
                                        height: featured ? 1.4 : 1.3,
                                        fontSize: 12,
                                      ),
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ],
                            ),
                          ),
                          if (!featured) ...[
                            const SizedBox(width: 8),
                            StatusPill(label, color: color),
                          ],
                          if (onSubscribe != null) ...[
                            const SizedBox(width: 4),
                            IconButton(
                              key: Key('race-subscribe-${race.round}'),
                              onPressed: onSubscribe,
                              tooltip: '订阅本站',
                              icon: const Icon(
                                Icons.notifications_active_outlined,
                                size: 19,
                              ),
                              visualDensity: VisualDensity.compact,
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 34,
                                minHeight: 34,
                              ),
                            ),
                          ],
                          const SizedBox(width: 4),
                          const Icon(Icons.chevron_right_rounded),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
