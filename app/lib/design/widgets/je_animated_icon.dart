import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

/// Status-indicator glyphs that carry JE-specific motion.
///
/// Only device/status indicators animate. Generic action glyphs stay static so
/// the UI never looks busy for decoration alone.
enum JeAnimatedIconKind {
  battery,
  temperature,
  voltage,
  adaptive,
  peltier,
  fan,
  speed,
  led,
  bluetooth,
  generic,
}

/// Kind-aware animation policy.
///
/// A status glyph animates only while the session is connected and the
/// indicator's own state is known to be active. [JeAnimatedIconKind.speed] is
/// driven by real PWM telemetry instead of a decorative cycle, so it animates
/// only when a level above zero is known.
bool jeIconAnimationPermitted({
  required bool connected,
  required JeAnimatedIconKind kind,
  required bool stateActive,
  bool reduceMotion = false,
  double level = 1,
}) {
  if (reduceMotion || !connected) return false;
  return switch (kind) {
    JeAnimatedIconKind.generic || JeAnimatedIconKind.bluetooth => false,
    JeAnimatedIconKind.speed => stateActive && level > 0,
    _ => stateActive,
  };
}

/// Visual intensity for the Peltier frost glyph. This is presentation only and
/// never estimates surface temperature, ice or cooling performance.
double jePeltierVisualIntensity(int voltageLevel) {
  return switch (voltageLevel) {
    5 => .25,
    9 => .50,
    12 => 1.0,
    _ => .24,
  };
}

/// Rail level used only to scale visual intensity.
int jeVoltageVisualLevel(String voltage) {
  return switch (voltage.trim().toUpperCase()) {
    '5V' => 5,
    '9V' => 9,
    '12V' => 12,
    _ => 5,
  };
}

/// An animated JE status glyph.
///
/// The widget owns only its animation controller. It never reads telemetry,
/// sends commands or changes device state; callers pass a display snapshot.
class JeAnimatedIcon extends StatefulWidget {
  const JeAnimatedIcon({
    super.key,
    required this.kind,
    this.size = 22,
    this.color,
    this.connected = false,
    this.active = false,
    this.level = 1,
    this.voltageLevel = 5,
    this.semanticLabel,
  });

  final JeAnimatedIconKind kind;
  final double size;
  final Color? color;
  final bool connected;
  final bool active;
  final double level;
  final int voltageLevel;
  final String? semanticLabel;

  @override
  State<JeAnimatedIcon> createState() => _JeAnimatedIconState();
}

class _JeAnimatedIconState extends State<JeAnimatedIcon>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: _durationFor(widget.kind, widget.level),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _sync();
  }

  @override
  void didUpdateWidget(JeAnimatedIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.kind != widget.kind || oldWidget.level != widget.level) {
      _controller.duration = _durationFor(widget.kind, widget.level);
    }
    _sync();
  }

  void _sync() {
    final permitted = jeIconAnimationPermitted(
      connected: widget.connected,
      kind: widget.kind,
      stateActive: widget.active,
      reduceMotion: MediaQuery.disableAnimationsOf(context),
      level: widget.level,
    );
    if (!permitted) {
      if (_controller.isAnimating) _controller.stop();
      _controller.value = 0;
      return;
    }
    if (!_controller.isAnimating) _controller.repeat();
  }

  static Duration _durationFor(JeAnimatedIconKind kind, double level) {
    final clamped = level.clamp(0.0, 1.0);
    return switch (kind) {
      JeAnimatedIconKind.fan => Duration(
        milliseconds: (1500 - 900 * clamped).round(),
      ),
      JeAnimatedIconKind.peltier => const Duration(milliseconds: 2600),
      JeAnimatedIconKind.adaptive => const Duration(milliseconds: 2200),
      JeAnimatedIconKind.speed => Duration(
        milliseconds: (1800 - 1100 * clamped).round(),
      ),
      JeAnimatedIconKind.led => const Duration(milliseconds: 1900),
      JeAnimatedIconKind.voltage => const Duration(milliseconds: 2800),
      JeAnimatedIconKind.temperature => const Duration(milliseconds: 3200),
      JeAnimatedIconKind.battery => const Duration(milliseconds: 3600),
      JeAnimatedIconKind.bluetooth ||
      JeAnimatedIconKind.generic => const Duration(milliseconds: 1),
    };
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  IconData get _glyph => switch (widget.kind) {
    JeAnimatedIconKind.battery => PhosphorIconsRegular.batteryCharging,
    JeAnimatedIconKind.temperature => PhosphorIconsRegular.thermometer,
    JeAnimatedIconKind.voltage => PhosphorIconsRegular.lightning,
    JeAnimatedIconKind.adaptive => PhosphorIconsRegular.sparkle,
    JeAnimatedIconKind.peltier => PhosphorIconsRegular.snowflake,
    JeAnimatedIconKind.fan => PhosphorIconsRegular.fan,
    JeAnimatedIconKind.speed => PhosphorIconsRegular.gauge,
    JeAnimatedIconKind.led => PhosphorIconsRegular.lightbulb,
    JeAnimatedIconKind.bluetooth => PhosphorIconsRegular.bluetooth,
    JeAnimatedIconKind.generic => PhosphorIconsRegular.circle,
  };

  @override
  Widget build(BuildContext context) {
    final color =
        widget.color ?? Theme.of(context).colorScheme.onSurfaceVariant;
    final glyph = Icon(_glyph, size: widget.size, color: color);
    final animated = AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final t = _controller.value;
        return switch (widget.kind) {
          JeAnimatedIconKind.fan => Transform.rotate(
            angle: t * 2 * math.pi,
            child: child,
          ),
          JeAnimatedIconKind.speed => Transform.rotate(
            angle: math.sin(t * 2 * math.pi) * 0.32,
            child: child,
          ),
          JeAnimatedIconKind.peltier => Transform.scale(
            scale: 1 + math.sin(t * 2 * math.pi) * 0.06,
            child: Opacity(
              opacity:
                  0.82 + 0.18 * jePeltierVisualIntensity(widget.voltageLevel),
              child: child,
            ),
          ),
          JeAnimatedIconKind.adaptive => Transform.rotate(
            angle: math.sin(t * 2 * math.pi) * 0.10,
            child: Opacity(
              opacity: 0.78 + 0.22 * math.sin(t * 2 * math.pi).abs(),
              child: child,
            ),
          ),
          JeAnimatedIconKind.led => Opacity(
            opacity: 0.72 + 0.28 * math.sin(t * 2 * math.pi).abs(),
            child: child,
          ),
          _ => Opacity(
            opacity: 0.86 + 0.14 * math.sin(t * 2 * math.pi).abs(),
            child: child,
          ),
        };
      },
      child: glyph,
    );

    final label = widget.semanticLabel?.trim();
    if (label == null || label.isEmpty) {
      return ExcludeSemantics(child: animated);
    }
    return Semantics(
      label: label,
      image: true,
      child: ExcludeSemantics(child: animated),
    );
  }
}
