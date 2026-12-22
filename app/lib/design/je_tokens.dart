import 'package:material_ui/material_ui.dart';

import '../data/storage/settings_repository.dart';

/// Geometry and motion carried over from the established JE Flutter dashboard.
///
/// The legacy App scaled one fixed 360-dp canvas and disabled text scaling. The
/// successor keeps these proportions as design intent but applies them through
/// responsive constraints so font scaling and accessibility keep working.
abstract final class JeLayout {
  static const double masterCanvasWidth = 360;
  static const double homeRegionMaxHeight = 420;

  /// Height that fits the 48 dp header, seven 45 dp telemetry rows and the
  /// notification strip without clipping.
  /// predates the two-line notify card.
  static const double homeRegionHeight = 420;
  static const double homeMetricRowHeight = 45;
  static const double homeMetricIconColumnWidth = 45;
  static const double homeMetricIconFrameSize = 42;
  static const double homeMetricIconGlyphSize = 30;
  static const double dashboardSwitchRowIconSize = 42;
  static const double tabPillHeight = 38;
  static const double minimumTouchTarget = 48;
  static const double submenuRowMinHeight = 62;
  static const double submenuToggleWidth = 54;
  static const double submenuToggleHeight = 32;
  static const double contentSurfaceTopRadius = 34;
  static const double wideContentMaxWidth = 420;
}

abstract final class JeSpacing {
  static const double cardVerticalMargin = 4;
  static const double cardPadding = 14;
  static const double sectionTitleHorizontalInset = 4;
  static const double sectionTitleTopInset = 6;
  static const double sectionTitleBottomInset = 5;
  static const double sectionSubtitleGap = 3;
  static const double switchRowHorizontalInset = 12;
  static const double switchRowVerticalInset = 7;
  static const double switchRowIconLabelGap = 12;
  static const double switchRowSubtitleTopGap = 2;
  static const double switchRowStateGap = 8;
  static const double tabStripHorizontalInset = 8;
  static const double tabStripTopGap = 11;
  static const double tabStripHeight = 48;
}

/// Status accents carried over from the established JE dashboard. They colour
/// indicator glyphs only; every status is also stated in text.
abstract final class JeAccents {
  static const Color voltage = Color(0xFF4D8CFF);
  static const Color voltage5 = Color(0xFFFF4D5A);
  static const Color voltage9 = Color(0xFF52E6A2);
  static const Color voltage12 = Color(0xFF4D8CFF);

  /// Rail accent carried over from the predecessor: 5 V red, 9 V green, 12 V
  /// blue. Unknown or disconnected falls back to the lowest manual-rail accent.
  static Color voltageFor(String rail) => switch (rail.trim().toUpperCase()) {
    '5V' => voltage5,
    '9V' => voltage9,
    '12V' => voltage12,
    _ => voltage5,
  };
  static const Color adaptive = Color(0xFFC05BFF);
  static const Color peltier = Color(0xFF18DFFF);
  static const Color fan = Color(0xFF38E3AD);
  static const Color fanSpeed = Color(0xFFFFCD38);
  static const Color led = Color(0xFFFF8A3D);
}

abstract final class JeMotion {
  static const Duration stateTransition = Duration(milliseconds: 210);
  static const Duration reducedMotionTransition = Duration(milliseconds: 90);
}

abstract final class JeRadius {
  static const double card = 19;
  static const double switchRow = 18;
  static const double input = 14;
  static const double compactControl = 11;
  static const double pill = 999;
}

abstract final class JeTypography {
  static const double appBarTitle = 18;
  static const double sectionTitle = 13;
  static const double sectionSubtitle = 11;
  static const double metricValue = 20;
  static const double metricLabel = 10;
  static const double switchLabel = 13;
  static const double switchSubtitle = 10.5;
  static const double tabLabel = 11;
  static const String family = 'Roboto';

  /// Display face for brand headers, section titles and readings. The body face
  /// stays [family]; switching the trial face is this one constant.
  static const String display = 'ChakraPetch';
}

/// Palette and canvas roles for the three established appearance presets.
class JePalette {
  const JePalette({
    required this.canvas,
    required this.homeCanvas,
    required this.surface,
    required this.foreground,
    required this.muted,
    required this.primary,
    required this.onPrimary,
    required this.divider,
    required this.raised,
    required this.outline,
    required this.error,
    required this.contentSurface,
    required this.isDark,
  });

  final Color canvas;
  final Color homeCanvas;
  final Color surface;
  final Color foreground;
  final Color muted;
  final Color primary;
  final Color onPrimary;
  final Color divider;
  final Color raised;
  final Color outline;
  final Color error;
  final Color contentSurface;
  final bool isDark;

  static const JePalette defaultAppearance = JePalette(
    canvas: Color(0xFF0F1013),
    homeCanvas: Color(0xFF111113),
    surface: Color(0xFF191B20),
    foreground: Color(0xFFF4F6FA),
    muted: Color(0xFF979DA8),
    primary: Color(0xFF6A9DFF),
    onPrimary: Color(0xFF07101E),
    divider: Color(0xFF2A2E36),
    raised: Color(0xFF242831),
    outline: Color(0xFF2B3039),
    error: Color(0xFFFF5267),
    contentSurface: Color(0xFF171A20),
    isDark: true,
  );

  static const JePalette dark = JePalette(
    canvas: Color(0xFF0C0E12),
    homeCanvas: Color(0xFF101114),
    surface: Color(0xFF171A20),
    foreground: Color(0xFFF4F6FA),
    muted: Color(0xFF979DA8),
    primary: Color(0xFF6A9DFF),
    onPrimary: Color(0xFF07101E),
    divider: Color(0xFF2A2E36),
    raised: Color(0xFF242831),
    outline: Color(0xFF2B3039),
    error: Color(0xFFFF5267),
    contentSurface: Color(0xFF171A20),
    isDark: true,
  );

  static const JePalette light = JePalette(
    canvas: Color(0xFFEEF0F4),
    homeCanvas: Color(0xFFEEF0F4),
    surface: Color(0xFFFFFFFF),
    foreground: Color(0xFF111318),
    muted: Color(0xFF3F444D),
    primary: Color(0xFF3E72FF),
    onPrimary: Color(0xFFFFFFFF),
    divider: Color(0xFFD7DBE2),
    raised: Color(0xFFE4E7EC),
    outline: Color(0xFFD6DAE1),
    error: Color(0xFFFF5267),
    contentSurface: Color(0xFFFFFFFF),
    isDark: false,
  );

  static JePalette of(JeAppearance appearance) {
    return switch (appearance) {
      JeAppearance.light => light,
      JeAppearance.dark => dark,
      JeAppearance.defaultAppearance => defaultAppearance,
    };
  }
}
