import 'dart:math' as math;

import 'package:flutter/material.dart';

import 'jex_design_tokens.dart';

/// Static Phosphor action glyph used for navigation, settings and commands.
///
/// Data-driven device/status indicators use JexAnimatedIcon. Action glyphs remain
/// static so the App never animates a control merely to make it look interactive.
class JexAnimatedGlyph extends StatelessWidget {
  final IconData icon;
  final Color color;
  final double size;

  const JexAnimatedGlyph({
    super.key,
    required this.icon,
    required this.color,
    this.size = 24,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Icon(icon, size: size, color: color),
    );
  }
}

enum JexHandcraftedGlyphKind { settings, information, lock }

/// Static action glyphs drawn with Flutter Canvas; no icon font or image template.
class JexHandcraftedGlyph extends StatelessWidget {
  const JexHandcraftedGlyph({
    super.key,
    required this.kind,
    required this.color,
    this.size = 24,
  });

  final JexHandcraftedGlyphKind kind;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: CustomPaint(
        size: Size.square(size),
        painter: _JexHandcraftedGlyphPainter(kind: kind, color: color),
      ),
    );
  }
}

class _JexHandcraftedGlyphPainter extends CustomPainter {
  const _JexHandcraftedGlyphPainter({required this.kind, required this.color});

  final JexHandcraftedGlyphKind kind;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final side = math.min(size.width, size.height).toDouble();
    if (!side.isFinite || side <= 0) return;
    canvas.save();
    canvas.translate((size.width - side) / 2, (size.height - side) / 2);
    final u = side / 24;
    final center = Offset(u * 12, u * 12);
    switch (kind) {
      case JexHandcraftedGlyphKind.settings:
        _paintSettings(canvas, u, center);
        break;
      case JexHandcraftedGlyphKind.information:
        _paintInformation(canvas, u, center);
        break;
      case JexHandcraftedGlyphKind.lock:
        _paintLock(canvas, u);
        break;
    }
    canvas.restore();
  }

  void _paintSettings(Canvas canvas, double u, Offset center) {
    // Eight square-cut teeth and a machined bearing, generated as a custom path.
    final points = <Offset>[];
    const radii = <double>[7.35, 7.35, 9.25, 9.25];
    for (var index = 0; index < 32; index++) {
      final angle = -math.pi / 2 + index * math.pi * 2 / 32;
      final radius = radii[index % 4] * u;
      points.add(
        Offset(
          center.dx + math.cos(angle) * radius,
          center.dy + math.sin(angle) * radius,
        ),
      );
    }
    final gear = Path()..addPolygon(points, true);
    canvas.drawPath(
      gear.shift(Offset(u * .18, u * .25)),
      Paint()..color = const Color(0xFF05090F).withValues(alpha: .24),
    );
    final bounds = Rect.fromCircle(center: center, radius: u * 9.25);
    canvas.drawPath(
      gear,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            Color.lerp(color, Colors.white, .26)!,
            color,
            Color.lerp(color, const Color(0xFF111827), .24)!,
          ],
        ).createShader(bounds)
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );
    canvas.drawPath(
      gear,
      Paint()
        ..color = Color.lerp(color, Colors.white, .58)!.withValues(alpha: .82)
        ..style = PaintingStyle.stroke
        ..strokeWidth = u * .72
        ..strokeJoin = StrokeJoin.round
        ..isAntiAlias = true,
    );
    canvas.drawCircle(
      center,
      u * 4.65,
      Paint()..color = const Color(0xFF101923).withValues(alpha: .96),
    );
    canvas.drawCircle(
      center,
      u * 4.65,
      Paint()
        ..color = Color.lerp(color, Colors.white, .34)!.withValues(alpha: .78)
        ..style = PaintingStyle.stroke
        ..strokeWidth = u * .72
        ..isAntiAlias = true,
    );
    canvas.drawCircle(
      center,
      u * 2.15,
      Paint()..color = color.withValues(alpha: .96),
    );
    canvas.drawCircle(
      Offset(center.dx - u * .62, center.dy - u * .76),
      u * .72,
      Paint()..color = Colors.white.withValues(alpha: .62),
    );
  }

  void _paintInformation(Canvas canvas, double u, Offset center) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = u * 1.75
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;
    canvas.drawCircle(center, u * 9.1, stroke);
    canvas.drawCircle(
      Offset(center.dx, u * 7.2),
      u * .95,
      Paint()..color = color,
    );
    canvas.drawLine(
      Offset(center.dx, u * 10.2),
      Offset(center.dx, u * 16.8),
      stroke,
    );
  }

  void _paintLock(Canvas canvas, double u) {
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = u * 1.75
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    final shackle = Path()
      ..moveTo(u * 7.3, u * 10.3)
      ..lineTo(u * 7.3, u * 7.7)
      ..cubicTo(u * 7.3, u * 1.9, u * 16.7, u * 1.9, u * 16.7, u * 7.7)
      ..lineTo(u * 16.7, u * 10.3);
    canvas.drawPath(shackle, stroke);
    final body = RRect.fromRectAndRadius(
      Rect.fromLTRB(u * 4.0, u * 9.2, u * 20.0, u * 21.0),
      Radius.circular(u * 2.0),
    );
    canvas.drawRRect(body, Paint()..color = color.withValues(alpha: .13));
    canvas.drawRRect(body, stroke);
    canvas.drawCircle(
      Offset(u * 12, u * 14.0),
      u * 1.15,
      Paint()..color = color,
    );
    canvas.drawLine(Offset(u * 12, u * 15.1), Offset(u * 12, u * 17.1), stroke);
  }

  @override
  bool shouldRepaint(covariant _JexHandcraftedGlyphPainter oldDelegate) {
    return kind != oldDelegate.kind || color != oldDelegate.color;
  }
}

/// One shared surface for the JEX Signal status-icon family.
///
/// The glyph carries the semantic accent; the frame remains a quiet, neutral
/// surface with a restrained accent edge. Geometry scales proportionally so the
/// 38 dp Home tile and 42 dp control-row tile share the same visual language.
///
/// Light mode resolves the accent to 3:1 against the tile surface before the glyph,
/// the wash and the frame edge are drawn, because the same accent reaches only
/// ~1.1-1.9:1 as raw colour on a near-white tile. Dark mode keeps the raw accent.
class JexStatusIconTile extends StatelessWidget {
  const JexStatusIconTile({
    super.key,
    required this.accent,
    required this.lightTheme,
    required this.child,
    this.size = 38,
  });

  final Color accent;
  final bool lightTheme;
  final Widget child;
  final double size;

  static const Color lightSurfaceBase = Color(0xFFF3F6FA);
  static const Color darkSurfaceBase = Color(0xFF161E2A);
  static const double lightWashAlpha = .045;
  static const double darkWashAlpha = .075;
  /// Contract floor for a rendered glyph (WCAG 2.1 SC 1.4.11 non-text contrast).
  static const double minimumGlyphContrast = 3.0;

  /// Resolution target: glyphs are antialiased and carry 18-42% white overlays, so
  /// the accent is resolved slightly above the contract to keep the rendered ink
  /// at or above [minimumGlyphContrast].
  static const double glyphContrastMargin = .25;

  static Color baseSurface(bool lightTheme) =>
      lightTheme ? lightSurfaceBase : darkSurfaceBase;

  /// Tile surface behind the glyph: a restrained wash of the accent.
  static Color surfaceFor({required Color accent, required bool lightTheme}) =>
      Color.alphaBlend(
        accent.withValues(
          alpha: lightTheme ? lightWashAlpha : darkWashAlpha,
        ),
        baseSurface(lightTheme),
      );

  /// Accent used by the glyph, the wash and the frame edge.
  ///
  /// Light mode darkens the accent until the glyph reaches 3:1 against the tile
  /// surface; dark mode returns the accent unchanged.
  static Color resolvedAccent({
    required Color accent,
    required bool lightTheme,
  }) => lightTheme
      ? jexContrastSafeColor(
          accent,
          background: surfaceFor(accent: accent, lightTheme: true),
          minimumContrast: minimumGlyphContrast + glyphContrastMargin,
        )
      : accent.withValues(alpha: 1.0);

  /// Frame edge. Light mode holds the same 3:1 boundary contrast as the glyph.
  static Color borderFor({required Color accent, required bool lightTheme}) =>
      lightTheme
      ? jexContrastSafeColor(
          accent,
          background: surfaceFor(accent: accent, lightTheme: true),
          minimumContrast: minimumGlyphContrast,
        )
      : accent.withValues(alpha: .34);

  @override
  Widget build(BuildContext context) {
    final baseSurface = JexStatusIconTile.baseSurface(lightTheme);
    final background = JexStatusIconTile.surfaceFor(
      accent: accent,
      lightTheme: lightTheme,
    );
    final highlight = Color.alphaBlend(
      accent.withValues(alpha: lightTheme ? .018 : .032),
      baseSurface,
    );
    final borderColor = JexStatusIconTile.borderFor(
      accent: accent,
      lightTheme: lightTheme,
    );
    return AnimatedContainer(
      width: size,
      height: size,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[highlight, background],
        ),
        borderRadius: BorderRadius.circular(size * .28),
        border: Border.all(color: borderColor, width: 1.0),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: const Color(0xFF07111D)
                .withValues(alpha: lightTheme ? .055 : .24),
            blurRadius: size * .13,
            offset: Offset(0, size * .045),
          ),
        ],
      ),
      child: Center(child: child),
    );
  }
}
