import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Painted preview of the eight-LED strip for one firmware effect.
///
/// It is a picture of the pattern's shape, not device telemetry: the row of
/// dots shows where light sits for each effect so the list is readable without
/// a connected cooler. Selection and state stay with the surrounding row.
class JeLedPatternSwatch extends StatelessWidget {
  const JeLedPatternSwatch({
    super.key,
    required this.modeId,
    required this.accent,
    this.dimmed = false,
    this.width = 22,
    this.height = 18,
  });

  /// Firmware effect id from the P1 contract: 1 static, 2 breath, 4 comet,
  /// 5 dual chase, 6 left-right, 7 rainbow.
  final int modeId;
  final Color accent;
  final bool dimmed;
  final double width;
  final double height;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: CustomPaint(
        painter: _JeLedPatternPainter(
          modeId: modeId,
          accent: accent,
          dimmed: dimmed,
        ),
      ),
    );
  }
}

class _JeLedPatternPainter extends CustomPainter {
  const _JeLedPatternPainter({
    required this.modeId,
    required this.accent,
    required this.dimmed,
  });

  final int modeId;
  final Color accent;
  final bool dimmed;

  static const int _count = 8;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = math.min(size.height / 2, size.width / (_count * 2.1));
    final gap = (size.width - radius * 2) / (_count - 1);
    final centerY = size.height / 2;
    final levels = _levels();
    final scale = dimmed ? .45 : 1.0;

    for (var i = 0; i < _count; i++) {
      final center = Offset(radius + gap * i, centerY);
      final color = _colorAt(i);
      final level = levels[i] * scale;
      if (level <= 0.02) {
        canvas.drawCircle(
          center,
          radius * .82,
          Paint()..color = color.withValues(alpha: .16),
        );
        continue;
      }
      canvas.drawCircle(
        center,
        radius * (1 + .18 * level),
        Paint()
          ..color = color.withValues(alpha: .30 * level)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, radius * 1.1),
      );
      canvas.drawCircle(
        center,
        radius,
        Paint()..color = color.withValues(alpha: .35 + .65 * level),
      );
    }
  }

  /// Brightness per dot for the effect, in strip order.
  List<double> _levels() {
    switch (modeId) {
      case 2: // Breath: one slow swell across the whole strip.
        return List<double>.filled(_count, .62);
      case 4: // Comet: a runner with a fading tail behind it.
        return const [.28, .48, .74, 1, .18, 0, 0, 0];
      case 5: // Dual chase: two runners in sequence.
        return const [1, .42, 0, .78, .34, 0, 0, 0];
      case 6: // Left right: mirrored sweep from the middle outwards.
        return const [.34, .72, 1, .52, .52, 1, .72, .34];
      case 7: // Rainbow: every dot lit, colour carried by the hue ramp.
        return List<double>.filled(_count, .9);
      default: // Static: one steady colour.
        return List<double>.filled(_count, .82);
    }
  }

  Color _colorAt(int index) {
    if (modeId != 7) return accent;
    final hue = 300 * index / (_count - 1);
    return HSVColor.fromAHSV(1, hue, .85, 1).toColor();
  }

  @override
  bool shouldRepaint(_JeLedPatternPainter oldDelegate) =>
      oldDelegate.modeId != modeId ||
      oldDelegate.accent != accent ||
      oldDelegate.dimmed != dimmed;
}
