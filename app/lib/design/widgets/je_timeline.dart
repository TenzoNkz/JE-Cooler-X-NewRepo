import 'package:material_ui/material_ui.dart';

import '../../domain/usage_analytics.dart';
import '../je_tokens.dart';

/// On/off timeline for a state metric.
///
/// The bar is always paired with the explicit ON/OFF share in text, so the
/// colour alone never carries the meaning.
class JeStateTimeline extends StatelessWidget {
  const JeStateTimeline({
    super.key,
    required this.report,
    this.height = 26,
    this.onColor,
  });

  final UsageMetricReport report;
  final double height;
  final Color? onColor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final on = onColor ?? JeAccents.fan;
    final segments = report.segments;
    if (segments.isEmpty) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            'No state history yet',
            style: TextStyle(fontSize: 11, color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
      );
    }
    final share = (report.onShare * 100).round();
    return Semantics(
      label: '${UsageMetrics.label(report.metric)} timeline: ON $share percent of the window',
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(JeRadius.compactControl),
          child: CustomPaint(
            painter: _JeTimelinePainter(
              segments: segments,
              onColor: on,
              offColor: theme.colorScheme.surfaceContainerHighest,
            ),
          ),
        ),
      ),
    );
  }
}

class _JeTimelinePainter extends CustomPainter {
  _JeTimelinePainter({
    required this.segments,
    required this.onColor,
    required this.offColor,
  });

  final List<UsageStateSegment> segments;
  final Color onColor;
  final Color offColor;

  @override
  void paint(Canvas canvas, Size size) {
    if (segments.isEmpty) return;
    final start = segments.first.startMillis;
    final end = segments.last.endMillis;
    final span = end - start;
    if (span <= 0) return;

    final onPaint = Paint()..color = onColor;
    final offPaint = Paint()..color = offColor;
    for (final segment in segments) {
      final left = size.width * (segment.startMillis - start) / span;
      final right = size.width * (segment.endMillis - start) / span;
      final width = (right - left).clamp(0.5, size.width);
      canvas.drawRect(
        Rect.fromLTWH(left, 0, width, size.height),
        segment.state == 'ON' ? onPaint : offPaint,
      );
    }
  }

  @override
  bool shouldRepaint(_JeTimelinePainter oldDelegate) =>
      !identical(oldDelegate.segments, segments) || oldDelegate.onColor != onColor;
}
