// Per-glyph contract for the JE X FYZ status icons: motion effect, rotational
// symmetry and the ink band the guard enforces. Authority: docs/design/ICON_SYSTEM.md.
import 'dart:math' as math;

import 'jex_animated_icon.dart' show JexAnimatedIconKind;

/// The six motion effects. Nothing else animates a glyph.
enum JexGlyphMotion {
  /// Static glyph; only its paint reacts to state.
  none,

  /// Opacity breathes between 85 % and 100 % for a live sensor.
  breath,

  /// Direction of travel along the stroke; the glyph never blinks.
  flow,

  /// Whole-glyph rotation driven by the phase.
  spin,

  /// Needle eases to the level angle and holds.
  sweep,

  /// Energy travels around the voltage contour.
  pulse,
}

class JexIconSpec {
  const JexIconSpec({
    required this.motion,
    required this.symmetry,
    required this.minInk,
    required this.maxInk,
    this.opticalCentreDy = 0,
    this.continuousTurn = false,
  });

  final JexGlyphMotion motion;

  /// Rotational symmetry order of the motif. 1 means none is expected.
  final int symmetry;

  /// Enforced ink band on the 30 dp raster, as a fraction of the box. Calibrated
  /// from the 2026-12-23 rebuild so a 40 % drift in weight fails the guard.
  final double minInk;
  final double maxInk;

  /// Vertical optical centre of the ink, in glyph units. A gauge sits above the
  /// box centre because its hub is the pivot, not the ink centroid.
  final double opticalCentreDy;

  /// A rotor turns forever. Everything else that spins uses the stepped sweep.
  final bool continuousTurn;

  /// How far a secondary layer trails the primary, in milliseconds. Stated in
  /// time, not as a cycle fraction, so a longer cycle does not turn a 48 ms
  /// stagger into a 72 ms one.
  static const double staggerMilliseconds = 48;

  /// Longest cycle any glyph runs, used when a caller has no duration at hand.
  static const double referenceCycleMilliseconds = 2400;

  /// Deepest breath alpha. Applied to filled interiors only, so the outline that
  /// carries the 3:1 boundary contrast never fades.
  static const double breathFloor = .72;

  /// Shallowest secondary breath alpha, one delay behind the primary.
  static const double secondaryBreathFloor = .78;

  /// A breath may not shrink the filled interior by more than this.
  static const double breathScaleFloor = .97;

  /// Alpha a one-shot acknowledgement starts from. The mark stays readable and
  /// settles to full strength, so an acknowledgement is never a flicker.
  static const double ackFloorAlpha = .78;

  /// Scale a one-shot acknowledgement starts from.
  static const double ackFloorScale = .94;

  /// Emphasis of a warning: two beats, then a steady hold. A warning that flashes
  /// forever is noise; a warning that beats twice and holds is a report.
  static double warningBeat(double progress) {
    final phase = progress.isFinite ? progress % 1.0 : 0.0;
    if (phase >= .5) return 1;
    return .75 + .25 * math.cos(phase * 8 * math.pi);
  }

  /// Alpha for a one-shot acknowledgement, 0..1.
  double ackAlpha(double ack) {
    final t = ack.isFinite ? ack.clamp(0.0, 1.0) : 1.0;
    return ackFloorAlpha + (1 - ackFloorAlpha) * t;
  }

  /// Scale for a one-shot acknowledgement, 0..1.
  double ackScale(double ack) {
    final t = ack.isFinite ? ack.clamp(0.0, 1.0) : 1.0;
    return ackFloorScale + (1 - ackFloorScale) * t;
  }

  /// Stepped sweep for a non-rotor spin: four 90-degree legs per cycle.
  static const int sweepSteps = 4;
  static const Duration sweepLegDuration = Duration(milliseconds: 900);

  static const JexIconSpec battery = JexIconSpec(
    motion: JexGlyphMotion.breath,
    symmetry: 1,
    minInk: 0.24,
    maxInk: 0.35,
  );
  static const JexIconSpec hotside = JexIconSpec(
    motion: JexGlyphMotion.breath,
    symmetry: 1,
    minInk: 0.19,
    maxInk: 0.27,
  );
  static const JexIconSpec voltage = JexIconSpec(
    motion: JexGlyphMotion.pulse,
    symmetry: 1,
    minInk: 0.17,
    maxInk: 0.25,
  );
  static const JexIconSpec adaptive = JexIconSpec(
    motion: JexGlyphMotion.spin,
    symmetry: 2,
    minInk: 0.12,
    maxInk: 0.19,
  );
  static const JexIconSpec peltier = JexIconSpec(
    motion: JexGlyphMotion.flow,
    symmetry: 6,
    minInk: 0.22,
    maxInk: 0.31,
  );
  static const JexIconSpec fan = JexIconSpec(
    motion: JexGlyphMotion.spin,
    symmetry: 3,
    minInk: 0.26,
    maxInk: 0.37,
    continuousTurn: true,
  );
  static const JexIconSpec speed = JexIconSpec(
    motion: JexGlyphMotion.sweep,
    symmetry: 1,
    minInk: 0.15,
    maxInk: 0.23,
    opticalCentreDy: -2,
  );
  static const JexIconSpec led = JexIconSpec(
    motion: JexGlyphMotion.flow,
    symmetry: 1,
    minInk: 0.13,
    maxInk: 0.21,
  );
  static const JexIconSpec bluetooth = JexIconSpec(
    motion: JexGlyphMotion.none,
    symmetry: 1,
    minInk: 0.17,
    maxInk: 0.25,
  );
  static const JexIconSpec generic = JexIconSpec(
    motion: JexGlyphMotion.none,
    symmetry: 4,
    minInk: 0.18,
    maxInk: 0.26,
  );

  static JexIconSpec of(JexAnimatedIconKind kind) => switch (kind) {
    JexAnimatedIconKind.battery => battery,
    JexAnimatedIconKind.hotside => hotside,
    JexAnimatedIconKind.voltage => voltage,
    JexAnimatedIconKind.adaptive => adaptive,
    JexAnimatedIconKind.peltier => peltier,
    JexAnimatedIconKind.fan => fan,
    JexAnimatedIconKind.speed => speed,
    JexAnimatedIconKind.led => led,
    JexAnimatedIconKind.bluetooth => bluetooth,
    JexAnimatedIconKind.generic => generic,
  };

  /// Primary-layer opacity. Kept for the existing guards; equals
  /// [layerOpacity] at layer 0.
  double opacityAt(double progress) => layerOpacity(0, progress);

  /// Phase a layer reads at, in cycles. A positive layer is staggered behind the
  /// primary. On the peltier wave the layer is the arm index, so the six barbs
  /// sit exactly one sixth of a cycle apart and a wave travels round the glyph.
  double motionPhase(
    int layer,
    double progress, {
    double cycleMilliseconds = referenceCycleMilliseconds,
  }) {
    final base = progress.isFinite ? progress % 1.0 : 0.0;
    if (layer <= 0) return base;
    if (motion == JexGlyphMotion.flow && symmetry == 6) {
      return (base - layer / 6) % 1.0;
    }
    final safeCycle = cycleMilliseconds > 0
        ? cycleMilliseconds
        : referenceCycleMilliseconds;
    return (base - layer * staggerMilliseconds / safeCycle) % 1.0;
  }

  /// Opacity multiplier for one layer at [progress].
  double layerOpacity(
    int layer,
    double progress, {
    double cycleMilliseconds = referenceCycleMilliseconds,
  }) {
    final phase = motionPhase(layer, progress, cycleMilliseconds: cycleMilliseconds);
    switch (motion) {
      case JexGlyphMotion.breath:
        final floor = layer > 0 ? secondaryBreathFloor : breathFloor;
        return 1 - (1 - floor) * (0.5 - 0.5 * math.cos(phase * 2 * math.pi));
      case JexGlyphMotion.flow:
        if (layer <= 0) return 1;
        return .8 + .2 * (0.5 - 0.5 * math.cos(phase * 2 * math.pi));
      case JexGlyphMotion.spin:
        if (!continuousTurn || layer <= 0) return 1;
        // Rotor highlight runs at three times the rotor so the blades read sharp.
        return .78 + .22 * (0.5 - 0.5 * math.cos(phase * 6 * math.pi));
      case JexGlyphMotion.none:
      case JexGlyphMotion.sweep:
      case JexGlyphMotion.pulse:
        return 1;
    }
  }

  /// Opacity for a stroked ink. A breath never touches a stroke, so the outline
  /// keeps the accent at full strength and the 3:1 boundary contrast cannot fade.
  double strokeOpacity(
    int layer,
    double progress, {
    double cycleMilliseconds = referenceCycleMilliseconds,
  }) {
    if (motion == JexGlyphMotion.breath) return 1;
    return layerOpacity(layer, progress, cycleMilliseconds: cycleMilliseconds);
  }

  /// Uniform scale for one layer at [progress]. Only a breath fill scales.
  double layerScale(
    int layer,
    double progress, {
    double cycleMilliseconds = referenceCycleMilliseconds,
  }) {
    if (motion != JexGlyphMotion.breath || layer > 0) return 1;
    final phase = motionPhase(0, progress, cycleMilliseconds: cycleMilliseconds);
    return 1 - (1 - breathScaleFloor) * (0.5 - 0.5 * math.cos(phase * 2 * math.pi));
  }

  /// Whole-glyph rotation in radians at [progress].
  ///
  /// A rotor turns continuously. Every other spin is a stepped sweep: four
  /// 90-degree legs per cycle. A scheduled leg uses a symmetric ease, not a
  /// spring, because a step response peaks at eight times its average rate; the
  /// springs are reserved for motion a reading or a gesture interrupts.
  double rotationAt(double progress) {
    if (motion != JexGlyphMotion.spin) return 0;
    final phase = progress.isFinite ? progress % 1.0 : 0.0;
    if (continuousTurn) return phase * 2 * math.pi;
    final legPosition = phase * sweepSteps;
    final step = legPosition.floor();
    final legFraction = legPosition - step;
    final radians = (step + _sweepEase(legFraction)) * (2 * math.pi / sweepSteps);
    return radians % (2 * math.pi);
  }

}

/// Symmetric sinusoidal ease for a scheduled sweep leg. Peak rate is 1.571 times
/// the average, so a 900 ms 90-degree leg peaks at about 157 deg/s: inside the
/// 120..240 deg/s window. A cubic ease peaks at three times the average and a
/// spring at eight, which is why neither is used for a scheduled leg.
double _sweepEase(double fraction) {
  final f = fraction.clamp(0.0, 1.0);
  return .5 - .5 * math.cos(f * math.pi);
}
