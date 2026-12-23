// AI-TEST / HOME-GLYPH-GUARD
//
// Permanently guards the JE X FYZ status glyph family against the defects the
// 2026-12-23 audit measured: unequal ink weight, stroke drift, glow bleeding into
// the glyph, off-centre glyphs, broken symmetry, hollow glyphs and voltage states
// that rasterise the same. Every glyph is rendered on a flat surface at its
// production 30 dp size and measured from the raster.
//
// Authority: docs/design/ICON_SYSTEM.md (sections 2, 3 and 7).
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jexfyz_cooler/jex_animated_icon.dart';
import 'package:jexfyz_cooler/jex_animated_glyph.dart';
import 'package:jexfyz_cooler/jex_icon_geometry.dart';
import 'package:jexfyz_cooler/jex_icon_spec.dart';

const Color _darkSurface = Color(0xFF0E1520);
const Color _lightSurface = Color(0xFFF4F6FA);

/// Glyph viewport used by the Home metric row.
const double _glyphSize = 30;

/// Supersampling factor: a 30 dp glyph is measured on a 90 px raster.
const double _pixelRatio = 3;

/// Colour distance (sum of absolute channel deltas) that counts as ink.
const int _inkThreshold = 40;

const List<JexAnimatedIconKind> _allKinds = <JexAnimatedIconKind>[
  JexAnimatedIconKind.battery,
  JexAnimatedIconKind.hotside,
  JexAnimatedIconKind.voltage,
  JexAnimatedIconKind.adaptive,
  JexAnimatedIconKind.peltier,
  JexAnimatedIconKind.fan,
  JexAnimatedIconKind.speed,
  JexAnimatedIconKind.led,
  JexAnimatedIconKind.bluetooth,
  JexAnimatedIconKind.generic,
];

Color _accentFor(JexAnimatedIconKind kind) => switch (kind) {
  JexAnimatedIconKind.battery => jexThermalBatteryColor('35°C'),
  JexAnimatedIconKind.hotside => jexHotsideTemperatureColor('38°C', hotLimit: 55),
  JexAnimatedIconKind.voltage => jexVoltageIndicatorColor('12V'),
  JexAnimatedIconKind.adaptive => const Color(0xFFC05BFF),
  JexAnimatedIconKind.peltier => const Color(0xFF18DFFF),
  JexAnimatedIconKind.fan => const Color(0xFF38E3AD),
  JexAnimatedIconKind.speed => const Color(0xFFFFCD38),
  JexAnimatedIconKind.led => const Color(0xFFFFA94A),
  JexAnimatedIconKind.bluetooth => const Color(0xFF4D8CFF),
  JexAnimatedIconKind.generic => const Color(0xFF91A3BA),
};

double _levelFor(JexAnimatedIconKind kind) => switch (kind) {
  JexAnimatedIconKind.hotside => jexTemperatureIndicatorLevel(
    '38°C',
    minC: 30,
    maxC: 55,
    fallback: 0,
  ),
  JexAnimatedIconKind.voltage => jexVoltageEnergyLevel('12V'),
  JexAnimatedIconKind.battery ||
  JexAnimatedIconKind.fan ||
  JexAnimatedIconKind.speed => .72,
  _ => 1,
};

Widget _glyph(
  JexAnimatedIconKind kind, {
  required bool dark,
  int voltageLevel = 12,
  bool valueKnown = true,
  double? level,
  bool active = true,
  Color? accent,
  double size = _glyphSize,
}) {
  final surface = dark ? _darkSurface : _lightSurface;
  return JexAnimatedIcon(
    kind: kind,
    color: JexStatusIconTile.resolvedAccent(
      accent: accent ?? _accentFor(kind),
      lightTheme: !dark,
    ),
    size: size,
    connected: true,
    active: active,
    continuousLoop: false,
    valueKnown: valueKnown,
    level: level ?? _levelFor(kind),
    voltageLevel: voltageLevel,
    lightTheme: !dark,
    lightSurfaceColor: surface,
    lightOutlineColor: dark
        ? const Color(0xFF75869A)
        : const Color(0xFF424B57),
  );
}

class _Raster {
  _Raster(this.width, this.height, this.bytes, this.surface);

  final int width;
  final int height;
  final Uint8List bytes;
  final Color surface;

  int _channel(int x, int y, int c) => bytes[((y * width) + x) * 4 + c];

  /// Ink mask: a pixel far enough from the flat surface to be glyph ink.
  List<bool> get inkMask {
    final surfaceR = (surface.r * 255).round();
    final surfaceG = (surface.g * 255).round();
    final surfaceB = (surface.b * 255).round();
    final mask = List<bool>.filled(width * height, false);
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        final delta =
            (_channel(x, y, 0) - surfaceR).abs() +
            (_channel(x, y, 1) - surfaceG).abs() +
            (_channel(x, y, 2) - surfaceB).abs();
        mask[y * width + x] = delta > _inkThreshold;
      }
    }
    return mask;
  }

  Rect inkBounds(List<bool> mask) {
    var minX = width;
    var minY = height;
    var maxX = -1;
    var maxY = -1;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        if (!mask[y * width + x]) continue;
        if (x < minX) minX = x;
        if (x > maxX) maxX = x;
        if (y < minY) minY = y;
        if (y > maxY) maxY = y;
      }
    }
    if (maxX < 0) return Rect.zero;
    return Rect.fromLTRB(
      minX.toDouble(),
      minY.toDouble(),
      maxX + 1.0,
      maxY + 1.0,
    );
  }

  /// Mean colour distance from the surface over the whole box: it counts the
  /// level fill inside the bolt, which a binary mask cannot see.
  double meanInkDelta() {
    final surfaceR = (surface.r * 255).round();
    final surfaceG = (surface.g * 255).round();
    final surfaceB = (surface.b * 255).round();
    var total = 0.0;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        total +=
            (_channel(x, y, 0) - surfaceR).abs() +
            (_channel(x, y, 1) - surfaceG).abs() +
            (_channel(x, y, 2) - surfaceB).abs();
      }
    }
    return total / (width * height) / 255;
  }

  double coverage(List<bool> mask) =>
      mask.where((value) => value).length / (width * height);

  /// Depth of the thickest ink run, in pixels: a proxy for the rendered stroke.
  int strokeDepth(List<bool> mask) {
    var depth = 0;
    var current = List<bool>.from(mask);
    while (depth < 40) {
      final next = List<bool>.filled(width * height, false);
      var any = false;
      for (var y = 1; y < height - 1; y++) {
        for (var x = 1; x < width - 1; x++) {
          final index = y * width + x;
          if (!current[index]) continue;
          final keep =
              current[index - 1] &&
              current[index + 1] &&
              current[index - width] &&
              current[index + width];
          next[index] = keep;
          any = any || keep;
        }
      }
      if (!any) break;
      depth++;
      current = next;
    }
    return depth;
  }

  /// The strongest ink pixel: the full-coverage stroke colour the owner sees as
  /// the glyph boundary. Partial-coverage blends never win this measurement.
  Color strongestInk(List<bool> mask) {
    final surfaceR = (surface.r * 255).round();
    final surfaceG = (surface.g * 255).round();
    final surfaceB = (surface.b * 255).round();
    var best = -1;
    var bestColour = surface;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        if (!mask[y * width + x]) continue;
        final r = _channel(x, y, 0);
        final g = _channel(x, y, 1);
        final b = _channel(x, y, 2);
        final delta =
            (r - surfaceR).abs() + (g - surfaceG).abs() + (b - surfaceB).abs();
        if (delta > best) {
          best = delta;
          bestColour = Color.fromARGB(255, r, g, b);
        }
      }
    }
    return bestColour;
  }

  /// Most common ink colour: the body colour of the glyph, ignoring the thin
  /// white pulse rim that wins [strongestInk].
  Color dominantInk(List<bool> mask) {
    final counts = <int, int>{};
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        if (!mask[y * width + x]) continue;
        final key =
            (_channel(x, y, 0) << 16) |
            (_channel(x, y, 1) << 8) |
            _channel(x, y, 2);
        counts[key] = (counts[key] ?? 0) + 1;
      }
    }
    if (counts.isEmpty) return surface;
    final key = counts.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
    return Color(0xFF000000 | key);
  }

  /// Share of ink that survives a 3x3 erosion. A hairline has none; a real
  /// stroke drawn at 2 units on the 24-unit grid keeps most of its pixels.
  double solidCoreFraction(List<bool> mask) {
    var ink = 0;
    var solid = 0;
    for (var y = 1; y < height - 1; y++) {
      for (var x = 1; x < width - 1; x++) {
        final index = y * width + x;
        if (!mask[index]) continue;
        ink++;
        var all = true;
        for (var oy = -1; oy <= 1 && all; oy++) {
          for (var ox = -1; ox <= 1 && all; ox++) {
            if (!mask[index + oy * width + ox]) all = false;
          }
        }
        if (all) solid++;
      }
    }
    return ink == 0 ? 0 : solid / ink;
  }

  /// Fraction of ink that survives one symmetry step of the motif.
  double symmetryRecall(List<bool> mask, int fold) {
    if (fold < 2) return 1;
    final bounds = inkBounds(mask);
    if (bounds.isEmpty) return 0;
    final centreX = bounds.center.dx;
    final centreY = bounds.center.dy;
    final angle = 2 * math.pi / fold;
    final cosA = math.cos(angle);
    final sinA = math.sin(angle);
    var ink = 0;
    var matched = 0;
    for (var y = 0; y < height; y++) {
      for (var x = 0; x < width; x++) {
        if (!mask[y * width + x]) continue;
        ink++;
        final dx = x + .5 - centreX;
        final dy = y + .5 - centreY;
        final rotatedX = centreX + dx * cosA - dy * sinA;
        final rotatedY = centreY + dx * sinA + dy * cosA;
        if (_sampleNear(mask, rotatedX.floor(), rotatedY.floor())) matched++;
      }
    }
    return ink == 0 ? 0 : matched / ink;
  }

  bool _sampleNear(List<bool> mask, int x, int y) {
    for (var offsetY = -1; offsetY <= 1; offsetY++) {
      for (var offsetX = -1; offsetX <= 1; offsetX++) {
        final sampleX = x + offsetX;
        final sampleY = y + offsetY;
        if (sampleX < 0 || sampleY < 0) continue;
        if (sampleX >= width || sampleY >= height) continue;
        if (mask[sampleY * width + sampleX]) return true;
      }
    }
    return false;
  }
}

/// WCAG 2.1 relative luminance.
double _luminance(Color color) {
  double channel(double value) => value <= .03928
      ? value / 12.92
      : math.pow((value + .055) / 1.055, 2.4).toDouble();
  return .2126 * channel(color.r) +
      .7152 * channel(color.g) +
      .0722 * channel(color.b);
}

double contrastRatio(Color a, Color b) {
  final first = _luminance(a);
  final second = _luminance(b);
  final lighter = first > second ? first : second;
  final darker = first > second ? second : first;
  return (lighter + .05) / (darker + .05);
}

Future<_Raster> _rasterise(
  WidgetTester tester,
  Widget glyph, {
  required bool dark,
  double size = _glyphSize,
}) async {
  final key = GlobalKey();
  final surface = dark ? _darkSurface : _lightSurface;
  await tester.pumpWidget(
    MaterialApp(
      theme: dark ? ThemeData.dark() : ThemeData.light(),
      home: MediaQuery(
        data: const MediaQueryData(
          size: Size(120, 120),
          devicePixelRatio: _pixelRatio,
          disableAnimations: true,
        ),
        child: Scaffold(
          backgroundColor: surface,
          body: Center(
            child: RepaintBoundary(
              key: key,
              child: ColoredBox(
                color: surface,
                child: SizedBox(width: size, height: size, child: glyph),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  late _Raster raster;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: _pixelRatio);
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    raster = _Raster(
      image.width,
      image.height,
      data!.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      surface,
    );
    image.dispose();
  });
  return raster;
}

void main() {
  group('JEX glyph guard — one grid, one stroke', () {
    for (final dark in <bool>[true, false]) {
      final themeName = dark ? 'dark' : 'light';
      for (final kind in _allKinds) {
        testWidgets('$kind holds the grid and the ink contract in $themeName', (
          tester,
        ) async {
          final spec = JexIconSpec.of(kind);
          final raster = await _rasterise(
            tester,
            _glyph(kind, dark: dark),
            dark: dark,
          );
          final mask = raster.inkMask;
          final bounds = raster.inkBounds(mask);
          final coverage = raster.coverage(mask);
          final solid = raster.solidCoreFraction(mask);
          final contrast = contrastRatio(raster.strongestInk(mask), raster.surface);
          final dpPerPixel = _glyphSize / raster.width;
          final centre = bounds.center * dpPerPixel;
          final expectedCentre = Offset(
            _glyphSize / 2,
            _glyphSize / 2 +
                spec.opticalCentreDy * _glyphSize / jexGlyphGrid,
          );
          final symmetry = raster.symmetryRecall(mask, spec.symmetry);

          debugPrint(
            'GLYPH_GUARD theme=$themeName kind=${kind.name} '
            'box=${(bounds.width * dpPerPixel).toStringAsFixed(2)}x'
            '${(bounds.height * dpPerPixel).toStringAsFixed(2)}dp '
            'centre=${centre.dx.toStringAsFixed(2)},'
            '${centre.dy.toStringAsFixed(2)} '
            'ink=${(coverage * 100).toStringAsFixed(1)}% '
            'solid=${solid.toStringAsFixed(2)} '
            'contrast=${contrast.toStringAsFixed(2)} '
            'symmetry=${symmetry.toStringAsFixed(3)} '

          );

          expect(bounds.isEmpty, isFalse, reason: '${kind.name} drew nothing');
          // G4 keyline: the long side fills the grid, the short side keeps the
          // glyph readable, and no ink touches the 30 dp edge.
          final longSide = math.max(
            bounds.width * dpPerPixel,
            bounds.height * dpPerPixel,
          );
          final shortSide = math.min(
            bounds.width * dpPerPixel,
            bounds.height * dpPerPixel,
          );
          expect(
            longSide,
            inInclusiveRange(18 * _glyphSize / jexGlyphGrid, 29),
            reason: '${kind.name} keyline length on $themeName',
          );
          expect(
            shortSide,
            greaterThanOrEqualTo(8 * _glyphSize / jexGlyphGrid),
            reason: '${kind.name} keyline width on $themeName',
          );
          expect(bounds.left, greaterThanOrEqualTo(0), reason: 'edge');
          expect(bounds.top, greaterThanOrEqualTo(0), reason: 'edge');
          expect(bounds.right * dpPerPixel, lessThanOrEqualTo(_glyphSize), reason: 'edge');
          expect(bounds.bottom * dpPerPixel, lessThanOrEqualTo(_glyphSize), reason: 'edge');
          expect(
            coverage,
            inInclusiveRange(spec.minInk, spec.maxInk),
            reason: '${kind.name} ink band on $themeName',
          );
          expect(
            (centre.dx - expectedCentre.dx).abs(),
            lessThanOrEqualTo(1),
            reason: '${kind.name} horizontal centre on $themeName',
          );
          expect(
            (centre.dy - expectedCentre.dy).abs(),
            lessThanOrEqualTo(1),
            reason: '${kind.name} vertical centre on $themeName',
          );
          expect(
            solid,
            greaterThanOrEqualTo(.45),
            reason: '${kind.name} stroke solidity on $themeName',
          );
          expect(
            contrast,
            greaterThanOrEqualTo(3),
            reason: '${kind.name} rendered contrast on $themeName',
          );
          // The accent token itself must clear the contract before any alpha or
          // gradient is applied, so a pale light-mode accent cannot hide behind
          // a bright decorative rim.
          expect(
            contrastRatio(
              JexStatusIconTile.resolvedAccent(
                accent: _accentFor(kind),
                lightTheme: !dark,
              ),
              raster.surface,
            ),
            greaterThanOrEqualTo(3),
            reason: '${kind.name} accent token contrast on $themeName',
          );
          expect(
            symmetry,
            greaterThanOrEqualTo(.92),
            reason: '${kind.name} ${spec.symmetry}-fold symmetry on $themeName',
          );
        });
      }
    }

    testWidgets('Voltage states stay distinguishable at 30 dp', (tester) async {
      final mass = <String, double>{};
      final ink = <String, Color>{};
      for (final voltage in <int>[5, 9, 12]) {
        final raster = await _rasterise(
          tester,
          _glyph(
            JexAnimatedIconKind.voltage,
            dark: true,
            voltageLevel: voltage,
            level: jexVoltageEnergyLevel('${voltage}V'),
            accent: jexVoltageIndicatorColor('${voltage}V'),
          ),
          dark: true,
        );
        final mask = raster.inkMask;
        mass['${voltage}V'] = raster.meanInkDelta();
        ink['${voltage}V'] = raster.dominantInk(mask);
      }
      final unknown = await _rasterise(
        tester,
        _glyph(
          JexAnimatedIconKind.voltage,
          dark: true,
          valueKnown: false,
          accent: jexVoltageIndicatorColor('12V'),
        ),
        dark: true,
      );
      mass['unknown'] = unknown.meanInkDelta();
      ink['unknown'] = unknown.dominantInk(unknown.inkMask);
      debugPrint(
        'GLYPH_GUARD voltage_states '
        '${mass.entries.map((entry) => '${entry.key}=${entry.value.toStringAsFixed(3)}').join(' ')}',
      );

      // One reading must never rasterise like another: the 12V rail, the 5V rail
      // and "no reading" differ in hue, and a known reading carries a level fill
      // that an unknown reading never paints. This is the guard against the
      // "5V == not connected" class of defect.
      final states = mass.keys.toList();
      for (var i = 0; i < states.length; i++) {
        for (var j = i + 1; j < states.length; j++) {
          final first = states[i];
          final second = states[j];
          final colourDelta =
              ((ink[first]!.r - ink[second]!.r).abs() +
                  (ink[first]!.g - ink[second]!.g).abs() +
                  (ink[first]!.b - ink[second]!.b).abs()) *
              255;
          expect(
            colourDelta,
            greaterThanOrEqualTo(60),
            reason: '$first and $second must not share an ink colour',
          );
        }
      }
      for (final voltage in <String>['5V', '9V', '12V']) {
        expect(
          mass[voltage]! - mass['unknown']!,
          greaterThanOrEqualTo(.02),
          reason: '$voltage must read heavier than the unknown outline',
        );
      }
      expect(
        (mass['5V']! - mass['12V']!).abs(),
        greaterThanOrEqualTo(.01),
        reason: '5V and 12V must not read the same',
      );
      // The unknown outline itself must stay legible.
      expect(
        contrastRatio(ink['unknown']!, _darkSurface),
        greaterThanOrEqualTo(3),
        reason: 'an unknown reading still has to be readable',
      );
    });

    testWidgets('Every glyph holds its geometry at 3x size', (tester) async {
      // The vectors are resolution independent: the same glyph at 90 dp (3x the
      // production box) must keep its keyline, its weight and its solidity, so a
      // glyph that only survives 30 dp is caught here.
      for (final kind in _allKinds) {
        final small = await _rasterise(
          tester,
          _glyph(kind, dark: true),
          dark: true,
        );
        final large = await _rasterise(
          tester,
          _glyph(kind, dark: true, size: _glyphSize * 3),
          dark: true,
          size: _glyphSize * 3,
        );
        final smallMask = small.inkMask;
        final largeMask = large.inkMask;
        final smallBounds = small.inkBounds(smallMask);
        final largeBounds = large.inkBounds(largeMask);
        final smallLong = math.max(smallBounds.width, smallBounds.height) /
            small.width;
        final largeLong = math.max(largeBounds.width, largeBounds.height) /
            large.width;
        final smallShort = math.min(smallBounds.width, smallBounds.height) /
            small.width;
        final largeShort = math.min(largeBounds.width, largeBounds.height) /
            large.width;
        final smallCoverage = small.coverage(smallMask);
        final largeCoverage = large.coverage(largeMask);
        debugPrint(
          'GLYPH_GUARD resolution kind=${kind.name} '
          'keyline=${smallLong.toStringAsFixed(3)}/'
          '${largeLong.toStringAsFixed(3)} '
          'short=${smallShort.toStringAsFixed(3)}/'
          '${largeShort.toStringAsFixed(3)} '
          'ink=${(smallCoverage * 100).toStringAsFixed(1)}/'
          '${(largeCoverage * 100).toStringAsFixed(1)}',
        );
        expect(
          (smallLong - largeLong).abs(),
          lessThanOrEqualTo(.03),
          reason: '${kind.name} keyline must not change with size',
        );
        expect(
          (smallShort - largeShort).abs(),
          lessThanOrEqualTo(.03),
          reason: '${kind.name} keyline width must not change with size',
        );
        expect(
          (smallCoverage - largeCoverage).abs(),
          lessThanOrEqualTo(.03),
          reason: '${kind.name} ink weight must not change with size',
        );
        expect(
          large.solidCoreFraction(largeMask),
          greaterThanOrEqualTo(.45),
          reason: '${kind.name} must stay solid at 3x',
        );
      }
    });

    test('The motion vocabulary is closed and matches the spec', () {
      // Six effects only. A new glyph must pick one of them instead of inventing
      // another decorative animation.
      expect(JexGlyphMotion.values, hasLength(6));
      const expected = <JexAnimatedIconKind, JexGlyphMotion>{
        JexAnimatedIconKind.battery: JexGlyphMotion.breath,
        JexAnimatedIconKind.hotside: JexGlyphMotion.breath,
        JexAnimatedIconKind.voltage: JexGlyphMotion.pulse,
        JexAnimatedIconKind.adaptive: JexGlyphMotion.spin,
        JexAnimatedIconKind.peltier: JexGlyphMotion.flow,
        JexAnimatedIconKind.fan: JexGlyphMotion.spin,
        JexAnimatedIconKind.speed: JexGlyphMotion.sweep,
        JexAnimatedIconKind.led: JexGlyphMotion.flow,
        JexAnimatedIconKind.bluetooth: JexGlyphMotion.none,
        JexAnimatedIconKind.generic: JexGlyphMotion.none,
      };
      for (final entry in expected.entries) {
        expect(
          JexIconSpec.of(entry.key).motion,
          entry.value,
          reason: entry.key.name,
        );
      }
      // Static motifs never rotate and never fade.
      for (final kind in <JexAnimatedIconKind>[
        JexAnimatedIconKind.bluetooth,
        JexAnimatedIconKind.generic,
      ]) {
        final spec = JexIconSpec.of(kind);
        expect(spec.rotationAt(.5), 0, reason: kind.name);
        expect(spec.opacityAt(.5), 1, reason: kind.name);
      }
      // Spin is one full turn per cycle and nothing else.
      expect(JexIconSpec.fan.rotationAt(.25), closeTo(math.pi / 2, 1e-9));
      expect(JexIconSpec.fan.rotationAt(1), closeTo(0, 1e-9));
      // A breath dims the filled interior inside its declared band, and it
      // still loops without a jump. The outline never dims at all, which is what
      // keeps the 3:1 boundary contrast alive at the deepest phase.
      for (final progress in <double>[0, .25, .5, .75, 1]) {
        expect(
          JexIconSpec.battery.opacityAt(progress),
          inInclusiveRange(.7, 1),
        );
        expect(JexIconSpec.battery.strokeOpacity(0, progress), 1);
      }
      expect(JexIconSpec.battery.opacityAt(0), closeTo(1, 1e-9));
      expect(JexIconSpec.battery.opacityAt(1), closeTo(1, 1e-9));
      expect(
        JexIconSpec.battery.opacityAt(.5),
        closeTo(JexIconSpec.breathFloor, 1e-9),
      );
    });

    testWidgets('No glyph paints a blur glow inside the glyph box', (
      tester,
    ) async {
      final source = File('lib/jex_animated_icon.dart').readAsStringSync();
      expect(source, isNot(contains('MaskFilter.blur')));
      expect(source, isNot(contains('_drawGlow(')));
      final geometry = File('lib/jex_icon_geometry.dart').readAsStringSync();
      for (final kind in _allKinds) {
        expect(
          geometry,
          contains('case JexAnimatedIconKind.${kind.name}:'),
          reason: 'geometry must own ${kind.name}',
        );
      }
      expect(geometry, contains('const double jexGlyphStroke = 2;'));
    });
  });
}
