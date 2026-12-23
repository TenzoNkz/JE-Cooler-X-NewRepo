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

  /// Corner curvature exponent. 2 is an ellipse, 4 is the continuous-curvature
  /// squircle the frame uses: the arc meets the straight edge without the visible
  /// curvature step a circular corner has at 38 dp.
  static const double cornerExponent = 4;

  /// Luminance the tile gradient carries from the lit corner to the shaded one.
  /// Above 2.5 % so the material is visible; below 4.5 % so the frame never reads
  /// as a colour of its own.
  static const double gradientLuminanceDelta = .028;

  @override
  Widget build(BuildContext context) {
    // The accent arrives already animated by the caller, on the shared dashboard
    // transition that also honours reduced motion. Painting it again here would
    // stack a second spring on top and break the single-timing contract.
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _JexStatusTilePainter(
          accent: accent,
          lightTheme: lightTheme,
          size: size,
        ),
        child: Center(child: child),
      ),
    );
  }
}

/// Paints the status frame: a squircle, a two-layer shadow, a lit gradient, a top
/// hairline and an optically corrected edge.
class _JexStatusTilePainter extends CustomPainter {
  const _JexStatusTilePainter({
    required this.accent,
    required this.lightTheme,
    required this.size,
  });

  final Color accent;
  final bool lightTheme;
  final double size;

  Path _squircle(double inset) {
    final rect = Rect.fromLTWH(inset, inset, size - inset * 2, size - inset * 2);
    return jexSquirclePath(rect, exponent: JexStatusIconTile.cornerExponent);
  }

  @override
  void paint(Canvas canvas, Size canvasSize) {
    final background = JexStatusIconTile.surfaceFor(
      accent: accent,
      lightTheme: lightTheme,
    );
    final lit = Color.alphaBlend(
      Colors.white.withValues(
        alpha: JexStatusIconTile.gradientLuminanceDelta,
      ),
      background,
    );
    final body = _squircle(.75);
    final rect = body.getBounds();

    // Two shadows from one light direction: a tight contact shadow and a wide
    // ambient one, so the frame rests on the surface instead of floating.
    final shadowTint = const Color(0xFF07111D);
    final contact = Path.from(body)
      ..shift(Offset(0, size * .026));
    canvas.drawPath(
      contact,
      Paint()
        ..color = shadowTint.withValues(alpha: lightTheme ? .10 : .22)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, size * .04),
    );
    final ambient = Path.from(body)
      ..shift(Offset(0, size * .105));
    canvas.drawPath(
      ambient,
      Paint()
        ..color = shadowTint.withValues(alpha: lightTheme ? .06 : .18)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, size * .16),
    );

    canvas.drawPath(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[lit, background],
        ).createShader(rect),
    );

    // Top hairline: the lit edge that makes the frame read as a raised surface.
    final hairline = Path()
      ..moveTo(rect.left + rect.width * .18, rect.top + .55)
      ..lineTo(rect.right - rect.width * .18, rect.top + .55);
    canvas.drawPath(
      hairline,
      Paint()
        ..color = Colors.white.withValues(alpha: lightTheme ? .5 : .07)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1
        ..strokeCap = StrokeCap.round,
    );

    final border = JexStatusIconTile.borderFor(
      accent: accent,
      lightTheme: lightTheme,
    );
    // A flat 1 dp edge reads heavier around a corner than along a straight run, so
    // the body edge sits inside a thinner outer rim.
    canvas.drawPath(
      _squircle(.15),
      Paint()
        ..color = border.withValues(alpha: border.a * .45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = .3
        ..isAntiAlias = true,
    );
    canvas.drawPath(
      body,
      Paint()
        ..color = border
        ..style = PaintingStyle.stroke
        ..strokeWidth = .9
        ..isAntiAlias = true,
    );
  }

  @override
  bool shouldRepaint(_JexStatusTilePainter oldDelegate) =>
      oldDelegate.accent != accent ||
      oldDelegate.lightTheme != lightTheme ||
      oldDelegate.size != size;
}

/// Continuous-curvature superellipse through [rect]. Exponent 2 is an ellipse and
/// larger values square the corners off; 4 is the usual squircle.
Path jexSquirclePath(Rect rect, {double exponent = 4, int samples = 96}) {
  final path = Path();
  final a = rect.width / 2;
  final b = rect.height / 2;
  final cx = rect.center.dx;
  final cy = rect.center.dy;
  final power = 2 / exponent;
  for (var i = 0; i <= samples; i++) {
    final angle = 2 * math.pi * i / samples;
    final cos = math.cos(angle);
    final sin = math.sin(angle);
    final x = cx + a * cos.sign * math.pow(cos.abs(), power).toDouble();
    final y = cy + b * sin.sign * math.pow(sin.abs(), power).toDouble();
    if (i == 0) {
      path.moveTo(x, y);
    } else {
      path.lineTo(x, y);
    }
  }
  path.close();
  return path;
}
