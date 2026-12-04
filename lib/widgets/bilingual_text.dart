import 'package:material_ui/material_ui.dart';

/// English primary text with a restrained, smaller reviewed Chinese subtitle.
class BilingualText extends StatelessWidget {
  const BilingualText({
    super.key,
    required this.english,
    required this.chinese,
    this.style,
    this.chineseStyle,
    this.maxLines,
  });

  final String english;
  final String chinese;
  final TextStyle? style;
  final TextStyle? chineseStyle;
  final int? maxLines;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          english,
          style: style,
          maxLines: maxLines,
          overflow: maxLines == null ? null : TextOverflow.ellipsis,
        ),
        if (chinese.isNotEmpty && chinese != english) ...[
          const SizedBox(height: 2),
          Text(
            chinese,
            style:
                chineseStyle ??
                theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  height: 1.2,
                ),
          ),
        ],
      ],
    );
  }
}
