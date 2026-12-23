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

  /// Opacity for the breath effect at [progress]; 1 for everything else.
  double opacityAt(double progress) {
    if (motion != JexGlyphMotion.breath) return 1;
    final phase = progress.isFinite ? progress.clamp(0.0, 1.0) : 0.0;
    return .85 + .15 * (0.5 - 0.5 * math.cos(phase * 2 * math.pi));
  }

  /// Whole-glyph rotation in radians for the spin effect.
  double rotationAt(double progress) {
    if (motion != JexGlyphMotion.spin) return 0;
    final phase = progress.isFinite ? progress % 1.0 : 0.0;
    return phase * 2 * math.pi;
  }

}
