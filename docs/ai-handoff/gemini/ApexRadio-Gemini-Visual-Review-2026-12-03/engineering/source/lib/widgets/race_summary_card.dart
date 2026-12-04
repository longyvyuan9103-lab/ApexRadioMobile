import 'package:material_ui/material_ui.dart';

import '../domain/race.dart';
import 'circuit_outline.dart';
import 'common.dart';
import 'race_display.dart';
import 'race_time.dart';

class RaceSummaryCard extends StatelessWidget {
  const RaceSummaryCard({
    super.key,
    required this.race,
    required this.onTap,
    this.featured = false,
  });

  final Race race;
  final VoidCallback onTap;
  final bool featured;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final (label, color) = switch (race.status) {
      RaceStatus.completed => ('已结束', scheme.onSurfaceVariant),
      RaceStatus.next => ('下一站', scheme.primary),
      RaceStatus.upcoming => ('未开始', scheme.tertiary),
    };
    return Card(
      elevation: 0,
      margin: EdgeInsets.zero,
      color: scheme.surfaceContainer,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: EdgeInsets.all(featured ? 20 : 18),
          child: Row(
            children: [
              SizedBox(
                width: featured ? 92 : 64,
                child: Column(
                  children: [
                    Text(
                      race.round.toString().padLeft(2, '0'),
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                        color: scheme.onSurfaceVariant,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(
                      height: featured ? 96 : 62,
                      child: CircuitOutline(
                        circuitId: race.circuitId,
                        showCaption: false,
                      ),
                    ),
                  ],
                ),
              ),
              SizedBox(width: featured ? 16 : 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (featured) ...[
                      StatusPill(label, color: color),
                      const SizedBox(height: 10),
                    ],
                    Text(
                      raceDisplayName(race),
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${race.location}\n'
                      '赛道当地 ${circuitTimeLabel(race.start, race.circuitId, hasExplicitTime: race.hasExplicitTime)}\n'
                      '北京时间 ${beijingTimeLabel(race.start, hasExplicitTime: race.hasExplicitTime)}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: scheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
              if (!featured) ...[
                const SizedBox(width: 8),
                StatusPill(label, color: color),
              ],
              const SizedBox(width: 4),
              const Icon(Icons.chevron_right_rounded),
            ],
          ),
        ),
      ),
    );
  }
}
