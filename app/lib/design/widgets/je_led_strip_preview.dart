import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// The cooler's two LED columns, drawn from the same effect ids the firmware
/// accepts.
///
/// The strip sits on the left and right edge of the real unit, four dots per
/// column, so the preview shows the shape the user will actually see rather
/// than a generic icon. When the firmware reports a phase and cycle the
/// animation anchors to it; otherwise the preview runs its own clock at the
/// same cycle length, and the caller marks the session as not connected.
class JeLedStripPreview extends StatefulWidget {
  const JeLedStripPreview({
    super.key,
    required this.modeId,
    required this.active,
    this.level = 1,
    this.accent = const Color(0xFF4D8CFF),
    this.phaseMs,
    this.cycleMs,
    this.width = 58,
    this.height = 92,
    this.semanticLabel,
  });

  /// Firmware effect id: 1 static, 2 breath, 4 comet, 5 dual chase,
  /// 6 left-right, 7 rainbow.
  final int? modeId;

  /// Whether the firmware reports the strip as lit. An unlit strip stays dark
  /// rather than pretending to run.
  final bool active;

  /// Brightness 0–1 as reported by the firmware.
  final double level;
  final Color accent;
  final int? phaseMs;
  final int? cycleMs;
  final double width;
  final double height;

  /// Spoken description; the strip itself is decoration and carries no reading
  /// a screen reader could otherwise state.
  final String? semanticLabel;

  @override
  State<JeLedStripPreview> createState() => _JeLedStripPreviewState();
}

class _JeLedStripPreviewState extends State<JeLedStripPreview>
    with SingleTickerProviderStateMixin {
  late final AnimationController _clock;
  bool _paused = false;

  int get _modeId => widget.modeId ?? 1;

  /// Effects that hold one brightness, so the preview does not need frames.
  bool get _isSteady => _modeId == 1 || _modeId == 7;

  int get _cycle {
    final reported = widget.cycleMs;
    if (reported != null && reported > 0) return reported;
    return switch (_modeId) {
      2 => 2400,
      4 => 900,
      5 => 1100,
      6 => 1600,
      _ => 2000,
    };
  }

  @override
  void initState() {
    super.initState();
    _clock = AnimationController(
      vsync: this,
      duration: Duration(milliseconds: _cycle),
    );
    _sync();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _paused = MediaQuery.disableAnimationsOf(context);
    _sync();
  }

  @override
  void didUpdateWidget(covariant JeLedStripPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.cycleMs != widget.cycleMs) {
      _clock.duration = Duration(milliseconds: _cycle);
    }
    _sync();
  }

  void _sync() {
    final running = widget.active && !_isSteady && !_paused;
    if (running && !_clock.isAnimating) {
      _clock.repeat();
    } else if (!running && _clock.isAnimating) {
      _clock.stop();
    }
    if (!widget.active) _clock.value = 0;
  }

  @override
  void dispose() {
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final strip = SizedBox(
      width: widget.width,
      height: widget.height,
      child: AnimatedBuilder(
        animation: _clock,
        builder: (context, _) {
          final t = _isSteady ? 0.0 : _clock.value;
          return CustomPaint(
            painter: _JeLedStripPainter(
              modeId: _modeId,
              active: widget.active,
              level: widget.level.clamp(0, 1).toDouble(),
              accent: widget.accent,
              t: t,
              phaseMs: widget.phaseMs,
              cycleMs: _cycle,
              track: scheme.surfaceContainerHighest.withValues(alpha: .70),
              trackEdge: scheme.onSurfaceVariant.withValues(alpha: .16),
            ),
          );
        },
      ),
    );
    final label = widget.semanticLabel;
    if (label == null) return strip;
    return Semantics(label: label, excludeSemantics: true, child: strip);
  }
}

class _JeLedStripPainter extends CustomPainter {
  const _JeLedStripPainter({
    required this.modeId,
    required this.active,
    required this.level,
    required this.accent,
    required this.t,
    required this.phaseMs,
    required this.cycleMs,
    required this.track,
    required this.trackEdge,
  });

  final int modeId;
  final bool active;
  final double level;
  final Color accent;
  final double t;
  final int? phaseMs;
  final int cycleMs;
  final Color track;
  final Color trackEdge;

  /// Strip order left to right is the firmware's index order; the left column
  /// shows 7..4 and the right column 0..3, exactly as the unit is wired.
  static const List<int> _leftIndices = <int>[7, 6, 5, 4];
  static const List<int> _rightIndices = <int>[0, 1, 2, 3];

  @override
  void paint(Canvas canvas, Size size) {
    final columnWidth = math.min(22.0, size.width * .24);
    final gap = (size.width - columnWidth * 2) / 3;
    final radius = math.min(columnWidth * .26, 5.6);
    final rowPitch = radius * 2 + math.max(2.6, radius * .58);
    // The housing is only as tall as the four dots it holds, so the columns
    // keep the proportions of the strip on the unit instead of stretching with
    // whatever height the card allows.
    final housingHeight = math.min(
      size.height,
      rowPitch * 3 + radius * 2 + radius * 2.4,
    );
    final top = (size.height - housingHeight) / 2;
    final leftRect = Rect.fromLTWH(gap, top, columnWidth, housingHeight);
    final rightRect = Rect.fromLTWH(
      size.width - gap - columnWidth,
      top,
      columnWidth,
      housingHeight,
    );

    for (final rect in <Rect>[leftRect, rightRect]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(columnWidth / 2)),
        Paint()..color = track,
      );
      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(columnWidth / 2)),
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1
          ..color = trackEdge,
      );
    }

    final firstY = leftRect.center.dy - rowPitch * 1.5;
    for (var row = 0; row < 4; row++) {
      final cy = firstY + rowPitch * row;
      _dot(canvas, Offset(leftRect.center.dx, cy), radius, _leftIndices[row]);
      _dot(canvas, Offset(rightRect.center.dx, cy), radius, _rightIndices[row]);
    }
  }

  void _dot(Canvas canvas, Offset center, double radius, int index) {
    final brightness = active ? _levelAt(index) : 0.0;
    final color = _colorAt(index);
    final lit = brightness > .02;

    canvas.drawCircle(
      center,
      radius * .84,
      Paint()..color = color.withValues(alpha: active ? .18 : .10),
    );

    if (!lit) return;

    canvas.drawCircle(
      center,
      radius + 2.4,
      Paint()
        ..color = color.withValues(alpha: .26 * brightness)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.5),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()..color = color.withValues(alpha: .34 + .66 * brightness),
    );
    canvas.drawCircle(
      center.translate(-radius * .24, -radius * .24),
      radius * .22,
      Paint()
        ..color = Colors.white.withValues(alpha: .10 + .18 * brightness),
    );
  }

  /// Position along the effect's cycle, 0–1. A firmware phase shifts the
  /// picture so it matches the strip on the unit instead of restarting.
  double get _position {
    final base = t;
    final reported = phaseMs;
    if (reported == null || cycleMs <= 0) return base;
    return (base + reported / cycleMs) % 1.0;
  }

  double _levelAt(int index) {
    if (!active) return 0;
    final scaled = (level <= 0 ? 1.0 : level);
    final p = _position;
    switch (modeId) {
      case 2: // Breath: whole strip swells together.
        final swell = .35 + .65 * (math.sin(p * 2 * math.pi) * .5 + .5);
        return swell * scaled;
      case 4: // Comet: one runner with a three dot tail.
        return _runnerLevel(index, p, const <double>[0, .34, .62, .86, 1]) * scaled;
      case 5: // Dual chase: two runners offset by half a cycle.
        final first = _runnerLevel(index, p, const <double>[0, .5, 1]);
        final second = _runnerLevel(index, (p + .5) % 1.0, const <double>[0, .5, 1]);
        return math.max(first, second) * scaled;
      case 6: // Left right: mirrored sweep across both columns.
        final phase = p < .5 ? p * 2 : (1 - p) * 2;
        final distance = (index / 7 - phase).abs();
        return math.max(0.0, 1 - distance * 3) * scaled;
      case 7: // Rainbow: every dot lit, colour carried by the hue ramp.
        return .92 * scaled;
      default: // Static: one steady colour.
        return .92 * scaled;
    }
  }

  /// A single dot of light sweeping across the eight-dot strip, with the tail
  /// trailing behind it.
  double _runnerLevel(int index, double p, List<double> tail) {
    final head = (p * 8) % 8;
    final distance = (index - head).abs();
    final wrapped = math.min(distance, 8 - distance);
    if (wrapped < tail.length) return tail[wrapped.toInt()];
    return 0;
  }

  Color _colorAt(int index) {
    if (modeId != 7) return accent;
    return HSVColor.fromAHSV(1, 300 * index / 7, .82, 1).toColor();
  }

  @override
  bool shouldRepaint(_JeLedStripPainter oldDelegate) =>
      oldDelegate.modeId != modeId ||
      oldDelegate.active != active ||
      oldDelegate.level != level ||
      oldDelegate.accent != accent ||
      oldDelegate.t != t ||
      oldDelegate.phaseMs != phaseMs ||
      oldDelegate.track != track;
}
