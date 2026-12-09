import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../data/race_header_images.dart';
import '../domain/race.dart';
import '../domain/weekend_schedule.dart';
import '../theme/apex_spacing.dart';
import '../theme/apex_theme.dart';
import 'countdown_clock.dart';
import 'network_media.dart';
import 'race_display.dart';

/// The countdown to the start of a race weekend.
///
/// The panel is a clock and not a guess: it counts to the moment the source
/// publishes for the race, and it is only shown when such a moment is
/// known. A race without a published moment leaves the space empty instead
/// of showing a made-up date.
///
/// The card is as tall as the numbers inside it. The photo is the
/// background of the numbers and not a reason to leave empty space below
/// them, so the card never looks thin.
class RaceCountdownCard extends StatefulWidget {
  const RaceCountdownCard({super.key, required this.race, this.now});

  final Race race;

  /// The clock of the panel. It is injected so a test is deterministic.
  final DateTime Function()? now;

  @override
  State<RaceCountdownCard> createState() => _RaceCountdownCardState();
}

class _RaceCountdownCardState extends State<RaceCountdownCard> {
  late DateTime _now;
  Timer? _ticker;

  @override
  void initState() {
    super.initState();
    _now = _currentTime();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _now = _currentTime());
    });
  }

  DateTime _currentTime() => (widget.now ?? DateTime.now)().toUtc();

  @override
  void didUpdateWidget(covariant RaceCountdownCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.race.start != widget.race.start ||
        oldWidget.race.weekendStart != widget.race.weekendStart) {
      _now = _currentTime();
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final race = widget.race;
    final target = race.start ?? race.weekendStart;
    if (target == null) return const SizedBox.shrink();
    final remaining = target.toUtc().difference(_now);
    final parts = CountdownParts.from(
      remaining.isNegative ? Duration.zero : remaining,
    );
    final scheme = Theme.of(context).colorScheme;
    final accent = remaining.isNegative ? scheme.tertiary : scheme.secondary;
    final photo = raceHeaderImage(race.circuitId);
    final weekend = race.weekendText;
    final subtitle = [
      if (race.season.isNotEmpty) '${race.season} 赛季',
      '第 ${race.round} 站',
      if (weekend != null && weekend.isNotEmpty) weekend,
    ].join(' · ');
    return ClipRRect(
      key: const Key('race-countdown'),
      borderRadius: BorderRadius.circular(16),
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border.all(color: accent.withAlpha(105)),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Stack(
          // The stack is as tall as the content, so the photo is cropped
          // to the numbers and leaves no empty space below them.
          fit: StackFit.loose,
          children: [
            Positioned.fill(
              child: NetworkMedia(
                key: const Key('race-countdown-photo'),
                url: photo,
                fallbackIcon: Icons.sports_motorsports_rounded,
                fit: BoxFit.cover,
                maxCacheWidth: 1600,
              ),
            ),
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      ApexColors.background.withAlpha(220),
                      ApexColors.background.withAlpha(145),
                      ApexColors.background.withAlpha(202),
                    ],
                    stops: const [0, 0.48, 1],
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(ApexSpacing.gap12, ApexSpacing.gap4, ApexSpacing.gap12, ApexSpacing.gap2),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        remaining.isNegative
                            ? Icons.sports_motorsports_rounded
                            : Icons.timer_outlined,
                        color: accent,
                        size: 14,
                      ),
                      const SizedBox(width: 5),
                      Expanded(
                        child: Text(
                          remaining.isNegative
                              ? '${raceDisplayName(race)} 已经开赛'
                              : '距 ${raceDisplayName(race)} 还有',
                          key: const Key('race-countdown-title'),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: Theme.of(context).textTheme.labelLarge
                              ?.copyWith(fontWeight: FontWeight.w800),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 2),
                  Semantics(
                    key: const Key('race-countdown-value'),
                    label: remaining.isNegative
                        ? '比赛已开始'
                        : '剩余 ${formatCountdownClock(remaining)}',
                    // A race that has started has no countdown left, so
                    // the digits are not rendered: a row of zeros would
                    // say the opposite of what the label says.
                    child: remaining.isNegative
                        ? const SizedBox.shrink()
                        : Row(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Expanded(
                                child: CountdownDigit(
                                  value: parts.days,
                                  label: '天',
                                  valueKey: const Key('race-countdown-days'),
                                  compact: true,
                                ),
                              ),
                              CountdownDivider(color: accent, compact: true),
                              Expanded(
                                child: CountdownDigit(
                                  value: parts.hours,
                                  label: '小时',
                                  valueKey: const Key('race-countdown-hours'),
                                  compact: true,
                                ),
                              ),
                              CountdownDivider(color: accent, compact: true),
                              Expanded(
                                child: CountdownDigit(
                                  value: parts.minutes,
                                  label: '分钟',
                                  valueKey: const Key('race-countdown-minutes'),
                                  compact: true,
                                ),
                              ),
                              CountdownDivider(color: accent, compact: true),
                              Expanded(
                                child: CountdownDigit(
                                  value: parts.seconds,
                                  label: '秒',
                                  valueKey: const Key('race-countdown-seconds'),
                                  compact: true,
                                ),
                              ),
                            ],
                          ),
                  ),
                  const SizedBox(height: 1),
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      subtitle,
                      key: const Key('race-countdown-subtitle'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: Colors.white.withAlpha(145),
                        letterSpacing: 0.5,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}