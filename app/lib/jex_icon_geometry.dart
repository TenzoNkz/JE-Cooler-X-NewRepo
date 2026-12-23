// Declarative geometry for the JE X FYZ status glyphs.
//
// Every glyph is drawn on one 24 x 24 unit grid whose centre is (12, 12). The
// painter maps that grid into the 30 dp Home viewport, so the same numbers hold
// at every size. Authority: docs/design/ICON_SYSTEM.md.
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui';

import 'jex_animated_icon.dart' show JexAnimatedIconKind;

/// Side of the master grid, in glyph units.
const double jexGlyphGrid = 24;

/// Primary stroke weight, in glyph units. 2 units is 2.5 dp in a 30 dp box.
const double jexGlyphStroke = 2;

/// Secondary detail weight. Never thinner than this.
const double jexGlyphDetailStroke = 1.75;

/// One paint instruction in glyph space.
class JexGlyphInk {
  const JexGlyphInk.stroke(
    this.path, {
    this.weight = jexGlyphStroke,
    this.alpha = 1,
    this.layer = 0,
  }) : filled = false;

  const JexGlyphInk.fill(this.path, {this.alpha = 1, this.layer = 0})
    : weight = 0,
      filled = true;

  final Path path;
  final double weight;
  final double alpha;
  final bool filled;

  /// Choreography layer. 0 is the primary mass. A positive value staggers this
  /// ink behind the primary by the glyph's own delay, and on the peltier wave it
  /// is the arm index, so one value drives both stagger and travelling phase.
  final int layer;
}

/// Presentation state a glyph shape may depend on.
class JexGlyphState {
  const JexGlyphState({
    this.level = 1,
    this.active = true,
    this.valueKnown = true,
    this.warning = 0,
    this.progress = 0,
    this.frost = 0,
    this.frostArms = 3,
    this.coasting = false,
  });

  /// Normalised sensor or output level, 0..1.
  final double level;
  final bool active;
  final bool valueKnown;

  /// 0..1 thermal warning emphasis.
  final double warning;

  /// Normalised animation phase, 0..1.
  final double progress;

  /// 0..1 peltier frost intensity.
  final double frost;

  /// How many arms carry frost detail, 3 to 6.
  final int frostArms;
  final bool coasting;

  double get _level => level.isFinite ? level.clamp(0.0, 1.0) : 0.0;
  double get _frost => frost.isFinite ? frost.clamp(0.0, 1.0) : 0.0;
  double get _phase => progress.isFinite ? progress % 1.0 : 0.0;
}

/// The bolt silhouette, in glyph units, centred on the grid. Taller than wide so
/// the two long edges read as a bolt rather than a paper plane at 30 dp.
Path jexVoltageBoltUnitPath() => Path()
  ..moveTo(13.6, 2.6)
  ..lineTo(6.6, 13.2)
  ..lineTo(11.2, 13.2)
  ..lineTo(10.4, 21.4)
  ..lineTo(17.4, 10.8)
  ..lineTo(12.8, 10.8)
  ..close();

Path _scaled(Path unitPath, double factor) => unitPath.transform(
  Float64List.fromList(<double>[
    factor, 0, 0, 0,
    0, factor, 0, 0,
    0, 0, 1, 0,
    0, 0, 0, 1,
  ]),
);

Path _arc(double cx, double cy, double r, double startDeg, double sweepDeg) => Path()
  ..addArc(
    Rect.fromCircle(center: Offset(cx, cy), radius: r),
    startDeg * math.pi / 180,
    sweepDeg * math.pi / 180,
  );

Path _line(double x1, double y1, double x2, double y2) => Path()
  ..moveTo(x1, y1)
  ..lineTo(x2, y2);

Path _roundedRect(double left, double top, double right, double bottom, double r) =>
    Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTRB(left, top, right, bottom),
          Radius.circular(r),
        ),
      );

/// Two barbs pointing back from [tip] along [-dir], so the head reads as an arrow.
Path _arrowHead(Offset tip, double dirRad, double length) {
  final back = dirRad + math.pi;
  const spread = .52;
  return Path()
    ..moveTo(
      tip.dx + math.cos(back - spread) * length,
      tip.dy + math.sin(back - spread) * length,
    )
    ..lineTo(tip.dx, tip.dy)
    ..lineTo(
      tip.dx + math.cos(back + spread) * length,
      tip.dy + math.sin(back + spread) * length,
    );
}

Offset _onCircle(double cx, double cy, double r, double deg) => Offset(
  cx + math.cos(deg * math.pi / 180) * r,
  cy + math.sin(deg * math.pi / 180) * r,
);

/// Ink for one glyph, in glyph units. Pure: no paint, no canvas, no theme.
List<JexGlyphInk> jexGlyphInk(JexAnimatedIconKind kind, JexGlyphState state) {
  switch (kind) {
    case JexAnimatedIconKind.battery:
      return _battery(state);
    case JexAnimatedIconKind.hotside:
      return _hotside(state);
    case JexAnimatedIconKind.voltage:
      return _voltage(state);
    case JexAnimatedIconKind.adaptive:
      return _adaptive(state);
    case JexAnimatedIconKind.peltier:
      return _peltier(state);
    case JexAnimatedIconKind.fan:
      return _fan(state);
    case JexAnimatedIconKind.speed:
      return _speed(state);
    case JexAnimatedIconKind.led:
      return _led(state);
    case JexAnimatedIconKind.bluetooth:
      return _bluetooth(state);
    case JexAnimatedIconKind.generic:
      return _generic(state);
  }
}

List<JexGlyphInk> _battery(JexGlyphState state) {
  final inks = <JexGlyphInk>[
    JexGlyphInk.stroke(_roundedRect(2.6, 7, 19, 17, 2.4)),
    JexGlyphInk.stroke(_roundedRect(19, 10.4, 21.4, 13.6, 1), layer: 1),
  ];
  if (!state.valueKnown || state._level <= .01) return inks;
  final right = 4.6 + 11.8 * state._level;
  inks.add(
    JexGlyphInk.fill(
      _roundedRect(4.6, 9, right, 15, 1.1),
      alpha: 1,
    ),
  );
  return inks;
}

List<JexGlyphInk> _hotside(JexGlyphState state) {
  final inks = <JexGlyphInk>[
    JexGlyphInk.stroke(_roundedRect(9.4, 3, 14.6, 15.6, 2.6)),
    JexGlyphInk.stroke(
      Path()..addOval(Rect.fromCircle(center: const Offset(12, 18.2), radius: 3.9)),
    ),
  ];
  if (!state.valueKnown) return inks;
  // The column climbs the tube, so a mid-range reading shows mercury outside the
  // bulb instead of hiding it inside the bulb circle.
  final top = 15.4 - 11.2 * state._level;
  inks.add(JexGlyphInk.stroke(_line(12, top, 12, 18.2), weight: 2.4));
  inks.add(
    JexGlyphInk.fill(
      Path()..addOval(Rect.fromCircle(center: const Offset(12, 18.2), radius: 2.2)),
    ),
  );
  return inks;
}

List<JexGlyphInk> _voltage(JexGlyphState state) => <JexGlyphInk>[
  JexGlyphInk.stroke(jexVoltageBoltUnitPath()),
];

List<JexGlyphInk> _adaptive(JexGlyphState state) {
  const r = 8.2;
  final inks = <JexGlyphInk>[];
  for (final start in <double>[-62, 118]) {
    const sweep = 112.0;
    inks.add(JexGlyphInk.stroke(_arc(12, 12, r, start, sweep)));
    final tip = _onCircle(12, 12, r, start + sweep);
    final tangent = (start + sweep + 90) * math.pi / 180;
    inks.add(
      JexGlyphInk.stroke(
        _arrowHead(tip, tangent, 2.6),
        weight: 1.9,
        layer: 1,
      ),
    );
  }
  // A centred knob keeps the two arcs reading as an adaptive control rather than
  // as a pair of brackets.
  inks.add(
    JexGlyphInk.fill(
      Path()..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 1.8)),
    ),
  );
  return inks;
}

List<JexGlyphInk> _peltier(JexGlyphState state) {
  const axisLength = 9.0;
  const barbRoot = 5.4;
  final barbLength = 1.7 + .6 * state._frost;
  final inks = <JexGlyphInk>[];
  for (var axis = 0; axis < 3; axis++) {
    final angle = axis * 60.0 + 90;
    final dir = angle * math.pi / 180;
    final cosA = math.cos(dir);
    final sinA = math.sin(dir);
    inks.add(
      JexGlyphInk.stroke(
        _line(
          12 - cosA * axisLength,
          12 - sinA * axisLength,
          12 + cosA * axisLength,
          12 + sinA * axisLength,
        ),
      ),
    );
  }
  // One V pair per arm, set well inside the tip. Barbs at the tip merge with the
  // arm and turn the snowflake into six solid arrowheads at 30 dp.
  for (var arm = 0; arm < 6; arm++) {
    final angle = arm * 60.0 + 90;
    final root = _onCircle(12, 12, barbRoot, angle);
    for (final side in <double>[-44, 44]) {
      final barb = (angle + side) * math.pi / 180;
      inks.add(
        JexGlyphInk.stroke(
          _line(
            root.dx,
            root.dy,
            root.dx + math.cos(barb) * barbLength,
            root.dy + math.sin(barb) * barbLength,
          ),
          weight: jexGlyphDetailStroke,
          layer: arm + 1,
        ),
      );
    }
  }
  return inks;
}

List<JexGlyphInk> _fan(JexGlyphState state) {
  final inks = <JexGlyphInk>[
    JexGlyphInk.stroke(
      Path()..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 8.6)),
      weight: jexGlyphDetailStroke,
      alpha: .8,
      layer: 1,
    ),
  ];
  // Three blades held well inside the ring: at 30 dp a blade touching the ring
  // merges with it and the whole glyph turns to mush.
  for (var blade = 0; blade < 3; blade++) {
    final base = blade * 120.0 + 90;
    inks.add(
      JexGlyphInk.stroke(
        _arc(12, 12, 5.6, base - 8, 80),
        weight: 2.2,
        alpha: state.coasting ? .78 : 1,
      ),
    );
  }
  inks.add(
    JexGlyphInk.fill(
      Path()..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 1.5)),
      alpha: state.coasting ? .6 : .95,
    ),
  );
  return inks;
}

List<JexGlyphInk> _speed(JexGlyphState state) {
  const start = 150.0;
  const sweep = 240.0;
  const radius = 8.6;
  final safeLevel = state.valueKnown ? state._level : 0.0;
  final needleAngle = start + sweep * safeLevel;
  final tip = _onCircle(12, 12, 6.2, needleAngle);
  return <JexGlyphInk>[
    JexGlyphInk.stroke(_arc(12, 12, radius, start, sweep)),
    JexGlyphInk.stroke(
      _line(12, 12, tip.dx, tip.dy),
      alpha: state.valueKnown ? 1 : .5,
    ),
    JexGlyphInk.fill(
      Path()..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 2.2)),
    ),
  ];
}

List<JexGlyphInk> _led(JexGlyphState state) {
  const left = 2.8;
  const right = 21.2;
  const amplitude = 3.4;
  const cycles = 2.5;
  const samples = 72;
  final span = right - left;
  final wave = Path();
  for (var i = 0; i <= samples; i++) {
    final t = i / samples;
    final y = 12 - amplitude * math.sin((t * cycles - state._phase) * 2 * math.pi);
    final point = Offset(left + span * t, y);
    if (i == 0) {
      wave.moveTo(point.dx, point.dy);
    } else {
      wave.lineTo(point.dx, point.dy);
    }
  }
  return <JexGlyphInk>[
    JexGlyphInk.stroke(wave),
    JexGlyphInk.stroke(
      _line(left, 10.6, left, 13.4),
      weight: jexGlyphDetailStroke,
      alpha: .55,
    ),
    JexGlyphInk.stroke(
      _line(right, 10.6, right, 13.4),
      weight: jexGlyphDetailStroke,
      alpha: .55,
    ),
  ];
}

List<JexGlyphInk> _bluetooth(JexGlyphState state) => <JexGlyphInk>[
  JexGlyphInk.stroke(_line(12, 3, 12, 21)),
  JexGlyphInk.stroke(_line(12, 3, 17.4, 7)),
  JexGlyphInk.stroke(_line(17.4, 17, 12, 21)),
  JexGlyphInk.stroke(_line(6.6, 7, 17.4, 17)),
  JexGlyphInk.stroke(_line(17.4, 7, 6.6, 17)),
];

List<JexGlyphInk> _generic(JexGlyphState state) => <JexGlyphInk>[
  JexGlyphInk.stroke(
    Path()..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 8.2)),
  ),
  JexGlyphInk.fill(
    Path()..addOval(Rect.fromCircle(center: const Offset(12, 12), radius: 1.8)),
  ),
];

/// Scales a unit-space path into device space for a glyph viewport of [size].
Path jexGlyphPathAtSize(Path unitPath, double size) =>
    _scaled(unitPath, size / jexGlyphGrid);
