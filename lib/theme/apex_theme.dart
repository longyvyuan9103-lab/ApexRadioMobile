import 'package:material_ui/material_ui.dart';

abstract final class ApexColors {
  static const background = Color(0xFF0E1114);
  static const surfaceLow = Color(0xFF14171B);
  static const surface = Color(0xFF171A1F);
  static const surfaceHigh = Color(0xFF1F242A);
  static const surfaceHighest = Color(0xFF262B31);
  static const primary = Color(0xFFE10600);
  static const onPrimary = Color(0xFFFFFFFF);
  static const secondary = Color(0xFFFFB020);
  static const onSecondary = Color(0xFF240B02);
  static const textPrimary = Color(0xFFF2F5F8);
  static const textSecondary = Color(0xFFB7C2CC);
  static const textTertiary = Color(0xFF87939E);
  static const outline = Color(0xFF2C323A);
  static const success = Color(0xFF3DDC97);
  static const warning = Color(0xFFF4B860);
  static const danger = Color(0xFFFF647C);
  static const info = Color(0xFF5EB8FF);
}

@immutable
class ApexSemanticColors extends ThemeExtension<ApexSemanticColors> {
  const ApexSemanticColors({
    this.success = ApexColors.success,
    this.warning = ApexColors.warning,
    this.info = ApexColors.info,
    this.muted = ApexColors.textTertiary,
  });

  final Color success;
  final Color warning;
  final Color info;
  final Color muted;

  @override
  ApexSemanticColors copyWith({
    Color? success,
    Color? warning,
    Color? info,
    Color? muted,
  }) {
    return ApexSemanticColors(
      success: success ?? this.success,
      warning: warning ?? this.warning,
      info: info ?? this.info,
      muted: muted ?? this.muted,
    );
  }

  @override
  ApexSemanticColors lerp(ApexSemanticColors? other, double t) {
    if (other == null) return this;
    return ApexSemanticColors(
      success: Color.lerp(success, other.success, t)!,
      warning: Color.lerp(warning, other.warning, t)!,
      info: Color.lerp(info, other.info, t)!,
      muted: Color.lerp(muted, other.muted, t)!,
    );
  }
}

extension ApexThemeContext on BuildContext {
  ApexSemanticColors get apexSemanticColors =>
      Theme.of(this).extension<ApexSemanticColors>() ??
      const ApexSemanticColors();
}

ThemeData buildApexTheme() {
  final scheme =
      ColorScheme.fromSeed(
        seedColor: ApexColors.primary,
        brightness: Brightness.dark,
        surface: ApexColors.surface,
      ).copyWith(
        primary: ApexColors.primary,
        onPrimary: ApexColors.onPrimary,
        primaryContainer: const Color(0xFF3A0D0A),
        onPrimaryContainer: const Color(0xFFFFD9D4),
        secondary: ApexColors.secondary,
        onSecondary: ApexColors.onSecondary,
        secondaryContainer: const Color(0xFF3D2E0A),
        onSecondaryContainer: const Color(0xFFFFE6BF),
        tertiary: ApexColors.info,
        onTertiary: const Color(0xFF031321),
        surface: ApexColors.surface,
        surfaceContainerLowest: ApexColors.background,
        surfaceContainerLow: ApexColors.surfaceLow,
        surfaceContainer: ApexColors.surface,
        surfaceContainerHigh: ApexColors.surfaceHigh,
        surfaceContainerHighest: ApexColors.surfaceHighest,
        onSurface: ApexColors.textPrimary,
        onSurfaceVariant: ApexColors.textSecondary,
        outline: ApexColors.outline,
        outlineVariant: ApexColors.outline,
        error: ApexColors.danger,
        onError: const Color(0xFF1A0307),
        errorContainer: const Color(0xFF3B1119),
        onErrorContainer: const Color(0xFFFFD9DF),
        surfaceTint: Colors.transparent,
      );

  final base = ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    colorScheme: scheme,
    scaffoldBackgroundColor: Colors.transparent,
  );
  final textTheme = base.textTheme.copyWith(
    headlineSmall: base.textTheme.headlineSmall?.copyWith(
      color: ApexColors.textPrimary,
      fontSize: 22,
      height: 1.23,
      fontWeight: FontWeight.w800,
      letterSpacing: -0.3,
    ),
    titleLarge: base.textTheme.titleLarge?.copyWith(
      color: ApexColors.textPrimary,
      fontSize: 18,
      height: 1.33,
      fontWeight: FontWeight.w800,
    ),
    titleMedium: base.textTheme.titleMedium?.copyWith(
      color: ApexColors.textPrimary,
      fontSize: 15,
      height: 1.4,
      fontWeight: FontWeight.w700,
    ),
    bodyLarge: base.textTheme.bodyLarge?.copyWith(
      color: ApexColors.textPrimary,
      fontSize: 16,
      height: 1.68,
    ),
    bodyMedium: base.textTheme.bodyMedium?.copyWith(
      color: ApexColors.textPrimary,
      fontSize: 14,
      height: 1.55,
    ),
    bodySmall: base.textTheme.bodySmall?.copyWith(
      color: ApexColors.textSecondary,
      fontSize: 12,
      height: 1.45,
    ),
    labelLarge: base.textTheme.labelLarge?.copyWith(
      color: ApexColors.textPrimary,
      fontSize: 13,
      fontWeight: FontWeight.w700,
    ),
    labelSmall: base.textTheme.labelSmall?.copyWith(
      color: ApexColors.textSecondary,
      fontSize: 11,
      fontWeight: FontWeight.w700,
      letterSpacing: 0.3,
    ),
  );

  final roundedShape = RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(10),
  );
  return base.copyWith(
    textTheme: textTheme,
    appBarTheme: const AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: ApexColors.textPrimary,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      toolbarHeight: 48,
      titleTextStyle: TextStyle(
        color: ApexColors.textPrimary,
        fontSize: 18,
        fontWeight: FontWeight.w700,
      ),
    ),
    cardTheme: CardThemeData(
      color: ApexColors.surface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: ApexColors.outline),
      ),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: ApexColors.surfaceLow,
      surfaceTintColor: Colors.transparent,
      indicatorColor: ApexColors.primary.withAlpha(48),
      height: 72,
      labelTextStyle: WidgetStateProperty.resolveWith((states) {
        final selected = states.contains(WidgetState.selected);
        return TextStyle(
          color: selected ? ApexColors.primary : ApexColors.textSecondary,
          fontSize: 12,
          fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
        );
      }),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(48, 48),
        backgroundColor: ApexColors.primary,
        foregroundColor: ApexColors.onPrimary,
        disabledBackgroundColor: ApexColors.surfaceHighest,
        disabledForegroundColor: ApexColors.textTertiary,
        shape: roundedShape,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(48, 48),
        foregroundColor: ApexColors.primary,
        side: const BorderSide(color: ApexColors.outline),
        shape: roundedShape,
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
        foregroundColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? ApexColors.primary
              : ApexColors.textSecondary;
        }),
        backgroundColor: WidgetStateProperty.resolveWith((states) {
          return states.contains(WidgetState.selected)
              ? ApexColors.primary.withAlpha(32)
              : ApexColors.surfaceLow;
        }),
        side: const WidgetStatePropertyAll(
          BorderSide(color: ApexColors.outline),
        ),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
        textStyle: const WidgetStatePropertyAll(
          TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        foregroundColor: ApexColors.primary,
        minimumSize: const Size(48, 48),
        shape: roundedShape,
      ),
    ),
    dividerTheme: const DividerThemeData(
      color: ApexColors.outline,
      thickness: 1,
      space: 1,
    ),
    extensions: const [ApexSemanticColors()],
  );
}
