import 'package:material_ui/material_ui.dart';

import '../core/time_format.dart';
import '../theme/apex_spacing.dart';

/// The parts of a remaining time, as the countdown panels show them.
///
/// A negative duration is shown as zero, because a countdown never runs
/// backwards.
class CountdownParts {
  const CountdownParts({
    required this.days,
    required this.hours,
    required this.minutes,
    required this.seconds,
  });

  factory CountdownParts.from(Duration? duration) {
    final safe = duration ?? Duration.zero;
    return CountdownParts(
      days: safe.inDays,
      hours: safe.inHours.remainder(24),
      minutes: safe.inMinutes.remainder(60),
      seconds: safe.inSeconds.remainder(60),
    );
  }

  final int days;
  final int hours;
  final int minutes;
  final int seconds;
}

/// One number of a countdown, with the unit below it.
class CountdownDigit extends StatelessWidget {
  const CountdownDigit({
    super.key,
    required this.value,
    required this.label,
    required this.valueKey,
    this.compact = false,
  });

  final int value;
  final String label;
  final Key valueKey;

  /// True when the number is shown smaller, so the whole card can be
  /// shorter without losing the countdown.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            formatTwoDigits(value),
            key: valueKey,
            maxLines: 1,
            style: (compact
                    ? theme.textTheme.titleLarge
                    : theme.textTheme.displaySmall)
                ?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w900,
                  height: 1,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
          ),
        ),
        SizedBox(height: compact ? 2 : 4),
        Text(
          label,
          style: (compact
                  ? theme.textTheme.labelSmall
                  : theme.textTheme.labelMedium)
              ?.copyWith(
                color: Colors.white.withAlpha(180),
                fontWeight: FontWeight.w600,
              ),
        ),
      ],
    );
  }
}

/// The thin line between two numbers of a countdown.
class CountdownDivider extends StatelessWidget {
  const CountdownDivider({
    super.key,
    required this.color,
    this.compact = false,
  });

  final Color color;

  /// True when the line is shorter, so it matches the compact numbers.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: compact ? 22 : 48,
      margin: EdgeInsets.symmetric(horizontal: compact ? ApexSpacing.gap3 : ApexSpacing.gap6),
      color: color.withAlpha(90),
    );
  }
}
