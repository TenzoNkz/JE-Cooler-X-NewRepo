import 'package:material_ui/material_ui.dart';

import '../../domain/usage_analytics.dart';
import '../je_tokens.dart';

/// Trend chart for one numeric usage metric.
///
/// Buckets without a sample are rendered as gaps, never as an invented value,
/// and the series is always described in text for screen readers.
class JeLineChart extends StatelessWidget {
  const JeLineChart({
    super.key,
    required this.report,
    this.height = 150,
    this.tint,
    this.reduceMotion = false,
  });

  final UsageMetricReport report;
  final double height;
  final Color? tint;
  final bool reduceMotion;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = tint ?? theme.colorScheme.primary;
    final values = report.buckets
        .map((bucket) => bucket.value)
        .whereType<double>()
        .toList(growable: false);

    final description = values.isEmpty
        ? '${UsageMetrics.label(report.metric)} history: no samples'
        : '${UsageMetrics.label(report.metric)} history: ${values.length} points, '
            'minimum ${values.reduce((a, b) => a < b ? a : b).toStringAsFixed(1)}, '
            'maximum ${values.reduce((a, b) => a > b ? a : b).toStringAsFixed(1)}';

    if (values.length < 2) {
      return SizedBox(
        height: height,
        child: Center(
          child: Text(
            'Not enough history yet',
            style: TextStyle(fontSize: 11, color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
      );
    }

    return Semantics(
      label: description,
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: reduceMotion ? 1 : 0, end: 1),
          duration: reduceMotion ? JeMotion.reducedMotionTransition : const Duration(milliseconds: 520),
          curve: Curves.easeOutCubic,
          builder: (context, progress, _) => CustomPaint(
            painter: _JeLineChartPainter(
              buckets: report.buckets,
              progress: progress,
              color: color,
              gridColor: theme.colorScheme.outlineVariant.withValues(alpha: 0.35),
              labelColor: theme.colorScheme.onSurfaceVariant,
              unit: UsageMetrics.unit(report.metric),
            ),
          ),
        ),
      ),
    );
  }
}

class _JeLineChartPainter extends CustomPainter {
  _JeLineChartPainter({
    required this.buckets,
    required this.progress,
    required this.color,
    required this.gridColor,
    required this.labelColor,
    required this.unit,
  });

  final List<UsageBucket> buckets;
  final double progress;
  final Color color;
  final Color gridColor;
  final Color labelColor;
  final String unit;

  static const double _leftInset = 38;
  static const double _bottomInset = 16;
  static const double _topInset = 8;

  @override
  void paint(Canvas canvas, Size size) {
    final values = buckets.map((bucket) => bucket.value).whereType<double>().toList();
    if (values.isEmpty) return;

    var minimum = values.reduce((a, b) => a < b ? a : b);
    var maximum = values.reduce((a, b) => a > b ? a : b);
    if (maximum - minimum < 0.5) {
      minimum -= 0.5;
      maximum += 0.5;
    }
    final span = maximum - minimum;

    final plotWidth = size.width - _leftInset;
    final plotHeight = size.height - _bottomInset - _topInset;
    if (plotWidth <= 0 || plotHeight <= 0) return;

    final gridPaint = Paint()
      ..color = gridColor
      ..strokeWidth = 1;
    for (var line = 0; line <= 2; line++) {
      final y = _topInset + plotHeight * line / 2;
      canvas.drawLine(Offset(_leftInset, y), Offset(size.width, y), gridPaint);
    }

    _paintLabel(canvas, maximum.toStringAsFixed(0), const Offset(0, _topInset - 4));
    _paintLabel(
      canvas,
      minimum.toStringAsFixed(0),
      Offset(0, _topInset + plotHeight - 6),
    );

    double xFor(int index) => _leftInset +
        (buckets.length == 1 ? plotWidth / 2 : plotWidth * index / (buckets.length - 1));
    double yFor(double value) =>
        _topInset + plotHeight - ((value - minimum) / span) * plotHeight;

    final visible = (buckets.length * progress).ceil().clamp(1, buckets.length);
    final line = Path();
    final fill = Path();
    var started = false;
    double? firstX;
    double? lastX;
    for (var index = 0; index < visible; index++) {
      final value = buckets[index].value;
      if (value == null) {
        started = false;
        continue;
      }
      final point = Offset(xFor(index), yFor(value));
      if (!started) {
        line.moveTo(point.dx, point.dy);
        fill.moveTo(point.dx, _topInset + plotHeight);
        fill.lineTo(point.dx, point.dy);
        started = true;
        firstX ??= point.dx;
      } else {
        line.lineTo(point.dx, point.dy);
        fill.lineTo(point.dx, point.dy);
      }
      lastX = point.dx;
    }
    if (firstX == null || lastX == null) return;
    fill.lineTo(lastX, _topInset + plotHeight);
    fill.close();

    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.34), color.withValues(alpha: 0.02)],
        ).createShader(Rect.fromLTWH(_leftInset, _topInset, plotWidth, plotHeight)),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..strokeWidth = 2
        ..style = PaintingStyle.stroke
        ..strokeJoin = StrokeJoin.round
        ..strokeCap = StrokeCap.round,
    );

    for (var index = 0; index < visible; index++) {
      final value = buckets[index].value;
      if (value == null) continue;
      if (index != visible - 1 && value != maximum && value != minimum) continue;
      canvas.drawCircle(
        Offset(xFor(index), yFor(value)),
        3,
        Paint()..color = color,
      );
    }
  }

  void _paintLabel(Canvas canvas, String text, Offset offset) {
    final painter = TextPainter(
      text: TextSpan(
        text: '$text$unit',
        style: TextStyle(fontSize: 9, color: labelColor),
      ),
      textDirection: TextDirection.ltr,
    )..layout(maxWidth: _leftInset - 4);
    painter.paint(canvas, offset);
  }

  @override
  bool shouldRepaint(_JeLineChartPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      !identical(oldDelegate.buckets, buckets);
}
