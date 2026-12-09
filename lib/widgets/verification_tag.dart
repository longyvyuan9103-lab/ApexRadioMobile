import 'package:material_ui/material_ui.dart';
import '../theme/apex_spacing.dart';

/// How far the content behind a tag was confirmed.
enum VerificationTone {
  /// Two sources agreed.
  verified,

  /// Only one source reported it.
  unverified,

  /// The sources disagree.
  warning,

  /// The check could not be completed.
  info,
}

/// A small tag that says how far something was confirmed.
///
/// The tag carries a few characters only. The longer explanation stays
/// in the tooltip, so the page keeps its space and the reader can still
/// ask for the details.
class VerificationTag extends StatelessWidget {
  const VerificationTag({
    super.key,
    required this.label,
    this.tone = VerificationTone.unverified,
    this.detail,
    this.tagKey,
  });

  /// The few characters the tag shows.
  final String label;

  /// How far the content was confirmed.
  final VerificationTone tone;

  /// The longer explanation, shown when the reader holds the tag.
  final String? detail;

  /// The key of the tag itself, so a test can find it.
  final Key? tagKey;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = switch (tone) {
      VerificationTone.verified => scheme.primary,
      VerificationTone.unverified => scheme.onSurfaceVariant,
      VerificationTone.warning => scheme.tertiary,
      VerificationTone.info => scheme.onSurfaceVariant,
    };
    final tag = Container(
      key: tagKey,
      padding: const EdgeInsets.symmetric(horizontal: ApexSpacing.gap6, vertical: ApexSpacing.gap2),
      decoration: BoxDecoration(
        color: color.withAlpha(22),
        borderRadius: BorderRadius.circular(4),
        border: Border.all(color: color.withAlpha(70)),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
          color: color,
          fontWeight: FontWeight.w700,
          fontSize: 10,
          height: 1.1,
        ),
      ),
    );
    final message = detail;
    if (message == null || message.isEmpty) return tag;
    return Tooltip(message: message, child: tag);
  }
}

/// A row of the small tags of one card or one header.
class VerificationTags extends StatelessWidget {
  const VerificationTags({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return const SizedBox.shrink();
    return Wrap(spacing: ApexSpacing.gap6, runSpacing: ApexSpacing.gap4, children: children);
  }
}