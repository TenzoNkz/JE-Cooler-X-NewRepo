import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import '../../data/storage/settings_repository.dart';
import '../je_tokens.dart';

/// Animated connection glyph: a breathing ring whose cadence encodes link state.
///
/// The orb is decorative only; the adjacent status pill always carries the
/// textual state, so meaning never depends on motion or colour.
class JeStatusOrb extends StatefulWidget {
  const JeStatusOrb({
    super.key,
    required this.active,
    required this.busy,
    required this.failed,
    this.size = 44,
  });

  final bool active;
  final bool busy;
  final bool failed;
  final double size;

  @override
  State<JeStatusOrb> createState() => _JeStatusOrbState();
}

class _JeStatusOrbState extends State<JeStatusOrb>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 2600),
  );

  @override
  void initState() {
    super.initState();
    _syncAnimation();
  }

  @override
  void didUpdateWidget(covariant JeStatusOrb oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.active != widget.active || oldWidget.busy != widget.busy) {
      _syncAnimation();
    }
  }

  void _syncAnimation() {
    final shouldAnimate = widget.active || widget.busy;
    if (!shouldAnimate) {
      _controller.stop();
      _controller.value = 0;
      return;
    }
    _controller.duration = Duration(milliseconds: widget.busy ? 1400 : 2600);
    _controller.repeat();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = JePalette.of(
      theme.brightness == Brightness.dark
          ? JeAppearance.defaultAppearance
          : JeAppearance.light,
    );
    final color = widget.failed
        ? palette.error
        : widget.active
        ? palette.primary
        : theme.colorScheme.onSurfaceVariant;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return ExcludeSemantics(
      child: SizedBox(
        width: widget.size,
        height: widget.size,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, child) {
            final t = reduceMotion ? 0.0 : _controller.value;
            return CustomPaint(
              painter: _OrbPainter(
                color: color,
                progress: t,
                active: widget.active,
              ),
              child: child,
            );
          },
          child: Center(
            child: Icon(
              widget.failed
                  ? PhosphorIconsRegular.linkBreak
                  : widget.active
                  ? PhosphorIconsRegular.snowflake
                  : PhosphorIconsRegular.bluetooth,
              size: widget.size * 0.42,
              color: color,
            ),
          ),
        ),
      ),
    );
  }
}

class _OrbPainter extends CustomPainter {
  _OrbPainter({
    required this.color,
    required this.progress,
    required this.active,
  });

  final Color color;
  final double progress;
  final bool active;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2;
    final core = Paint()..color = color.withValues(alpha: 0.14);
    canvas.drawCircle(center, radius, core);

    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4
      ..color = color.withValues(alpha: 0.5);
    canvas.drawCircle(center, radius - 1, ring);

    if (!active) return;
    final pulse = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2
      ..color = color.withValues(alpha: 0.5 * (1 - progress));
    canvas.drawCircle(center, radius * (0.6 + 0.45 * progress), pulse);

    final sweep = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..color = color;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius - 3),
      -math.pi / 2 + progress * 2 * math.pi,
      math.pi / 2.2,
      false,
      sweep,
    );
  }

  @override
  bool shouldRepaint(covariant _OrbPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.color != color ||
      oldDelegate.active != active;
}
