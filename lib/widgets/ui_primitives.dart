import 'package:material_ui/material_ui.dart';

import '../theme/apex_spacing.dart';
import '../theme/apex_theme.dart';

class DemoBadge extends StatelessWidget {
  const DemoBadge({super.key});

  @override
  Widget build(BuildContext context) {
    final semantic = context.apexSemanticColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: ApexSpacing.gap10, vertical: ApexSpacing.gap6),
      decoration: BoxDecoration(
        color: semantic.warning.withAlpha(24),
        border: Border.all(color: semantic.warning.withAlpha(110)),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '本地演示',
        style: Theme.of(context).textTheme.labelSmall
            ?.copyWith(color: semantic.warning, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader(this.title, {super.key, this.action});

  final String title;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      children: [
        Container(
          width: 3,
          height: 20,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(2)),
          child: Column(
            children: [
              Expanded(child: ColoredBox(color: scheme.primary)),
              const SizedBox(height: 4),
              SizedBox(height: 4, child: ColoredBox(color: scheme.secondary)),
            ],
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleLarge
                ?.copyWith(fontWeight: FontWeight.w800),
          ),
        ),
        ?action,
      ],
    );
  }
}

class ContentSurface extends StatelessWidget {
  const ContentSurface({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 920),
        child: child,
      ),
    );
  }
}

class StatusPill extends StatelessWidget {
  const StatusPill(this.label, {super.key, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: ApexSpacing.gap9, vertical: ApexSpacing.gap5),
      decoration: BoxDecoration(
        color: color.withAlpha(24),
        border: Border.all(color: color.withAlpha(95)),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
          backgroundColor: Colors.transparent,
        ),
      ),
    );
  }
}
