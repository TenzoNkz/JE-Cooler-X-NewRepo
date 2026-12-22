import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../data/storage/settings_repository.dart';
import '../je_metrics.dart';
import '../je_tokens.dart';
import 'je_widgets.dart';

/// Instrument vocabulary for the dashboard.
///
/// The predecessor read as a device because every reading carried a drawn
/// instrument: a battery that fills, a thermometer whose mercury rises, a rail
/// ladder, a fan arc. A flat stock glyph inside a tinted box reads as a generic
/// app instead, so the frame here stays neutral and the colour is carried by
/// the reading, not by the container.
enum JeGlyph { battery, thermometer, bolt, adaptive, peltier, fan, gauge }

/// Neutral 42 dp frame holding a level-aware glyph.
class JeInstrumentFrame extends StatelessWidget {
  const JeInstrumentFrame({
    super.key,
    required this.glyph,
    required this.accent,
    this.level,
    this.warning = false,
    this.active = true,
    this.size = 42,
  });

  final JeGlyph glyph;
  final Color accent;

  /// 0..1 fill for glyphs that carry a magnitude.
  final double? level;
  final bool warning;
  final bool active;
  final double size;

  @override
  Widget build(BuildContext context) {
    final metrics = JeMetrics.of(context);
    final palette = _paletteOf(context);
    final frame = metrics.dp(size);
    final glyphColor = active
        ? (warning ? palette.error : accent)
        : accent.withValues(alpha: .55);

    return ExcludeSemantics(
      child: AnimatedContainer(
        width: frame,
        height: frame,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(metrics.dp(12)),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: palette.isDark
                ? const [Color(0xFF18212E), Color(0xFF10161F)]
                : const [Color(0xFFF7F9FC), Color(0xFFEDF1F7)],
          ),
          border: Border.all(
            color: warning
                ? palette.error.withValues(alpha: .55)
                : (palette.isDark
                      ? const Color(0xFF263041)
                      : const Color(0xFFD5DDE8)),
          ),
        ),
        child: CustomPaint(
          painter: _GlyphPainter(
            glyph: glyph,
            color: glyphColor,
            level: level,
            warning: warning,
          ),
        ),
      ),
    );
  }
}

JePalette _paletteOf(BuildContext context) => JePalette.of(
  Theme.of(context).brightness == Brightness.dark
      ? JeAppearance.defaultAppearance
      : JeAppearance.light,
);

class _GlyphPainter extends CustomPainter {
  _GlyphPainter({
    required this.glyph,
    required this.color,
    required this.level,
    required this.warning,
  });

  final JeGlyph glyph;
  final Color color;
  final double? level;
  final bool warning;

  @override
  void paint(Canvas canvas, Size size) {
    // Inset keeps the glyph off the frame edge; at 42 dp a full-bleed glyph
    // reads as a filled box instead of an instrument.
    final inset = size.width * .17;
    final s = (size.width - inset * 2) / 24;
    canvas.translate(inset, inset);
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.9 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fill = Paint()
      ..color = color.withValues(alpha: .9)
      ..style = PaintingStyle.fill;
    final value = (level ?? 0).clamp(0.0, 1.0);
    final c = Offset(12 * s, 12 * s);

    switch (glyph) {
      case JeGlyph.battery:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(2.6 * s, 7 * s, 19 * s, 17 * s),
            Radius.circular(2.4 * s),
          ),
          stroke,
        );
        canvas.drawLine(
          Offset(21.2 * s, 10.6 * s),
          Offset(21.2 * s, 13.4 * s),
          stroke..strokeWidth = 2.6 * s,
        );
        if (value > 0) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTRB(
                4.4 * s,
                8.8 * s,
                (4.4 + 12.6 * value) * s,
                15.2 * s,
              ),
              Radius.circular(1.4 * s),
            ),
            fill,
          );
        }
      case JeGlyph.thermometer:
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromLTRB(9.4 * s, 3.4 * s, 14.6 * s, 15 * s),
            Radius.circular(2.6 * s),
          ),
          stroke,
        );
        canvas.drawCircle(Offset(12 * s, 17.4 * s), 3.4 * s, stroke);
        if (value > 0) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromLTRB(
                10.6 * s,
                (14.2 - 9.2 * value) * s,
                13.4 * s,
                15 * s,
              ),
              Radius.circular(1.2 * s),
            ),
            fill,
          );
          canvas.drawCircle(Offset(12 * s, 17.4 * s), 2 * s, fill);
        }
      case JeGlyph.bolt:
        canvas.drawPath(
          Path()
            ..moveTo(13.6 * s, 2.6 * s)
            ..lineTo(5.2 * s, 13.4 * s)
            ..lineTo(10.4 * s, 13.4 * s)
            ..lineTo(9.8 * s, 21.4 * s)
            ..lineTo(18.6 * s, 10.2 * s)
            ..lineTo(13.2 * s, 10.2 * s)
            ..close(),
          value >= 0.99 ? fill : stroke,
        );
      case JeGlyph.adaptive:
        canvas.drawPath(
          Path()
            ..moveTo(7 * s, 8.4 * s)
            ..cubicTo(3.4 * s, 8.4 * s, 3.4 * s, 15.6 * s, 7 * s, 15.6 * s)
            ..cubicTo(10.6 * s, 15.6 * s, 13.4 * s, 8.4 * s, 17 * s, 8.4 * s)
            ..cubicTo(20.6 * s, 8.4 * s, 20.6 * s, 15.6 * s, 17 * s, 15.6 * s)
            ..cubicTo(13.4 * s, 15.6 * s, 10.6 * s, 8.4 * s, 7 * s, 8.4 * s),
          stroke,
        );
        if (value > 0.5) {
          canvas.drawCircle(Offset(7 * s, 8.4 * s), 1.5 * s, fill);
          canvas.drawCircle(Offset(17 * s, 15.6 * s), 1.5 * s, fill);
        }
      case JeGlyph.peltier:
        for (var i = 0; i < 3; i++) {
          final angle = i * 1.0472;
          final dx = 9.2 * s * _cos(angle);
          final dy = 9.2 * s * _sin(angle);
          canvas.drawLine(c - Offset(dx, dy), c + Offset(dx, dy), stroke);
        }
        canvas.drawCircle(c, 2.2 * s, value > 0.5 ? fill : stroke);
      case JeGlyph.fan:
        canvas.drawCircle(c, 2.1 * s, stroke);
        for (var i = 0; i < 4; i++) {
          final a = i * 1.5708;
          canvas.drawArc(
            Rect.fromCircle(
              center: c + Offset(4.4 * s * _cos(a), 4.4 * s * _sin(a)),
              radius: 4.2 * s,
            ),
            a - 0.5,
            2.2,
            false,
            stroke,
          );
        }
      case JeGlyph.gauge:
        final hub = Offset(12 * s, 15.4 * s);
        canvas.drawArc(
          Rect.fromCircle(center: hub, radius: 7.4 * s),
          3.1416,
          3.1416,
          false,
          stroke,
        );
        final needle = 3.1416 + 3.1416 * value;
        canvas.drawLine(
          hub,
          hub + Offset(5.6 * s * _cos(needle), 5.6 * s * _sin(needle)),
          stroke..strokeWidth = 2.1 * s,
        );
        canvas.drawCircle(hub, 1.4 * s, fill);
    }
  }

  static double _cos(double a) => math.cos(a);
  static double _sin(double a) => math.sin(a);

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.glyph != glyph ||
      old.color != color ||
      old.level != level ||
      old.warning != warning;
}

/// One telemetry line: instrument frame, label, value and a magnitude indicator.
class JeInstrumentRow extends StatelessWidget {
  const JeInstrumentRow({
    super.key,
    required this.label,
    required this.value,
    required this.accent,
    required this.glyph,
    required this.active,
    this.unit,
    this.level,
    this.warning = false,
    this.trailing,
  });

  final String label;
  final String value;
  final String? unit;
  final Color accent;
  final JeGlyph glyph;
  final bool active;
  final double? level;
  final bool warning;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final metrics = JeMetrics.of(context);
    final palette = _paletteOf(context);
    final valueColor = active
        ? (warning ? palette.error : accent)
        : palette.muted;

    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: metrics.dp(41)),
      child: Row(
        children: [
          JeInstrumentFrame(
            glyph: glyph,
            accent: accent,
            level: level,
            warning: warning,
            active: active,
          ),
          SizedBox(width: metrics.dp(7)),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label.toUpperCase(),
                  maxLines: 1,
                  style: TextStyle(
                    color: palette.muted,
                    fontSize: metrics.font(9),
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.5 * metrics.scale,
                    height: 1.15,
                  ),
                ),
                SizedBox(height: metrics.dp(2)),
                Text.rich(
                  TextSpan(
                    text: value,
                    children: [
                      if (unit != null)
                        TextSpan(
                          text: ' $unit',
                          style: TextStyle(
                            fontSize: metrics.font(10),
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.3 * metrics.scale,
                          ),
                        ),
                    ],
                  ),
                  maxLines: 1,
                  style: TextStyle(
                    color: valueColor,
                    fontSize: metrics.font(19),
                    fontWeight: FontWeight.w900,
                    height: 1,
                    letterSpacing: -0.3 * metrics.scale,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
              ],
            ),
          ),
          if (trailing != null) ...[
            SizedBox(width: metrics.dp(4)),
            trailing!,
          ],
        ],
      ),
    );
  }
}

/// Segmented magnitude scale: three to five ticks, filled left to right.
class JeScaleBar extends StatelessWidget {
  const JeScaleBar({
    super.key,
    required this.level,
    required this.color,
    this.segments = 3,
    this.width = 24,
    this.warning = false,
  });

  final double level;
  final Color color;
  final int segments;
  final double width;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final metrics = JeMetrics.of(context);
    final palette = _paletteOf(context);
    final filled = (level.clamp(0.0, 1.0) * segments).ceil();
    final tint = warning ? palette.error : color;
    return SizedBox(
      width: metrics.dp(width),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < segments; i++) ...[
            if (i > 0) SizedBox(height: metrics.dp(2.5)),
            Container(
              height: metrics.dp(3.5),
              decoration: BoxDecoration(
                color: i < filled
                    ? tint
                    : (palette.isDark
                          ? const Color(0xFF20293A)
                          : const Color(0xFFDCE3ED)),
                borderRadius: BorderRadius.circular(metrics.dp(1.5)),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Continuous bar with a limit tick, for temperatures measured against a cap.
class JeLimitBar extends StatelessWidget {
  const JeLimitBar({
    super.key,
    required this.level,
    required this.color,
    this.limitFraction = .78,
  });

  final double level;
  final Color color;
  final double limitFraction;

  @override
  Widget build(BuildContext context) {
    final metrics = JeMetrics.of(context);
    final palette = _paletteOf(context);
    final value = level.clamp(0.0, 1.0);
    final track = palette.isDark
        ? const Color(0xFF1A2231)
        : const Color(0xFFDCE3ED);
    return SizedBox(
      width: metrics.dp(34),
      height: metrics.dp(5),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width = constraints.maxWidth;
          return Stack(
            clipBehavior: Clip.none,
            children: [
              Positioned.fill(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: track,
                    borderRadius: BorderRadius.circular(metrics.dp(3)),
                  ),
                ),
              ),
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: width * value,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: color,
                    borderRadius: BorderRadius.circular(metrics.dp(3)),
                  ),
                ),
              ),
              Positioned(
                left: (width * limitFraction - metrics.dp(0.75)).clamp(
                  0.0,
                  width - metrics.dp(1.5),
                ),
                top: metrics.dp(-2),
                bottom: metrics.dp(-2),
                width: metrics.dp(1.5),
                child: ColoredBox(
                  color: palette.foreground.withValues(alpha: .55),
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Arc gauge for a 0..1 magnitude such as fan duty.
class JeArcGauge extends StatelessWidget {
  const JeArcGauge({
    super.key,
    required this.value,
    required this.color,
    this.size = 26,
  });

  final double value;
  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final metrics = JeMetrics.of(context);
    final palette = _paletteOf(context);
    return SizedBox(
      width: metrics.dp(size),
      height: metrics.dp(size),
      child: CustomPaint(
        painter: _ArcGaugePainter(
          value: value.clamp(0.0, 1.0),
          color: color,
          track: palette.isDark
              ? const Color(0xFF20293A)
              : const Color(0xFFDCE3ED),
        ),
      ),
    );
  }
}

class _ArcGaugePainter extends CustomPainter {
  _ArcGaugePainter({
    required this.value,
    required this.color,
    required this.track,
  });

  final double value;
  final Color color;
  final Color track;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final stroke = size.width * .13;
    final base = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    final arcRect = rect.deflate(stroke / 2 + 1);
    canvas.drawArc(arcRect, 2.356, 4.712, false, base..color = track);
    if (value > 0) {
      canvas.drawArc(arcRect, 2.356, 4.712 * value, false, base..color = color);
    }
  }

  @override
  bool shouldRepaint(_ArcGaugePainter old) =>
      old.value != value || old.color != color || old.track != track;
}

/// Small on/off lamp for binary readings.
class JeStateLamp extends StatelessWidget {
  const JeStateLamp({super.key, required this.on, required this.color});

  final bool on;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final metrics = JeMetrics.of(context);
    final palette = _paletteOf(context);
    return Container(
      width: metrics.dp(9),
      height: metrics.dp(9),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: on
            ? color
            : (palette.isDark
                  ? const Color(0xFF242D3C)
                  : const Color(0xFFDCE3ED)),
        boxShadow: on
            ? [BoxShadow(color: color.withValues(alpha: .55), blurRadius: 8)]
            : null,
      ),
    );
  }
}

/// Three-position hardware rail selector.
///
/// Replaces three full-height switch rows with the selector the unit actually
/// has, while keeping the same command path and the same disabled rules.
class JeRailLadder extends StatelessWidget {
  const JeRailLadder({
    super.key,
    required this.rails,
    required this.selected,
    required this.enabled,
    required this.onSelect,
    required this.accentFor,
  });

  final List<String> rails;
  final String selected;
  final bool enabled;
  final void Function(String rail) onSelect;
  final Color Function(String rail) accentFor;

  @override
  Widget build(BuildContext context) {
    final metrics = JeMetrics.of(context);
    final palette = _paletteOf(context);
    return Row(
      children: [
        for (final (index, rail) in rails.indexed) ...[
          if (index > 0) SizedBox(width: metrics.dp(6)),
          Expanded(
            child: _RailCell(
              rail: rail,
              active: rail == selected,
              enabled: enabled,
              accent: accentFor(rail),
              palette: palette,
              onTap: enabled ? () => onSelect(rail) : null,
            ),
          ),
        ],
      ],
    );
  }
}

class _RailCell extends StatelessWidget {
  const _RailCell({
    required this.rail,
    required this.active,
    required this.enabled,
    required this.accent,
    required this.palette,
    required this.onTap,
  });

  final String rail;
  final bool active;
  final bool enabled;
  final Color accent;
  final JePalette palette;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final metrics = JeMetrics.of(context);
    return Semantics(
      button: true,
      selected: active,
      enabled: enabled,
      label: '$rail rail',
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(metrics.dp(9)),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: EdgeInsets.symmetric(
            vertical: metrics.dp(8),
            horizontal: metrics.dp(6),
          ),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(metrics.dp(9)),
            color: active
                ? Color.alphaBlend(
                    accent.withValues(alpha: palette.isDark ? .16 : .12),
                    palette.contentSurface,
                  )
                : (palette.isDark
                      ? const Color(0xFF0F151E)
                      : const Color(0xFFF3F6FA)),
            border: Border.all(
              color: active
                  ? accent.withValues(alpha: .55)
                  : palette.outline.withValues(alpha: .7),
            ),
          ),
          child: Column(
            children: [
              Text(
                rail,
                style: TextStyle(
                  fontSize: metrics.font(13),
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.2 * metrics.scale,
                  color: active
                      ? (palette.isDark ? Colors.white : accent)
                      : palette.muted,
                ),
              ),
              SizedBox(height: metrics.dp(3)),
              Text(
                active ? 'ACTIVE' : 'SELECT',
                style: TextStyle(
                  fontSize: metrics.font(7),
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1.1 * metrics.scale,
                  color: active
                      ? accent
                      : palette.muted.withValues(alpha: .8),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Recent trend with a limit line and a delta, so a temperature reads as a
/// movement instead of a single number.
class JeTrendCard extends StatelessWidget {
  const JeTrendCard({
    super.key,
    required this.values,
    required this.color,
    this.limit,
    this.unit = '°C',
    this.windowLabel = 'LAST 60 S',
  });

  final List<double> values;
  final Color color;
  final double? limit;
  final String unit;
  final String windowLabel;

  @override
  Widget build(BuildContext context) {
    final metrics = JeMetrics.of(context);
    final palette = _paletteOf(context);
    final delta = values.length >= 2 ? values.last - values.first : 0.0;
    final deltaLabel = values.length >= 2
        ? '${delta >= 0 ? '+' : '−'}${delta.abs().toStringAsFixed(1)} $unit'
        : '--';

    return JeCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'TREND',
                  style: TextStyle(
                    fontFamily: JeTypography.display,
                    fontSize: metrics.font(11),
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.6 * metrics.scale,
                    color: palette.foreground,
                  ),
                ),
              ),
              Text(
                windowLabel,
                style: TextStyle(
                  fontSize: metrics.font(8),
                  fontWeight: FontWeight.w900,
                  letterSpacing: 1 * metrics.scale,
                  color: palette.muted,
                ),
              ),
            ],
          ),
          SizedBox(height: metrics.dp(8)),
          if (values.length < 2)
            SizedBox(
              height: metrics.dp(52),
              child: Center(
                child: Text(
                  'Not enough history yet',
                  style: TextStyle(
                    fontSize: metrics.font(10),
                    color: palette.muted,
                  ),
                ),
              ),
            )
          else
            SizedBox(
              height: metrics.dp(52),
              child: CustomPaint(
                painter: _TrendPainter(
                  values: values,
                  color: color,
                  limit: limit,
                  grid: palette.outline.withValues(alpha: .6),
                  limitColor: palette.isDark
                      ? const Color(0xFFFFCD38)
                      : const Color(0xFFB8860B),
                ),
                size: Size.infinite,
              ),
            ),
          SizedBox(height: metrics.dp(6)),
          Row(
            children: [
              Text(
                '0 S',
                style: TextStyle(
                  fontSize: metrics.font(7.5),
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8 * metrics.scale,
                  color: palette.muted,
                ),
              ),
              const Spacer(),
              if (limit != null)
                Text(
                  'LIMIT ${limit!.toStringAsFixed(0)} $unit',
                  style: TextStyle(
                    fontSize: metrics.font(7.5),
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8 * metrics.scale,
                    color: palette.muted,
                  ),
                ),
              const Spacer(),
              Text(
                deltaLabel,
                style: TextStyle(
                  fontSize: metrics.font(11),
                  fontWeight: FontWeight.w900,
                  color: color,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TrendPainter extends CustomPainter {
  _TrendPainter({
    required this.values,
    required this.color,
    required this.limit,
    required this.grid,
    required this.limitColor,
  });

  final List<double> values;
  final Color color;
  final double? limit;
  final Color grid;
  final Color limitColor;

  @override
  void paint(Canvas canvas, Size size) {
    final all = [...values, ?limit];
    final maxValue = all.reduce((a, b) => a > b ? a : b);
    final minValue = all.reduce((a, b) => a < b ? a : b);
    final span = (maxValue - minValue).abs() < 1 ? 1.0 : maxValue - minValue;

    double dy(double v) => size.height - ((v - minValue) / span) * size.height;
    double dx(int i) => size.width * i / (values.length - 1);

    if (limit != null) {
      final paint = Paint()
        ..color = limitColor.withValues(alpha: .8)
        ..strokeWidth = 1;
      _dashed(canvas, Offset(0, dy(limit!)), Offset(size.width, dy(limit!)), paint);
    }

    final path = Path()..moveTo(dx(0), dy(values.first));
    for (var i = 1; i < values.length; i++) {
      path.lineTo(dx(i), dy(values[i]));
    }
    final area = Path.from(path)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      area,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: .34), color.withValues(alpha: 0)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..strokeJoin = StrokeJoin.round,
    );
  }

  void _dashed(Canvas canvas, Offset a, Offset b, Paint paint) {
    const dash = 4.0;
    const gap = 3.0;
    final total = (b - a).distance;
    final dir = (b - a) / total;
    var travelled = 0.0;
    while (travelled < total) {
      final end = (travelled + dash).clamp(0.0, total);
      canvas.drawLine(a + dir * travelled, a + dir * end, paint);
      travelled = end + gap;
    }
  }

  @override
  bool shouldRepaint(_TrendPainter old) =>
      old.values != values || old.color != color || old.limit != limit;
}
