import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jexfyz_cooler/jex_animated_icon.dart';
import 'package:jexfyz_cooler/jex_icon_geometry.dart';
import 'package:jexfyz_cooler/jex_icon_spec.dart';

/// Pins the premium choreography: staggering, sweep rate, rotor highlight,
/// loop closure and the visible breath. Authority:
/// docs/design/ICON_MOTION_PREMIUM_SPEC.md.
const double _glyphSize = 30;

double _cycleSeconds(JexAnimatedIconKind kind) =>
    jexIconAnimationDuration(kind).inMicroseconds / 1e6;

double _shortestDelta(double from, double to) {
  var delta = (to - from) % (2 * math.pi);
  if (delta > math.pi) delta -= 2 * math.pi;
  return delta;
}

double _peakDegreesPerSecond(JexIconSpec spec, double cycleSeconds) {
  const samples = 4000;
  var peak = 0.0;
  for (var i = 0; i < samples; i++) {
    final a = spec.rotationAt(i / samples);
    final b = spec.rotationAt((i + 1) / samples);
    final rate = _shortestDelta(a, b).abs() / (cycleSeconds / samples);
    if (rate > peak) peak = rate;
  }
  return peak * 180 / math.pi;
}

Future<double> _inkMass(
  WidgetTester tester,
  JexAnimatedIconKind kind, {
  required Duration at,
  bool dark = true,
  int voltageLevel = 5,
}) async {
  final key = GlobalKey();
  final surface = dark ? const Color(0xFF101720) : const Color(0xFFFFFFFF);
  await tester.pumpWidget(
    MaterialApp(
      theme: dark ? ThemeData.dark() : ThemeData.light(),
      home: MediaQuery(
        data: const MediaQueryData(size: Size(120, 120), devicePixelRatio: 4),
        child: Scaffold(
          backgroundColor: surface,
          body: Center(
            child: RepaintBoundary(
              key: key,
              child: ColoredBox(
                color: surface,
                child: SizedBox(
                  width: _glyphSize,
                  height: _glyphSize,
                  child: JexAnimatedIcon(
                    kind: kind,
                    color: const Color(0xFF35E0D8),
                    size: _glyphSize,
                    connected: true,
                    active: true,
                    level: .8,
                    voltageLevel: voltageLevel,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump(at);
  final boundary =
      key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
  late Uint8List bytes;
  late int width;
  late int height;
  await tester.runAsync(() async {
    final image = await boundary.toImage(pixelRatio: 4);
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    bytes = data!.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes);
    width = image.width;
    height = image.height;
    image.dispose();
  });
  final surfaceBytes = <int>[
    (surface.r * 255).round(),
    (surface.g * 255).round(),
    (surface.b * 255).round(),
  ];
  var mass = 0.0;
  for (var i = 0; i < bytes.length; i += 4) {
    for (var channel = 0; channel < 3; channel++) {
      mass += (bytes[i + channel] - surfaceBytes[channel]).abs();
    }
  }
  return mass / (255.0 * 3 * width * height);
}

void main() {
  group('layer staggering', () {
    test('secondary layers trail the primary by 32..56 ms', () {
      final kinds = <JexAnimatedIconKind>[
        JexAnimatedIconKind.battery,
        JexAnimatedIconKind.hotside,
        JexAnimatedIconKind.adaptive,
        JexAnimatedIconKind.fan,
      ];
      for (final kind in kinds) {
        final spec = JexIconSpec.of(kind);
        final cycleMs = _cycleSeconds(kind) * 1000;
        final delayFraction = (.5 - spec.motionPhase(1, .5, cycleMilliseconds: cycleMs)) % 1;
        final delayMs = delayFraction * cycleMs;
        expect(delayMs, inInclusiveRange(32, 56), reason: kind.name);
        expect(delayMs, closeTo(JexIconSpec.staggerMilliseconds, 1), reason: kind.name);
      }
    });

    test('peltier barbs sit one sixth of a cycle apart', () {
      final spec = JexIconSpec.peltier;
      final phases = <double>[
        for (var arm = 1; arm <= 6; arm++) spec.motionPhase(arm, .4),
      ];
      for (var i = 1; i < phases.length; i++) {
        final step = (phases[i - 1] - phases[i]) % 1;
        expect(step, closeTo(1 / 6, 1e-9), reason: 'arm ${i + 1}');
      }
      expect(phases.toSet().length, 6, reason: 'no two barbs share a phase');
    });

    test('only staggered layers carry a wave; primaries hold', () {
      for (final kind in <JexAnimatedIconKind>[
        JexAnimatedIconKind.peltier,
        JexAnimatedIconKind.led,
      ]) {
        final spec = JexIconSpec.of(kind);
        for (final progress in <double>[0, .13, .5, .77]) {
          expect(spec.layerOpacity(0, progress), 1, reason: kind.name);
          expect(
            spec.layerOpacity(1, progress),
            inInclusiveRange(.79, 1.0000001),
            reason: kind.name,
          );
        }
      }
    });
  });

  group('adaptive sweep', () {
    test('peak rate sits in the 120..240 deg/s scanning window', () {
      final spec = JexIconSpec.adaptive;
      final peak = _peakDegreesPerSecond(spec, _cycleSeconds(JexAnimatedIconKind.adaptive));
      expect(peak, inInclusiveRange(120, 240), reason: 'peak $peak deg/s');
    });

    test('four 90-degree legs per cycle, no drift', () {
      final spec = JexIconSpec.adaptive;
      const leg = 2 * math.pi / 4;
      for (var step = 0; step < 4; step++) {
        // End of a leg holds still for the tail of the leg.
        expect(spec.rotationAt(step / 4), closeTo(step * leg, 1e-6));
      }
      // The dwell exists: the last fifth of a leg barely moves.
      final nearEnd = spec.rotationAt(.25 - .01);
      expect(nearEnd, closeTo(math.pi / 2, .02));
      // Wrap is clean.
      expect(spec.rotationAt(1), closeTo(0, 1e-6));
    });

    test('the old 16.7 deg/s drift cannot come back', () {
      final spec = JexIconSpec.adaptive;
      final peak = _peakDegreesPerSecond(spec, _cycleSeconds(JexAnimatedIconKind.adaptive));
      expect(peak, greaterThan(30));
    });
  });

  group('rotor', () {
    test('fan keeps a continuous turn and a three-times highlight', () {
      expect(JexIconSpec.fan.continuousTurn, isTrue);
      expect(JexIconSpec.fan.rotationAt(.25), closeTo(math.pi / 2, 1e-9));
      // Three highlight beats per rotor turn.
      final values = <double>[
        for (var i = 0; i < 360; i++) JexIconSpec.fan.layerOpacity(1, i / 360),
      ];
      final maxima = <int>[];
      for (var i = 1; i < values.length - 1; i++) {
        if (values[i] > values[i - 1] && values[i] >= values[i + 1] && values[i] > .98) {
          maxima.add(i);
        }
      }
      expect(maxima.length, 3, reason: 'three highlight beats per turn');
    });
  });

  group('loop closure', () {
    test('no glyph jumps at the phase wrap', () {
      for (final kind in JexAnimatedIconKind.values) {
        if (kind == JexAnimatedIconKind.generic ||
            kind == JexAnimatedIconKind.bluetooth) {
          continue;
        }
        final spec = JexIconSpec.of(kind);
        const epsilon = .001;
        final startOpacity = spec.layerOpacity(0, epsilon);
        final endOpacity = spec.layerOpacity(0, 1 - epsilon);
        expect(startOpacity - endOpacity, closeTo(0, .01), reason: kind.name);
        final startAngle = spec.rotationAt(epsilon);
        final endAngle = spec.rotationAt(1 - epsilon);
        expect(_shortestDelta(endAngle, startAngle).abs(), lessThan(.12), reason: kind.name);
        expect(
          spec.layerScale(0, epsilon) - spec.layerScale(0, 1 - epsilon),
          closeTo(0, .01),
          reason: kind.name,
        );
      }
    });

    test('static kinds never move', () {
      for (final kind in <JexAnimatedIconKind>[
        JexAnimatedIconKind.bluetooth,
        JexAnimatedIconKind.generic,
      ]) {
        final spec = JexIconSpec.of(kind);
        for (final progress in <double>[0, .2, .5, .9]) {
          expect(spec.rotationAt(progress), 0, reason: kind.name);
          expect(spec.opacityAt(progress), 1, reason: kind.name);
          expect(spec.layerScale(0, progress), 1, reason: kind.name);
        }
      }
    });
  });

  group('ink model', () {
    test('every kind exposes a staggered layer where it has secondary ink', () {
      final peltier = jexGlyphInk(
        JexAnimatedIconKind.peltier,
        const JexGlyphState(active: true),
      );
      expect(peltier.where((ink) => ink.layer > 0).length, 12);
      final fan = jexGlyphInk(
        JexAnimatedIconKind.fan,
        const JexGlyphState(active: true),
      );
      expect(fan.where((ink) => ink.layer > 0).length, 1);
    });
  });

  testWidgets('breath changes total ink mass by at least three percent', (
    tester,
  ) async {
    final atZero = await _inkMass(tester, JexAnimatedIconKind.battery, at: Duration.zero);
    final atHalf = await _inkMass(
      tester,
      JexAnimatedIconKind.battery,
      at: const Duration(milliseconds: 1200),
    );
    expect(atZero, greaterThan(.05));
    final swing = (atZero - atHalf).abs() / atZero;
    expect(swing, greaterThanOrEqualTo(.03), reason: 'swing $swing');
  });

  testWidgets('the outline keeps full strength while the fill breathes', (
    tester,
  ) async {
    // Light mode is the strictest: the outline carries the 3:1 boundary contrast.
    final atZero = await _inkMass(
      tester,
      JexAnimatedIconKind.battery,
      at: Duration.zero,
      dark: false,
    );
    final atHalf = await _inkMass(
      tester,
      JexAnimatedIconKind.battery,
      at: const Duration(milliseconds: 1200),
      dark: false,
    );
    // The breath must never erase the mark: at least 70 % of the peak survives.
    expect(atHalf / atZero, greaterThan(.7));
  });
}
