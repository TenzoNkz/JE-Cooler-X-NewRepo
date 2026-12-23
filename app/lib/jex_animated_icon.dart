// AI-MEMORY / FILE CONTRACT
// Owns self-contained status-indicator presentation: policy/value helpers, lifecycle-safe
// animation controllers, fan phase simulation and CustomPainter glyph rendering.
// Inputs are presentation values supplied by the App; this module never reads device state.
//
// Dashboard remains authoritative for connection, command/ACK and telemetry-confirmed state.
// No BLE/GATT transport, P1 parsing, persistence, platform channel or safety authority belongs here.
// Preserve phase continuity, confirmed-state gating, reduced-motion behavior and controller disposal.

import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'jex_icon_geometry.dart';
import 'jex_icon_spec.dart';
import 'jex_motion.dart';

import 'package:flutter/material.dart';

enum JexAnimatedIconKind {
  battery,
  hotside,
  voltage,
  adaptive,
  peltier,
  fan,
  speed,
  led,
  bluetooth,
  generic,
}

// JE X FYZ custom motion: every status icon has its own rhythm. Generic action
// glyphs intentionally stay static; only device/status indicators animate.
// Shared active-state gate; the kind-aware policy below handles continuous sensors.
// Battery, Hotside and Voltage loop while connected; outputs require an active known state.
bool jexIndicatorAnimationActive({
  required bool connected,
  required bool stateActive,
}) => connected && stateActive;

/// Controls autonomous phase loops, not event-driven transitions.
/// Battery, Hotside and Voltage loop while BLE is online; output icons otherwise
/// loop only while active. Fan Speed is retargeted by its separate PWM controller.
bool jexIconAnimationPermitted({
  required bool connected,
  required JexAnimatedIconKind kind,
  required bool stateActive,
  bool reduceMotion = false,
  bool continuousLoop = true,
}) {
  if (!continuousLoop ||
      !connected ||
      reduceMotion ||
      kind == JexAnimatedIconKind.generic ||
      kind == JexAnimatedIconKind.bluetooth) {
    return false;
  }
  if (kind == JexAnimatedIconKind.battery ||
      kind == JexAnimatedIconKind.hotside ||
      kind == JexAnimatedIconKind.voltage) {
    return stateActive;
  }
  // Fan Speed interpolates actual BLE PWM updates; it must not run a decorative cycle.
  if (kind == JexAnimatedIconKind.speed) return false;
  return stateActive;
}

int jexVoltageAnimationLevel(String voltage) {
  return switch (voltage.trim().toUpperCase()) {
    '5V' => 5,
    '9V' => 9,
    '12V' => 12,
    _ => 5,
  };
}

/// Visual intensity only; this does not estimate actual surface temperature or ice.
double jexPeltierFrostIntensity(int voltageLevel) {
  return switch (voltageLevel) {
    5 => .25,
    9 => .50,
    12 => 1.0,
    _ => .24,
  };
}

int jexPeltierFrostParticleCount(int voltageLevel) {
  return switch (voltageLevel) {
    5 => 3,
    9 => 6,
    12 => 14,
    _ => 2,
  };
}

Duration jexIconAnimationDuration(
  JexAnimatedIconKind kind, {
  int voltageLevel = 5,
  double fanSpeedLevel = 1.0,
}) {
  if (kind == JexAnimatedIconKind.fan) {
    final baseMilliseconds = switch (voltageLevel) {
      9 => 1250,
      12 => 620,
      _ => 2600,
    };
    // Voltage sets the base rotor class; at 12V, live PWM adjusts angular speed.
    final pwmFactor = voltageLevel == 12
        ? fanSpeedLevel.clamp(.35, 1.0).toDouble()
        : 1.0;
    return Duration(milliseconds: (baseMilliseconds / pwmFactor).round());
  }
  return switch (kind) {
    JexAnimatedIconKind.battery => const Duration(milliseconds: 2400),
    JexAnimatedIconKind.hotside => const Duration(milliseconds: 2300),
    JexAnimatedIconKind.voltage => const Duration(milliseconds: 1800),
    JexAnimatedIconKind.adaptive => const Duration(milliseconds: 3600),
    JexAnimatedIconKind.peltier => const Duration(milliseconds: 3200),
    JexAnimatedIconKind.fan => const Duration(milliseconds: 2600),
    JexAnimatedIconKind.speed => const Duration(milliseconds: 1800),
    JexAnimatedIconKind.led => const Duration(milliseconds: 2800),
    JexAnimatedIconKind.bluetooth => const Duration(milliseconds: 2800),
    JexAnimatedIconKind.generic => const Duration(milliseconds: 2000),
  };
}

/// Smoothstep used for particle entry/exit and angular-rate retargeting.
double jexMotionSmoothStep(double value) {
  final t = value.clamp(0.0, 1.0).toDouble();
  return t * t * (3.0 - 2.0 * t);
}

/// Zero at the cycle edges and one through the fully visible middle. It conceals
/// periodic phase wraps so particles do not teleport while visibly opaque.
double jexParticleBoundaryFade(
  double phase, {
  double fadeIn = .18,
  double fadeOut = .22,
}) {
  if (!phase.isFinite) return 0.0;
  final p = phase.clamp(0.0, 1.0).toDouble();
  final enter = fadeIn <= 0
      ? 1.0
      : jexMotionSmoothStep((p / fadeIn).clamp(0.0, 1.0).toDouble());
  final leave = fadeOut <= 0
      ? 1.0
      : jexMotionSmoothStep(((1.0 - p) / fadeOut).clamp(0.0, 1.0).toDouble());
  return math.min(enter, leave).toDouble();
}

/// The rotor's target rate comes from the existing voltage/PWM cycle policy.
double jexFanRotationCyclesPerSecond({
  int voltageLevel = 5,
  double fanSpeedLevel = 1.0,
}) {
  final cycleMicros = jexIconAnimationDuration(
    JexAnimatedIconKind.fan,
    voltageLevel: voltageLevel,
    fanSpeedLevel: fanSpeedLevel,
  ).inMicroseconds;
  if (cycleMicros <= 0) return 0.0;
  return 1000000.0 / cycleMicros;
}

/// Integrated rotations during a smoothstep angular-rate transition. Position and
/// velocity join continuously at the end of the ramp.
double jexIntegratedFanCycles({
  required double fromCyclesPerSecond,
  required double toCyclesPerSecond,
  required double elapsedSeconds,
  required double transitionSeconds,
}) {
  final elapsed = math.max(0.0, elapsedSeconds).toDouble();
  final transition = math.max(0.0, transitionSeconds).toDouble();
  if (transition <= 0.0) return toCyclesPerSecond * elapsed;

  final transitionTime = math.min(elapsed, transition).toDouble();
  final u = (transitionTime / transition).clamp(0.0, 1.0).toDouble();
  // Integral(3u² - 2u³) = u³ - 0.5u⁴.
  final easedIntegral = transition * (u * u * u - .5 * u * u * u * u);
  final transitionedCycles =
      fromCyclesPerSecond * transitionTime +
      (toCyclesPerSecond - fromCyclesPerSecond) * easedIntegral;
  if (elapsed <= transition) return transitionedCycles;
  return transitionedCycles + toCyclesPerSecond * (elapsed - transition);
}

double jexFanRotationCyclesPerSecondAt({
  required double fromCyclesPerSecond,
  required double toCyclesPerSecond,
  required double elapsedSeconds,
  required double transitionSeconds,
}) {
  final transition = math.max(0.0, transitionSeconds).toDouble();
  if (transition <= 0.0) return toCyclesPerSecond;
  final t = (math.max(0.0, elapsedSeconds).toDouble() / transition)
      .clamp(0.0, 1.0)
      .toDouble();
  return fromCyclesPerSecond +
      (toCyclesPerSecond - fromCyclesPerSecond) * jexMotionSmoothStep(t);
}

/// Converts unbounded accumulated radians to the painter's normalized turn.
double jexNormalizedFanProgress(double phaseRadians) {
  const fullTurn = math.pi * 2.0;
  final wrapped = phaseRadians % fullTurn;
  return (wrapped < 0.0 ? wrapped + fullTurn : wrapped) / fullTurn;
}

/// Smoothly retargets the Fan Speed arc/needle without snapping when BLE reports
/// another speed before the previous visual transition has completed.
double jexSmoothFanSpeedLevel({
  required double from,
  required double to,
  required double progress,
}) {
  final t = progress.clamp(0.0, 1.0).toDouble();
  // Symmetric cubic smoothstep: exact midpoint and zero velocity at both ends.
  final eased = t * t * (3.0 - 2.0 * t);
  return from + (to - from) * eased;
}

/// Maps a real Celsius reading into a visual indicator level without inventing a reading.
/// Missing/invalid telemetry uses a quiet fallback; callers still gate motion on BLE.
double jexTemperatureIndicatorLevel(
  String value, {
  double minC = 0,
  double maxC = 60,
  double fallback = .35,
}) {
  final safeFallback = fallback.clamp(0.0, 1.0).toDouble();
  if (!minC.isFinite || !maxC.isFinite || maxC <= minC) return safeFallback;
  final match = RegExp(r'-?\d+(?:[.,]\d+)?').firstMatch(value.trim());
  final raw = match?.group(0)?.replaceAll(',', '.');
  final temperature = raw == null ? null : double.tryParse(raw);
  if (temperature == null || !temperature.isFinite) return safeFallback;
  return ((temperature - minC) / (maxC - minC)).clamp(0.0, 1.0).toDouble();
}

const Color jexThermalIceBlue = Color(0xFF65DDFB);
const Color jexThermalCyan = Color(0xFF42DDD6);
const Color jexThermalGreen = Color(0xFF70E68D);
const Color jexThermalAmber = Color(0xFFFFD166);
const Color jexThermalOrange = Color(0xFFFF913F);
const Color jexThermalRed = Color(0xFFFF464F);

double? jexParseTemperatureC(String value) {
  final match = RegExp(r'-?\d+(?:[.,]\d+)?').firstMatch(value.trim());
  final raw = match?.group(0)?.replaceAll(',', '.');
  final temperature = raw == null ? null : double.tryParse(raw);
  return temperature != null && temperature.isFinite ? temperature : null;
}

/// Perceptual coordinates of one colour: Oklab lightness/chroma plus the Oklab hue angle.
typedef JexOklch = ({double lightness, double chroma, double hue});

double _jexLinearChannel(double channel) => channel <= .04045
    ? channel / 12.92
    : math.pow((channel + .055) / 1.055, 2.4).toDouble();

double _jexEncodedChannel(double channel) {
  final clamped = channel.clamp(0.0, 1.0).toDouble();
  return clamped <= .0031308
      ? clamped * 12.92
      : 1.055 * math.pow(clamped, 1 / 2.4).toDouble() - .055;
}

/// Oklab coordinates of [color], used by the thermal ramp and by its guards.
JexOklch jexColorToOklch(Color color) {
  final r = _jexLinearChannel(color.r);
  final g = _jexLinearChannel(color.g);
  final b = _jexLinearChannel(color.b);
  final l = math.pow(.4122214708 * r + .5363325363 * g + .0514459929 * b, 1 / 3);
  final m = math.pow(.2119034982 * r + .6806995451 * g + .1073969566 * b, 1 / 3);
  final s = math.pow(.0883024619 * r + .2817188376 * g + .6299787005 * b, 1 / 3);
  final lightness = .2104542553 * l + .7936177850 * m - .0040720468 * s;
  final axisA = 1.9779984951 * l - 2.4285922050 * m + .4505937099 * s;
  final axisB = .0259040371 * l + .7827717662 * m - .8086757660 * s;
  return (
    lightness: lightness.toDouble(),
    chroma: math.sqrt(axisA * axisA + axisB * axisB).toDouble(),
    hue: (math.atan2(axisB, axisA) * 180 / math.pi) % 360,
  );
}

Color _jexColorFromOklab(double lightness, double axisA, double axisB) {
  final l = math.pow(
    lightness + .3963377774 * axisA + .2158037573 * axisB,
    3,
  );
  final m = math.pow(
    lightness - .1055613458 * axisA - .0638541728 * axisB,
    3,
  );
  final s = math.pow(
    lightness - .0894841775 * axisA - 1.2914855480 * axisB,
    3,
  );
  final r = 4.0767416621 * l - 3.3077115913 * m + .2309699292 * s;
  final g = -1.2684380046 * l + 2.6097574011 * m - .3413193965 * s;
  final b = -.0041960863 * l - .7034186147 * m + 1.7076147010 * s;
  return Color.fromARGB(
    255,
    (_jexEncodedChannel(r) * 255).round().clamp(0, 255),
    (_jexEncodedChannel(g) * 255).round().clamp(0, 255),
    (_jexEncodedChannel(b) * 255).round().clamp(0, 255),
  );
}

/// Interpolates lightness, chroma and the shortest hue arc in Oklch.
///
/// A straight sRGB `Color.lerp` between two distant hues loses saturation in the
/// middle: cyan -> amber turned into khaki `#E0D379` at 35 °C. Interpolating in a
/// perceptual polar space keeps every intermediate step vivid and lets the hue
/// travel through green, so the ramp reads cool -> warm without a muddy band.
Color _jexLerpPerceptual(Color from, Color to, double t) {
  if (t <= 0) return from;
  if (t >= 1) return to;
  final start = jexColorToOklch(from);
  final end = jexColorToOklch(to);
  final hueDelta = ((end.hue - start.hue + 540) % 360) - 180;
  final lightness = start.lightness + (end.lightness - start.lightness) * t;
  final chroma = start.chroma + (end.chroma - start.chroma) * t;
  final hue = (start.hue + hueDelta * t) % 360;
  final radians = hue * math.pi / 180;
  return _jexColorFromOklab(
    lightness,
    chroma * math.cos(radians),
    chroma * math.sin(radians),
  );
}

Color _jexInterpolatePalette(
  double value,
  List<double> stops,
  List<Color> colors,
) {
  if (stops.length != colors.length || stops.isEmpty) {
    return jexThermalIceBlue;
  }
  final clamped = value.clamp(stops.first, stops.last).toDouble();
  for (var i = 0; i < stops.length - 1; i++) {
    if (clamped <= stops[i + 1]) {
      final span = stops[i + 1] - stops[i];
      final t = span <= 0
          ? 1.0
          : ((clamped - stops[i]) / span).clamp(0.0, 1.0).toDouble();
      return _jexLerpPerceptual(colors[i], colors[i + 1], t);
    }
  }
  return colors.last;
}

/// Battery temperature uses the same clear visual bounds: ice blue through 30°C,
/// transitioning smoothly through cyan/amber/orange to burning red at 40°C and above.
/// Invalid telemetry uses an ice-blue resting accent, never a fabricated live reading.
Color jexThermalBatteryColor(String value) {
  final temperature = jexParseTemperatureC(value);
  if (temperature == null || temperature <= 30) return jexThermalIceBlue;
  if (temperature >= 40) return jexThermalRed;
  final progress = ((temperature - 30) / 10).clamp(0.0, 1.0).toDouble();
  // Amber must land at the 35 °C midpoint: a later stop left the middle of the
  // band yellow-green, which is the khaki the ramp was reported for.
  return _jexInterpolatePalette(
    progress,
    const <double>[0, .14, .40, .72, 1],
    const <Color>[
      jexThermalIceBlue,
      jexThermalCyan,
      jexThermalAmber,
      jexThermalOrange,
      jexThermalRed,
    ],
  );
}

/// Battery shell segments represent the 30–40°C thermal colour band.
/// The fill is not phone battery capacity.
double jexThermalBatteryLevel(String value) =>
    jexTemperatureIndicatorLevel(value, minC: 30, maxC: 40, fallback: 0);

/// Fire overlays are controlled by exact live temperature thresholds, not eased visual fill.
bool jexThermalBatteryFireActive(String value) {
  final temperature = jexParseTemperatureC(value);
  return temperature != null && temperature >= 40;
}

bool jexHotsideFireActive(String value, {required double hotLimit}) {
  final temperature = jexParseTemperatureC(value);
  return temperature != null && hotLimit.isFinite && temperature >= hotLimit;
}

/// Hotside stays ice blue through 30°C and reaches burning red at the configured Hotside limit.
/// Visual color never replaces or changes firmware-owned thermal protection.
Color jexHotsideTemperatureColor(String value, {required double hotLimit}) {
  final temperature = jexParseTemperatureC(value);
  if (temperature == null || temperature <= 30) return jexThermalIceBlue;
  final limit = hotLimit.isFinite && hotLimit > 0 ? hotLimit : 45.0;
  final redAt = limit;
  if (redAt <= 30 || temperature >= redAt) return jexThermalRed;
  final progress = ((temperature - 30) / (redAt - 30))
      .clamp(0.0, 1.0)
      .toDouble();
  return _jexInterpolatePalette(
    progress,
    const <double>[0, .14, .40, .72, 1],
    const <Color>[
      jexThermalIceBlue,
      jexThermalCyan,
      jexThermalAmber,
      jexThermalOrange,
      jexThermalRed,
    ],
  );
}

/// Voltage colors have one source of truth for Home and submenu glyphs.
///
/// The ramp reads warm-to-cold with the cooling strength: 5V is the mildest step,
/// 12V the coldest. Red is deliberately excluded because the same dashboard uses it
/// for fire and over-temperature warnings, and a normal 5V rail must not look like an
/// alarm. An unknown reading is neutral so it can never be mistaken for a live step.
Color jexVoltageIndicatorColor(String voltage) {
  return switch (voltage.trim().toUpperCase()) {
    '5V' => const Color(0xFFFFB020),
    '9V' => const Color(0xFF52E6A2),
    '12V' => const Color(0xFF4D8CFF),
    _ => jexVoltageUnknownColor,
  };
}

/// Neutral accent for a voltage reading that is unavailable or not yet connected.
const Color jexVoltageUnknownColor = Color(0xFF8A93A5);

double jexVoltageEnergyLevel(String voltage) {
  return switch (voltage.trim().toUpperCase()) {
    '5V' => .25,
    '9V' => .50,
    '12V' => 1.0,
    _ => 0.0,
  };
}

/// One crisp, classic angular zig-zag silhouette, held stationary for every phase.
/// Taller than wide so the two long edges read as a bolt rather than a paper plane at
/// the compact Home size, and centred on the glyph box in both axes.
Path jexVoltageBoltPath(double size) => jexVoltageBoltUnitPath().transform(
  Matrix4.diagonal3Values(size / jexGlyphGrid, size / jexGlyphGrid, 1).storage,
);

class JexVoltagePathMetric {
  const JexVoltagePathMetric({
    required this.length,
    required Path Function(double start, double end) extractPath,
  }) : _extractPath = extractPath;

  final double length;
  final Path Function(double start, double end) _extractPath;

  Path extractPath(double start, double end) => _extractPath(start, end);
}

/// Two phase-continuous edge pulses travel around the original bolt contour.
Path? jexVoltageEdgePulsePath({
  required JexVoltagePathMetric metric,
  required double progress,
  required double strength,
  required int pulseIndex,
}) {
  final length = metric.length;
  if (!length.isFinite ||
      length <= 0 ||
      !progress.isFinite ||
      pulseIndex < 0 ||
      pulseIndex > 1) {
    return null;
  }
  final safeStrength = strength.isFinite
      ? strength.clamp(0.0, 1.0).toDouble()
      : 0.0;
  if (safeStrength <= .005) return null;
  final phase = progress.clamp(0.0, 1.0).toDouble();
  final head = (phase * length + pulseIndex * length * .5) % length;
  final tail = head - length * (.12 + .025 * safeStrength);
  final segment = Path();
  if (tail < 0) {
    final wrapStart = length + tail;
    segment.addPath(metric.extractPath(wrapStart, length), Offset.zero);
    if (head > 0) {
      segment.addPath(metric.extractPath(0.0, head), Offset.zero);
    }
  } else if (head > tail) {
    segment.addPath(metric.extractPath(tail, head), Offset.zero);
  }
  return segment;
}

class _JexVoltageBoltGeometry {
  const _JexVoltageBoltGeometry._(this.size, this.path, this.metric);

  final double size;
  final Path path;
  final JexVoltagePathMetric? metric;

  factory _JexVoltageBoltGeometry.forSize(double size) {
    final path = jexVoltageBoltPath(size);
    final pathMetrics = path.computeMetrics().iterator;
    final sourcePathMetric = pathMetrics.moveNext()
        ? pathMetrics.current
        : null;
    final usablePathMetric =
        sourcePathMetric != null &&
            sourcePathMetric.length.isFinite &&
            sourcePathMetric.length > 0
        ? JexVoltagePathMetric(
            length: sourcePathMetric.length,
            extractPath: sourcePathMetric.extractPath,
          )
        : null;
    return _JexVoltageBoltGeometry._(size, path, usablePathMetric);
  }
}

class JexAnimatedIcon extends StatefulWidget {
  final JexAnimatedIconKind kind;
  final Color color;
  final bool connected;
  final double size;
  final bool active;
  final bool continuousLoop;
  final double level;
  final int voltageLevel;
  final bool warning;
  final bool valueKnown;
  final bool lightTheme;
  final Color lightSurfaceColor;
  final Color lightOutlineColor;

  const JexAnimatedIcon({
    super.key,
    required this.kind,
    required this.color,
    this.size = 24,
    this.connected = false,
    this.active = false,
    this.continuousLoop = true,
    this.level = 1,
    this.voltageLevel = 5,
    this.warning = false,
    this.valueKnown = true,
    this.lightTheme = false,
    this.lightSurfaceColor = Colors.white,
    this.lightOutlineColor = const Color(0xFF3F444D),
  });

  @override
  State<JexAnimatedIcon> createState() => _JexAnimatedIconState();
}

class _JexFanRotationSimulation extends Simulation {
  _JexFanRotationSimulation({
    required this.startPhaseRadians,
    required this.fromCyclesPerSecond,
    required this.toCyclesPerSecond,
    required this.transitionSeconds,
    required this.stopAtTarget,
  });

  final double startPhaseRadians;
  final double fromCyclesPerSecond;
  final double toCyclesPerSecond;
  final double transitionSeconds;
  final bool stopAtTarget;

  double cyclesPerSecondAt(double timeSeconds) =>
      jexFanRotationCyclesPerSecondAt(
        fromCyclesPerSecond: fromCyclesPerSecond,
        toCyclesPerSecond: toCyclesPerSecond,
        elapsedSeconds: timeSeconds,
        transitionSeconds: transitionSeconds,
      );

  @override
  double x(double time) =>
      startPhaseRadians +
      math.pi *
          2.0 *
          jexIntegratedFanCycles(
            fromCyclesPerSecond: fromCyclesPerSecond,
            toCyclesPerSecond: toCyclesPerSecond,
            elapsedSeconds: time,
            transitionSeconds: transitionSeconds,
          );

  @override
  double dx(double time) => math.pi * 2.0 * cyclesPerSecondAt(time);

  @override
  bool isDone(double time) => stopAtTarget && time >= transitionSeconds;
}

class _JexAnimatedIconState extends State<JexAnimatedIcon>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController controller;
  late final AnimationController fanPhaseController;
  late final AnimationController activityTransitionController;
  late final AnimationController frostTransitionController;
  late final AnimationController speedLevelTransitionController;
  late final AnimationController indicatorLevelTransitionController;
  late final AnimationController warningTransitionController;
  late final AnimationController ackController;
  double _warningFromLevel = 0.0;
  double _warningTargetLevel = 0.0;
  double _frostFromIntensity = .24;
  double _frostFromParticleCount = 2;
  double _speedFromLevel = 0;
  double _speedTargetLevel = 0;
  double _indicatorLevelFrom = 0;
  double _indicatorLevelTarget = 0;
  bool _fanCoasting = false;
  _JexFanRotationSimulation? _fanRotationSimulation;
  double _fanTargetCyclesPerSecond = 0.0;
  bool _mediaQueryDisableAnimations = false;
  bool _systemReduceMotion = false;
  bool _hasMotionPreference = false;
  _JexVoltageBoltGeometry? _voltageBoltGeometry;

  bool get _reduceMotion => _mediaQueryDisableAnimations || _systemReduceMotion;

  void _refreshVoltageBoltGeometry() {
    if (widget.kind != JexAnimatedIconKind.voltage ||
        !widget.size.isFinite ||
        widget.size <= 0) {
      _voltageBoltGeometry = null;
      return;
    }
    if (_voltageBoltGeometry?.size == widget.size) return;
    _voltageBoltGeometry = _JexVoltageBoltGeometry.forSize(widget.size);
  }

  double _currentSpeedLevel() => jexSmoothFanSpeedLevel(
    from: _speedFromLevel,
    to: _speedTargetLevel,
    progress: speedLevelTransitionController.value,
  );

  double _currentIndicatorLevel() {
    final t = const JexSpringCurve().transform(
      indicatorLevelTransitionController.value,
    );
    return _indicatorLevelFrom +
        (_indicatorLevelTarget - _indicatorLevelFrom) * t;
  }

  /// Kinds whose motion is a one-shot acknowledgement rather than a loop: a link
  /// glyph confirms the moment the link changes and is still afterwards.
  bool get _usesAck =>
      JexIconSpec.of(widget.kind).motion == JexGlyphMotion.none;

  double get _ackProgress {
    if (!_usesAck) return 1;
    return jexSpring(
      ackController.value * jexSpringSettle(JexSpringToken.expressive),
      JexSpringToken.expressive,
    );
  }

  void _playAck() {
    if (_reduceMotion) {
      ackController.stop();
      ackController.value = 1;
      return;
    }
    ackController.forward(from: 0);
  }

  double _currentWarningLevel() {
    final t = const JexSpringCurve().transform(
      warningTransitionController.value,
    );
    return _warningFromLevel + (_warningTargetLevel - _warningFromLevel) * t;
  }

  void _retargetWarningLevel(bool warning) {
    _warningTargetLevel = warning ? 1.0 : 0.0;
    if (_reduceMotion) {
      _warningFromLevel = _warningTargetLevel;
      warningTransitionController.stop();
      warningTransitionController.value = 1;
      return;
    }
    _warningFromLevel = _currentWarningLevel();
    warningTransitionController.duration = const Duration(milliseconds: 280);
    warningTransitionController.forward(from: 0);
  }

  void _retargetIndicatorLevel(double target) {
    _indicatorLevelTarget = target.clamp(0.0, 1.0).toDouble();
    if (_reduceMotion) {
      _indicatorLevelFrom = _indicatorLevelTarget;
      indicatorLevelTransitionController.stop();
      indicatorLevelTransitionController.value = 1;
      return;
    }
    _indicatorLevelFrom = _currentIndicatorLevel();
    indicatorLevelTransitionController.duration = const Duration(
      milliseconds: 520,
    );
    indicatorLevelTransitionController.forward(from: 0);
  }

  void _retargetSpeedLevel(double target, {required Duration duration}) {
    // Capture the in-flight interpolation before changing its target, so rapid
    // PWM updates retarget from the currently rendered needle position.
    final current = _currentSpeedLevel();
    _speedTargetLevel = target.clamp(0.0, 1.0).toDouble();
    if (_reduceMotion) {
      _speedFromLevel = _speedTargetLevel;
      speedLevelTransitionController.stop();
      speedLevelTransitionController.value = 1;
      return;
    }
    _speedFromLevel = current;
    speedLevelTransitionController.duration = duration;
    speedLevelTransitionController.forward(from: 0);
  }

  double _currentFanCyclesPerSecond() {
    final simulation = _fanRotationSimulation;
    if (!fanPhaseController.isAnimating || simulation == null) {
      return _fanTargetCyclesPerSecond;
    }
    final elapsedMicros =
        fanPhaseController.lastElapsedDuration?.inMicroseconds ?? 0;
    return simulation.cyclesPerSecondAt(elapsedMicros / 1000000.0);
  }

  TickerFuture _retargetFanRotation(
    double targetCyclesPerSecond, {
    required Duration transition,
    bool stopAtTarget = false,
  }) {
    final fromCyclesPerSecond = _currentFanCyclesPerSecond();
    final target = targetCyclesPerSecond.isFinite
        ? math.max(0.0, targetCyclesPerSecond).toDouble()
        : 0.0;
    final simulation = _JexFanRotationSimulation(
      startPhaseRadians: fanPhaseController.value,
      fromCyclesPerSecond: fromCyclesPerSecond,
      toCyclesPerSecond: target,
      transitionSeconds: transition.inMicroseconds / 1000000.0,
      stopAtTarget: stopAtTarget,
    );
    _fanRotationSimulation = simulation;
    _fanTargetCyclesPerSecond = target;
    // Re-target from the accumulated phase; integrate angular velocity rather than
    // changing the repeating controller duration mid-cycle.
    return fanPhaseController.animateWith(simulation);
  }

  void _launchFanRotationRetarget(
    double targetCyclesPerSecond, {
    required Duration transition,
  }) {
    if (_reduceMotion) return;
    unawaited(
      _retargetFanRotation(
        targetCyclesPerSecond,
        transition: transition,
      ).orCancel.catchError((Object error) {
        if (error is! TickerCanceled) {
          debugPrint('Fan rotation transition failed: $error');
        }
      }),
    );
  }

  void _resetFanRotation() {
    _fanCoasting = false;
    fanPhaseController.stop();
    fanPhaseController.value = 0.0;
    _fanRotationSimulation = null;
    _fanTargetCyclesPerSecond = 0.0;
  }

  Future<void> _coastFanToStop() async {
    if (!mounted ||
        !widget.connected ||
        widget.kind != JexAnimatedIconKind.fan ||
        widget.active) {
      return;
    }
    if (_reduceMotion) {
      _applyReducedMotionState();
      return;
    }

    _fanCoasting = true;
    unawaited(_animateActivityTransition(false));
    final coast = _retargetFanRotation(
      0.0,
      transition: const Duration(milliseconds: 420),
      stopAtTarget: true,
    );
    try {
      await coast.orCancel;
    } on TickerCanceled {
      // A newer Fan ON/OFF, PWM, voltage, or disconnect transition superseded the coast.
    } finally {
      if (mounted && widget.kind == JexAnimatedIconKind.fan && !widget.active) {
        _fanCoasting = false;
        _fanRotationSimulation = null;
        _fanTargetCyclesPerSecond = 0.0;
        fanPhaseController.stop();
        activityTransitionController.stop();
        activityTransitionController.value = 0.0;
        if (!widget.connected) fanPhaseController.value = 0.0;
      }
    }
  }

  Future<void> _animateActivityTransition(bool active) async {
    if (_reduceMotion) {
      activityTransitionController.stop();
      activityTransitionController.value = active ? 1 : 0;
      return;
    }
    try {
      await activityTransitionController
          .animateTo(
            active ? 1.0 : 0.0,
            duration: Duration(milliseconds: active ? 360 : 440),
            curve: Curves.easeInOutCubic,
          )
          .orCancel;
      if (!mounted || widget.active != active || !widget.connected) return;
      // This transition affects in-shape highlights only, never base glyph opacity.
    } on TickerCanceled {
      // A newer state transition retargeted this activity fade.
    }
  }

  void _resumeCycleWithoutPhaseSnap() {
    if (!mounted ||
        _reduceMotion ||
        !widget.connected ||
        !widget.continuousLoop ||
        !widget.active ||
        widget.kind == JexAnimatedIconKind.generic ||
        widget.kind == JexAnimatedIconKind.bluetooth ||
        widget.kind == JexAnimatedIconKind.fan ||
        controller.isAnimating) {
      return;
    }
    final cycleMs = jexIconAnimationDuration(
      widget.kind,
      voltageLevel: widget.voltageLevel,
      fanSpeedLevel: widget.level,
    ).inMilliseconds;
    final remaining = (1.0 - controller.value).clamp(0.0, 1.0).toDouble();
    if (remaining <= 0.0001) {
      controller.repeat();
      return;
    }
    final durationMs = (cycleMs * remaining).round().clamp(16, cycleMs).toInt();
    unawaited(_finishIconCycleBoundary(durationMs));
  }

  Future<void> _finishIconCycleBoundary(int durationMs) async {
    try {
      await controller
          .animateTo(
            1.0,
            duration: Duration(milliseconds: durationMs),
            curve: Curves.linear,
          )
          .orCancel;
      if (mounted &&
          jexIconAnimationPermitted(
            connected: widget.connected,
            kind: widget.kind,
            stateActive: widget.active,
            reduceMotion: _reduceMotion,
            continuousLoop: widget.continuousLoop,
          )) {
        controller.repeat();
      }
    } on TickerCanceled {
      // A newer activation or disconnect superseded this phase travel.
    }
  }

  void _stopAnimationsForDisconnect() {
    _resetFanRotation();
    controller.stop();
    activityTransitionController.stop();
    frostTransitionController.stop();
    speedLevelTransitionController.stop();
    indicatorLevelTransitionController.stop();
    warningTransitionController.stop();
    controller.value = 0;
    activityTransitionController.value = 0;
    frostTransitionController.value = 0;
    _speedFromLevel = 0;
    _speedTargetLevel = 0;
    speedLevelTransitionController.value = 1;
    _indicatorLevelFrom = widget.level.clamp(0.0, 1.0).toDouble();
    _indicatorLevelTarget = _indicatorLevelFrom;
    indicatorLevelTransitionController.value = 1;
    _warningFromLevel = 0.0;
    _warningTargetLevel = 0.0;
    warningTransitionController.value = 1;
  }

  void _applyReducedMotionState() {
    controller.stop();
    controller.value = 0;
    fanPhaseController.stop();
    _fanRotationSimulation = null;
    _fanTargetCyclesPerSecond = 0.0;
    _fanCoasting = false;

    activityTransitionController.stop();
    activityTransitionController.value = widget.active ? 1 : 0;

    frostTransitionController.stop();
    if (widget.kind == JexAnimatedIconKind.peltier && widget.active) {
      _frostFromIntensity = jexPeltierFrostIntensity(widget.voltageLevel);
      _frostFromParticleCount = jexPeltierFrostParticleCount(
        widget.voltageLevel,
      ).toDouble();
      frostTransitionController.value = 1;
    }

    final speedTarget = widget.active && widget.valueKnown
        ? widget.level.clamp(0.0, 1.0).toDouble()
        : 0.0;
    _speedFromLevel = speedTarget;
    _speedTargetLevel = speedTarget;
    speedLevelTransitionController.stop();
    speedLevelTransitionController.value = 1;

    final indicatorTarget = widget.level.clamp(0.0, 1.0).toDouble();
    _indicatorLevelFrom = indicatorTarget;
    _indicatorLevelTarget = indicatorTarget;
    indicatorLevelTransitionController.stop();
    indicatorLevelTransitionController.value = 1;

    _warningFromLevel = widget.warning ? 1.0 : 0.0;
    _warningTargetLevel = _warningFromLevel;
    warningTransitionController.stop();
    warningTransitionController.value = 1;
  }

  void _applyMotionPreference() {
    if (!_hasMotionPreference) return;
    if (!widget.connected) {
      _stopAnimationsForDisconnect();
    } else if (_reduceMotion) {
      _applyReducedMotionState();
    } else {
      _syncAnimation();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final disableAnimations = MediaQuery.disableAnimationsOf(context);
    if (!_hasMotionPreference ||
        disableAnimations != _mediaQueryDisableAnimations) {
      _mediaQueryDisableAnimations = disableAnimations;
      _hasMotionPreference = true;
      _applyMotionPreference();
    }
  }

  @override
  void didChangeAccessibilityFeatures() {
    final reduceMotion = WidgetsBinding
        .instance
        .platformDispatcher
        .accessibilityFeatures
        .reduceMotion;
    if (reduceMotion == _systemReduceMotion) return;
    _systemReduceMotion = reduceMotion;
    _applyMotionPreference();
  }

  void _syncAnimation() {
    if (!widget.connected) {
      _stopAnimationsForDisconnect();
      return;
    }
    if (_reduceMotion) {
      _applyReducedMotionState();
      return;
    }
    if (widget.kind == JexAnimatedIconKind.peltier &&
        widget.active &&
        !frostTransitionController.isAnimating &&
        frostTransitionController.value == 0) {
      frostTransitionController.forward(from: 0);
    }

    if (widget.kind == JexAnimatedIconKind.fan) {
      // Fan rotation has its own unbounded phase simulation; the normalized cycle
      // controller must not compete with or reset the mechanical rotation phase.
      controller.stop();
      if (widget.active) {
        if (!fanPhaseController.isAnimating) {
          _fanCoasting = false;
          _launchFanRotationRetarget(
            jexFanRotationCyclesPerSecond(
              voltageLevel: widget.voltageLevel,
              fanSpeedLevel: widget.level,
            ),
            transition: const Duration(milliseconds: 360),
          );
        }
      } else if (!_fanCoasting) {
        fanPhaseController.stop();
        _fanRotationSimulation = null;
        _fanTargetCyclesPerSecond = 0.0;
      }
      return;
    }

    final animationPermitted = jexIconAnimationPermitted(
      connected: widget.connected,
      kind: widget.kind,
      stateActive: widget.active,
      continuousLoop: widget.continuousLoop,
    );
    if (!animationPermitted) {
      controller.stop();
      controller.value = 0;
      activityTransitionController.stop();
      activityTransitionController.value = 0;
      return;
    }
    if (!controller.isAnimating) _resumeCycleWithoutPhaseSnap();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshVoltageBoltGeometry();
    _systemReduceMotion = WidgetsBinding
        .instance
        .platformDispatcher
        .accessibilityFeatures
        .reduceMotion;
    controller = AnimationController(
      vsync: this,
      duration: jexIconAnimationDuration(
        widget.kind,
        voltageLevel: widget.voltageLevel,
        fanSpeedLevel: widget.level,
      ),
    );
    fanPhaseController = AnimationController.unbounded(vsync: this, value: 0.0);
    activityTransitionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
      value: widget.active ? 1 : 0,
    );
    _frostFromIntensity = jexPeltierFrostIntensity(widget.voltageLevel);
    _frostFromParticleCount = jexPeltierFrostParticleCount(widget.voltageLevel)
        .toDouble();
    frostTransitionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    )..value = widget.kind == JexAnimatedIconKind.peltier ? 0 : 1;
    final initialSpeedLevel =
        widget.kind == JexAnimatedIconKind.speed && widget.active
        ? widget.level.clamp(0.0, 1.0).toDouble()
        : 0.0;
    _speedFromLevel = initialSpeedLevel;
    _speedTargetLevel = initialSpeedLevel;
    _indicatorLevelFrom = widget.level.clamp(0.0, 1.0).toDouble();
    _indicatorLevelTarget = _indicatorLevelFrom;
    indicatorLevelTransitionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 520),
    )..value = 1;
    _warningFromLevel = widget.warning ? 1.0 : 0.0;
    _warningTargetLevel = _warningFromLevel;
    warningTransitionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
    )..value = 1;
    ackController = AnimationController(
      vsync: this,
      duration: jexSpringSettleDuration(JexSpringToken.expressive),
    )..value = 1;
    speedLevelTransitionController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    )..value = 1;
  }

  @override
  void didUpdateWidget(covariant JexAnimatedIcon oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.kind != oldWidget.kind || widget.size != oldWidget.size) {
      _refreshVoltageBoltGeometry();
    }
    if (!widget.connected) {
      _stopAnimationsForDisconnect();
      return;
    }
    if (widget.warning != oldWidget.warning ||
        widget.connected != oldWidget.connected) {
      _retargetWarningLevel(widget.connected && widget.warning);
    }
    if (widget.connected != oldWidget.connected && _usesAck) _playAck();
    if (widget.active != oldWidget.active) {
      if (widget.active) {
        _fanCoasting = false;
        unawaited(_animateActivityTransition(true));
      } else if (widget.kind != JexAnimatedIconKind.fan) {
        // Non-mechanical outputs settle to their stable OFF pose immediately.
        activityTransitionController.stop();
        activityTransitionController.value = 0;
      }
      // The connected Fan takes the separate phase-continuous coast path below.
    }
    if (widget.kind != oldWidget.kind) {
      indicatorLevelTransitionController.stop();
      _indicatorLevelFrom = widget.level.clamp(0.0, 1.0).toDouble();
      _indicatorLevelTarget = _indicatorLevelFrom;
      indicatorLevelTransitionController.value = 1;
    } else if (widget.kind != JexAnimatedIconKind.speed &&
        widget.kind != JexAnimatedIconKind.generic &&
        widget.level != oldWidget.level) {
      _retargetIndicatorLevel(widget.level);
    }
    final voltageChanged = widget.voltageLevel != oldWidget.voltageLevel;
    final fanVoltageChanged =
        widget.kind == JexAnimatedIconKind.fan && voltageChanged;
    final fanSpeedChanged =
        widget.kind == JexAnimatedIconKind.fan &&
        widget.level != oldWidget.level;
    final peltierVisualChanged =
        widget.kind == JexAnimatedIconKind.peltier &&
        (voltageChanged || widget.active != oldWidget.active);
    final speedVisualChanged =
        widget.kind == JexAnimatedIconKind.speed &&
        (oldWidget.kind != JexAnimatedIconKind.speed ||
            widget.active != oldWidget.active ||
            widget.valueKnown != oldWidget.valueKnown ||
            (widget.active && widget.level != oldWidget.level));

    if (speedVisualChanged) {
      _retargetSpeedLevel(
        widget.active && widget.valueKnown ? widget.level : 0.0,
        duration: widget.active
            ? const Duration(milliseconds: 420)
            : const Duration(milliseconds: 520),
      );
    } else if (oldWidget.kind == JexAnimatedIconKind.speed &&
        widget.kind != JexAnimatedIconKind.speed) {
      speedLevelTransitionController.stop();
    }

    if (widget.kind != oldWidget.kind) {
      if (widget.kind == JexAnimatedIconKind.fan) {
        controller.stop();
        controller.value = 0.0;
      } else {
        controller.duration = jexIconAnimationDuration(
          widget.kind,
          voltageLevel: widget.voltageLevel,
          fanSpeedLevel: widget.level,
        );
        controller.reset();
      }
    }

    if (oldWidget.kind == JexAnimatedIconKind.fan &&
        widget.kind != JexAnimatedIconKind.fan) {
      _resetFanRotation();
    }

    final fanActivationChanged =
        widget.kind == JexAnimatedIconKind.fan &&
        widget.active != oldWidget.active;
    if (widget.kind == JexAnimatedIconKind.fan &&
        widget.active &&
        (widget.kind != oldWidget.kind ||
            fanVoltageChanged ||
            fanSpeedChanged ||
            fanActivationChanged)) {
      _fanCoasting = false;
      _launchFanRotationRetarget(
        jexFanRotationCyclesPerSecond(
          voltageLevel: widget.voltageLevel,
          fanSpeedLevel: widget.level,
        ),
        transition: const Duration(milliseconds: 420),
      );
    }

    if (peltierVisualChanged) {
      // Retarget from the currently displayed frost state on voltage or ON/OFF changes.
      // If another change arrives mid-transition, continue from the interpolated value.
      final previousT = Curves.easeInOutCubic.transform(
        frostTransitionController.value,
      );
      final previousIntensity = jexPeltierFrostIntensity(
        oldWidget.voltageLevel,
      );
      final previousCount = jexPeltierFrostParticleCount(oldWidget.voltageLevel)
          .toDouble();
      _frostFromIntensity +=
          (previousIntensity - _frostFromIntensity) * previousT;
      _frostFromParticleCount +=
          (previousCount - _frostFromParticleCount) * previousT;
      if (widget.active) {
        // Voltage classes interpolate smoothly, but OFF itself never fades the
        // crystal. When OFF, freeze the currently displayed crystal appearance.
        frostTransitionController.duration = const Duration(milliseconds: 420);
        frostTransitionController.forward(from: 0);
      } else {
        frostTransitionController.stop();
        frostTransitionController.value = 0;
      }
    }

    if (widget.kind == JexAnimatedIconKind.fan &&
        oldWidget.active &&
        !widget.active) {
      unawaited(_coastFanToStop());
    }
    _syncAnimation();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    controller.dispose();
    fanPhaseController.dispose();
    activityTransitionController.dispose();
    frostTransitionController.dispose();
    speedLevelTransitionController.dispose();
    indicatorLevelTransitionController.dispose();
    warningTransitionController.dispose();
    ackController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: Listenable.merge(<Listenable>[
          controller,
          fanPhaseController,
          activityTransitionController,
          frostTransitionController,
          speedLevelTransitionController,
          indicatorLevelTransitionController,
          warningTransitionController,
          ackController,
        ]),
        builder: (_, __) {
          final frostT = Curves.easeInOutCubic.transform(
            frostTransitionController.value,
          );
          final frostTargetIntensity = jexPeltierFrostIntensity(
            widget.voltageLevel,
          );
          final frostTargetCount = jexPeltierFrostParticleCount(
            widget.voltageLevel,
          ).toDouble();
          final frostIntensity =
              _frostFromIntensity +
              (frostTargetIntensity - _frostFromIntensity) * frostT;
          final frostParticleCount =
              _frostFromParticleCount +
              (frostTargetCount - _frostFromParticleCount) * frostT;
          final displayedLevel = widget.kind == JexAnimatedIconKind.speed
              ? _currentSpeedLevel()
              : _currentIndicatorLevel();
          return CustomPaint(
            size: Size.square(widget.size),
            painter: _JexIconPainter(
              kind: widget.kind,
              color: widget.color,
              progress: widget.kind == JexAnimatedIconKind.fan
                  ? jexNormalizedFanProgress(fanPhaseController.value)
                  : controller.value,
              active: widget.active,
              activity: activityTransitionController.value,
              level: displayedLevel,
              voltageLevel: widget.voltageLevel,
              frostIntensityOverride: frostIntensity,
              frostParticleCountOverride: frostParticleCount,
              warningStrength: _currentWarningLevel(),
              ack: _ackProgress,
              valueKnown: widget.valueKnown,
              fanCoasting: _fanCoasting,
              lightTheme: widget.lightTheme,
              voltageBoltGeometry: _voltageBoltGeometry,
              lightSurfaceColor: widget.lightSurfaceColor,
              lightOutlineColor: widget.lightOutlineColor,
            ),
          );
        },
      ),
    );
  }
}

class _JexIconPainter extends CustomPainter {
  final JexAnimatedIconKind kind;
  final Color color;
  final double progress;
  final bool active;
  final double activity;
  final double level;
  final int voltageLevel;
  final double? frostIntensityOverride;
  final double? frostParticleCountOverride;
  final double warningStrength;
  final bool valueKnown;
  final bool fanCoasting;
  final _JexVoltageBoltGeometry? voltageBoltGeometry;
  final bool lightTheme;
  final Color lightSurfaceColor;
  final Color lightOutlineColor;

  /// One-shot acknowledgement progress: 0 at the state change, 1 at rest.
  final double ack;

  const _JexIconPainter({
    required this.kind,
    required this.color,
    required this.progress,
    required this.active,
    required this.activity,
    required this.level,
    required this.voltageLevel,
    required this.frostIntensityOverride,
    required this.frostParticleCountOverride,
    required this.warningStrength,
    this.ack = 1,
    required this.valueKnown,
    required this.fanCoasting,
    this.voltageBoltGeometry,
    required this.lightTheme,
    required this.lightSurfaceColor,
    required this.lightOutlineColor,
  });

  JexGlyphState get _state => JexGlyphState(
    level: level,
    active: active,
    valueKnown: valueKnown,
    warning: warningStrength,
    progress: progress,
    frost: frostIntensityOverride ?? jexPeltierFrostIntensity(voltageLevel),
    frostArms: (frostParticleCountOverride ?? 3).round().clamp(3, 6),
    coasting: fanCoasting,
  );

  /// One accent for the whole glyph family. A live value keeps the full accent,
  /// an unknown value is dimmed, an inactive output fades with [activity], and a
  /// thermal warning shifts the accent toward the alarm red without painting glow
  /// inside the glyph box.
  Color get _tint {
    var base = color;
    if (warningStrength > .005) {
      base = Color.lerp(
        color,
        jexThermalRed,
        warningStrength.clamp(0.0, 1.0).toDouble() * .85,
      )!;
    }
    return valueKnown ? base : base.withValues(alpha: .7);
  }

  /// Secondary detail: the outline token in light mode, the accent at 55 % in dark.
  Color get _detailTint => lightTheme
      ? lightOutlineColor.withValues(alpha: .55)
      : _tint.withValues(alpha: _tint.a * .55);

  Paint _stroke(double width, Color paintColor) => Paint()
    ..color = paintColor
    ..style = PaintingStyle.stroke
    ..strokeWidth = width
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round
    ..isAntiAlias = true;

  Paint _fill(Color paintColor) => Paint()
    ..color = paintColor
    ..style = PaintingStyle.fill
    ..isAntiAlias = true;

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.shortestSide;
    if (!s.isFinite || s <= 0) return;
    final spec = JexIconSpec.of(kind);
    final opacity = spec.opacityAt(progress).clamp(0.0, 1.0);
    final rotation = spec.rotationAt(progress);
    final cycleMs = jexIconAnimationDuration(kind).inMilliseconds.toDouble();
    final ackAlpha = spec.ackAlpha(ack);
    final ackScale = spec.ackScale(ack);
    final scale = s / jexGlyphGrid;
    final tint = _tint;
    final detail = _detailTint;

    canvas.save();
    if (rotation != 0) {
      canvas.translate(s / 2, s / 2);
      canvas.rotate(rotation);
      canvas.translate(-s / 2, -s / 2);
    }
    if (ackScale != 1) {
      canvas.translate(s / 2, s / 2);
      canvas.scale(ackScale);
      canvas.translate(-s / 2, -s / 2);
    }

    if (kind == JexAnimatedIconKind.voltage) {
      _paintVoltage(
        canvas,
        s,
        scale,
        tint.withValues(alpha: tint.a * ackAlpha),
        detail.withValues(alpha: detail.a * ackAlpha),
        opacity,
      );
    } else {
      final warningWeight = warningStrength.isFinite
          ? warningStrength.clamp(0.0, 1.0).toDouble() *
                .45 *
                JexIconSpec.warningBeat(progress)
          : 0.0;
      for (final ink in jexGlyphInk(kind, _state)) {
        final path = jexGlyphPathAtSize(ink.path, s);
        // Every ink carries a choreography layer. A breath only dims and scales a
        // filled interior, so the outline never loses its 3:1 boundary contrast;
        // a flow or rotor wave travels through the staggered layers.
        final layerAlpha = ink.filled
            ? spec.layerOpacity(ink.layer, progress, cycleMilliseconds: cycleMs)
            : spec.strokeOpacity(
                ink.layer,
                progress,
                cycleMilliseconds: cycleMs,
              );
        final alpha = (ink.alpha * layerAlpha * ackAlpha).clamp(0.0, 1.0);
        if (ink.filled) {
          final inkScale = spec.layerScale(
            ink.layer,
            progress,
            cycleMilliseconds: cycleMs,
          );
          if (inkScale != 1) {
            final bounds = path.getBounds();
            canvas.save();
            canvas.translate(bounds.center.dx, bounds.center.dy);
            canvas.scale(inkScale);
            canvas.translate(-bounds.center.dx, -bounds.center.dy);
          }
          canvas.drawPath(path, _fill(tint.withValues(alpha: tint.a * alpha)));
          if (inkScale != 1) canvas.restore();
        } else {
          canvas.drawPath(
            path,
            _stroke(
              (ink.weight + warningWeight) * scale,
              tint.withValues(alpha: tint.a * alpha),
            ),
          );
        }
      }
    }

    canvas.restore();
  }

  /// The bolt keeps its own cached contour so the energy pulse can travel its rim.
  void _paintVoltage(
    Canvas canvas,
    double s,
    double scale,
    Color tint,
    Color detail,
    double opacity,
  ) {
    final bolt = voltageBoltGeometry?.path ?? jexVoltageBoltPath(s);
    final weight = jexGlyphStroke * scale;
    final safeLevel = level.clamp(0.0, 1.0).toDouble();
    if (!valueKnown) {
      // An unknown reading stays hollow: no level climbs the bolt, so 5V can never
      // rasterise like "no reading".
      canvas.drawPath(bolt, _stroke(weight, tint.withValues(alpha: tint.a * opacity)));
      return;
    }
    if (safeLevel > .01) {
      final bounds = bolt.getBounds();
      final fillTop = bounds.bottom - bounds.height * safeLevel;
      final band = Path()
        ..addRect(Rect.fromLTRB(bounds.left, fillTop, bounds.right, bounds.bottom));
      final feather = Path.combine(PathOperation.intersect, bolt, band);
      canvas.drawPath(
        feather,
        Paint()
          ..shader = ui.Gradient.linear(
            Offset(bounds.left, fillTop),
            Offset(bounds.left, bounds.bottom),
            <Color>[
              tint.withValues(alpha: .04),
              tint.withValues(alpha: .46 * opacity),
            ],
          ),
      );
    }
    canvas.drawPath(bolt, _stroke(weight, tint.withValues(alpha: tint.a * opacity)));
    canvas.drawPath(bolt, _stroke(weight * .18, detail.withValues(alpha: .22 * opacity)));
    if (active) {
      _drawEdgePulse(
        canvas,
        bolt,
        voltageBoltGeometry?.metric,
        s,
        progress,
        Colors.white,
        activity.isFinite ? activity.clamp(0.0, 1.0) : 0,
      );
    }
  }

  /// Two staggered electric pulses clipped to the bolt, so the spark reads on the
  /// inner rim instead of painting the whole outline white.
  void _drawEdgePulse(
    Canvas canvas,
    Path bolt,
    JexVoltagePathMetric? metric,
    double s,
    double progress,
    Color edgeColor,
    double intensity,
  ) {
    final strength = intensity.clamp(0.0, 1.0).toDouble();
    if (strength <= .005 || metric == null) return;
    canvas.save();
    canvas.clipPath(bolt);
    for (var i = 0; i < 2; i++) {
      final segment = jexVoltageEdgePulsePath(
        metric: metric,
        progress: progress,
        strength: strength,
        pulseIndex: i,
      );
      if (segment == null) continue;
      final pulseStrength = i == 0 ? 1.0 : .55;
      final alpha = pulseStrength * (.30 + .34 * strength);
      canvas.drawPath(
        segment,
        _stroke(s * .020, edgeColor.withValues(alpha: .18 * alpha)),
      );
      canvas.drawPath(
        segment,
        _stroke(s * .008, Colors.white.withValues(alpha: .64 * alpha)),
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _JexIconPainter oldDelegate) =>
      oldDelegate.kind != kind ||
      oldDelegate.color != color ||
      oldDelegate.progress != progress ||
      oldDelegate.active != active ||
      oldDelegate.activity != activity ||
      oldDelegate.level != level ||
      oldDelegate.voltageLevel != voltageLevel ||
      oldDelegate.warningStrength != warningStrength ||
      oldDelegate.valueKnown != valueKnown ||
      oldDelegate.fanCoasting != fanCoasting ||
      oldDelegate.voltageBoltGeometry != voltageBoltGeometry ||
      oldDelegate.frostIntensityOverride != frostIntensityOverride ||
      oldDelegate.frostParticleCountOverride != frostParticleCountOverride ||
      oldDelegate.lightTheme != lightTheme ||
      oldDelegate.lightSurfaceColor != lightSurfaceColor ||
      oldDelegate.lightOutlineColor != lightOutlineColor;
}
