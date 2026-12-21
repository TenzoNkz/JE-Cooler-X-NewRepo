import 'package:material_ui/material_ui.dart';

import '../data/storage/settings_repository.dart';
import 'je_tokens.dart';

/// Builds the successor theme from the established JE palette and tokens.
ThemeData buildJeTheme(JeAppearance appearance) {
  final palette = JePalette.of(appearance);
  final scheme = (palette.isDark ? ColorScheme.dark : ColorScheme.light)(
    primary: palette.primary,
    onPrimary: palette.onPrimary,
    secondary: palette.primary,
    onSecondary: palette.onPrimary,
    surface: palette.surface,
    onSurface: palette.foreground,
    onSurfaceVariant: palette.muted,
    surfaceContainerHighest: palette.raised,
    outline: palette.outline,
    outlineVariant: palette.outline,
    error: palette.error,
    onError: Colors.white,
  );

  return ThemeData(
    useMaterial3: true,
    brightness: palette.isDark ? Brightness.dark : Brightness.light,
    scaffoldBackgroundColor: palette.canvas,
    canvasColor: palette.canvas,
    cardColor: palette.surface,
    primaryColor: palette.primary,
    dividerColor: palette.divider,
    colorScheme: scheme,
    fontFamily: JeTypography.family,
    visualDensity: VisualDensity.standard,
    splashFactory: InkSparkle.splashFactory,
    appBarTheme: AppBarTheme(
      backgroundColor: palette.surface,
      foregroundColor: palette.foreground,
      elevation: 0,
      centerTitle: false,
      surfaceTintColor: Colors.transparent,
      titleTextStyle: TextStyle(
        color: palette.foreground,
        fontSize: JeTypography.appBarTitle,
        fontWeight: FontWeight.w900,
        fontFamily: JeTypography.family,
      ),
      iconTheme: IconThemeData(color: palette.foreground),
    ),
    cardTheme: CardThemeData(
      color: palette.surface,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(JeRadius.card),
        side: BorderSide(color: palette.outline),
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: palette.raised,
      labelStyle: TextStyle(color: palette.muted),
      hintStyle: TextStyle(color: palette.muted),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(JeRadius.input),
        borderSide: BorderSide(color: palette.outline),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(JeRadius.input),
        borderSide: BorderSide(color: palette.outline),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(JeRadius.input),
        borderSide: BorderSide(color: palette.primary, width: 1.6),
      ),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: palette.primary,
      inactiveTrackColor: palette.raised,
      thumbColor: palette.primary,
      overlayColor: palette.primary.withValues(alpha: 0.16),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? palette.onPrimary : palette.muted,
      ),
      trackColor: WidgetStateProperty.resolveWith(
        (states) => states.contains(WidgetState.selected) ? palette.primary : palette.raised,
      ),
    ),
    textTheme: Typography.material2021(platform: TargetPlatform.android)
        .white
        .apply(bodyColor: palette.foreground, displayColor: palette.foreground)
        .copyWith(
          titleLarge: TextStyle(
            fontSize: JeTypography.sectionTitle,
            fontWeight: FontWeight.w800,
            color: palette.foreground,
            fontFamily: JeTypography.family,
          ),
          bodyMedium: TextStyle(
            fontSize: JeTypography.switchLabel,
            color: palette.foreground,
            fontFamily: JeTypography.family,
          ),
          labelSmall: TextStyle(
            fontSize: JeTypography.metricLabel,
            color: palette.muted,
            fontFamily: JeTypography.family,
          ),
        ),
  );
}
