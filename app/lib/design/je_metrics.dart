import 'package:material_ui/material_ui.dart';

/// Uniform design-space scaling for the 360 dp master canvas.
///
/// The predecessor rendered one fixed 360 dp canvas and disabled text scaling.
/// The successor keeps 360 dp as the design reference but scales every token by
/// the same factor, so proportions stay identical from a 320 dp phone to a
/// 430 dp phone while the layout still uses the width it is given.
///
/// One factor for everything is deliberate: scaling containers but not type
/// changes the type-to-box ratio, and the screen stops looking like the same
/// design. Above [maxScale] the design stops growing and the content column is
/// centred instead, so tablets do not get oversized controls.
class JeMetrics extends InheritedWidget {
  const JeMetrics({
    super.key,
    required this.scale,
    required this.width,
    required super.child,
  });

  const JeMetrics.fallback({super.key})
    : scale = 1,
      width = referenceWidth,
      super(child: const SizedBox.shrink());

  /// Width of the established design canvas, in dp.
  static const double referenceWidth = 360;

  /// Largest factor applied to a phone-width canvas.
  static const double maxScale = 1.16;

  final double scale;
  final double width;

  /// Scales a geometry token: rows, frames, paddings, radii, icon sizes.
  double dp(double base) => base * scale;

  /// Scales a typographic size. Uses the same factor as [dp] on purpose.
  double font(double base) => base * scale;

  static JeMetrics of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<JeMetrics>() ??
      const JeMetrics.fallback();

  static double scaleFor(double width) =>
      (width / referenceWidth).clamp(1.0, maxScale);

  @override
  bool updateShouldNotify(JeMetrics oldWidget) =>
      oldWidget.scale != scale || oldWidget.width != width;
}

/// Derives [JeMetrics] from the width the widget is actually given.
class JeMetricsScope extends StatelessWidget {
  const JeMetricsScope({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return JeMetrics(
          scale: JeMetrics.scaleFor(width),
          width: width,
          child: child,
        );
      },
    );
  }
}
