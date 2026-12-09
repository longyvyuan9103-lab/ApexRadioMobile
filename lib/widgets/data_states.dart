import 'package:material_ui/material_ui.dart';

import '../theme/apex_spacing.dart';
import '../theme/apex_theme.dart';

enum DataStateTone { neutral, info, success, warning, danger }

Color _stateColor(BuildContext context, DataStateTone tone) {
  final scheme = Theme.of(context).colorScheme;
  final semantic = context.apexSemanticColors;
  return switch (tone) {
    DataStateTone.info => scheme.primary,
    DataStateTone.success => semantic.success,
    DataStateTone.warning => semantic.warning,
    DataStateTone.danger => scheme.error,
    DataStateTone.neutral => scheme.onSurfaceVariant,
  };
}

class DataStatePanel extends StatelessWidget {
  const DataStatePanel({
    super.key,
    required this.title,
    required this.message,
    required this.icon,
    this.tone = DataStateTone.neutral,
    this.actionLabel,
    this.onAction,
    this.actionKey,
  });

  final String title;
  final String message;
  final IconData icon;
  final DataStateTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Key? actionKey;

  @override
  Widget build(BuildContext context) {
    final color = _stateColor(context, tone);
    return Card(
      color: Theme.of(context).colorScheme.surfaceContainer,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: color.withAlpha(90)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(ApexSpacing.gap20),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.withAlpha(20),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 5),
                  Text(
                    message,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),
                  if (actionLabel != null && onAction != null) ...[
                    const SizedBox(height: 10),
                    TextButton.icon(
                      key: actionKey,
                      onPressed: onAction,
                      icon: const Icon(Icons.refresh_rounded, size: 18),
                      label: Text(actionLabel!),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class DataStateBanner extends StatelessWidget {
  const DataStateBanner({
    super.key,
    required this.title,
    required this.message,
    required this.icon,
    this.tone = DataStateTone.warning,
    this.actionLabel,
    this.onAction,
    this.actionKey,
  });

  final String title;
  final String message;
  final IconData icon;
  final DataStateTone tone;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Key? actionKey;

  @override
  Widget build(BuildContext context) {
    final color = _stateColor(context, tone);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(ApexSpacing.gap12, ApexSpacing.gap10, ApexSpacing.gap8, ApexSpacing.gap10),
      decoration: BoxDecoration(
        color: color.withAlpha(16),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: color.withAlpha(80)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: Theme.of(context).textTheme.bodySmall
                      ?.copyWith(color: color, fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 2),
                Text(
                  message,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          if (actionLabel != null && onAction != null)
            TextButton(
              key: actionKey,
              onPressed: onAction,
              child: Text(actionLabel!),
            ),
        ],
      ),
    );
  }
}

class DataLoadingPanel extends StatelessWidget {
  const DataLoadingPanel({super.key, this.label = '正在加载数据'});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(ApexSpacing.gap32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const CircularProgressIndicator(),
            const SizedBox(height: 18),
            Text(label),
          ],
        ),
      ),
    );
  }
}

class DataErrorPanel extends StatelessWidget {
  const DataErrorPanel({
    super.key,
    required this.message,
    required this.onRetry,
  });

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(ApexSpacing.gap28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.cloud_off_rounded, size: 46, color: scheme.primary),
            const SizedBox(height: 16),
            Text(
              '暂时无法获取赛事数据',
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            Text(
              message,
              style: TextStyle(color: scheme.onSurfaceVariant, height: 1.5),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              key: const Key('schedule-retry'),
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('重新加载'),
            ),
          ],
        ),
      ),
    );
  }
}
