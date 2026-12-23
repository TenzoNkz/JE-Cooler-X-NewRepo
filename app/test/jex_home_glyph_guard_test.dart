// AI-TEST / HOME-GLYPH-GUARD
// Permanent guard for the Home status glyph family: 7 kinds x 2 themes at the
// shipped 30 dp viewport. Rasterises each glyph and asserts clipping, centring,
// ink coverage, non-text contrast and state distinction so the "5V renders like
// not-connected" defect class cannot return silently.
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jexfyz_cooler/app_settings.dart';
import 'package:jexfyz_cooler/jex_animated_glyph.dart';
import 'package:jexfyz_cooler/jex_animated_icon.dart';
import 'package:jexfyz_cooler/jex_icon_spec.dart';
import 'package:jexfyz_cooler/jex_icon_geometry.dart';
import 'package:jexfyz_cooler/jex_design_tokens.dart';
import 'package:jexfyz_cooler/main.dart';

const double _pixelsPerDp = 4.0;
const double _tileDp = JexLayoutTokens.homeMetricIconFrameSize;
const double _glyphDp = JexLayoutTokens.homeMetricIconGlyphSize;

/// Ink must stay inside the 30 dp viewport: no glyph may be clipped by it.
const double _clipToleranceDp = .75;

/// Optical centring tolerance for a 30 dp glyph.
const double _centreToleranceDp = 1.5;

/// A drawn glyph must cover a measurable share of its viewport.
const double _minimumCoverage = .05;

class _Raster {
  _Raster(this.width, this.height, this.bytes);

  final int width;
  final int height;
  final Uint8List bytes;

  int alphaAt(int x, int y) => bytes[(y * width + x) * 4 + 3];

  List<int> rgbAt(int x, int y) {
    final index = (y * width + x) * 4;
    return <int>[bytes[index], bytes[index + 1], bytes[index + 2]];
  }
}

class _CaptureComparator implements GoldenFileComparator {
  _CaptureComparator(this._onRaster);

  final void Function(_Raster raster) _onRaster;

  @override
  Uri getTestUri(Uri key, int? version) => Uri.parse('jex-guard://out.png');

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final codec = await ui.instantiateImageCodec(imageBytes);
    try {
      final frame = await codec.getNextFrame();
      final image = frame.image;
      try {
        final data = await image.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        );
        _onRaster(_Raster(image.width, image.height, data!.buffer.asUint8List()));
      } finally {
        image.dispose();
      }
    } finally {
      codec.dispose();
    }
    return true;
  }

  @override
  Future<void> update(Uri golden, Uint8List imageBytes) async {}
}

Future<_Raster> _capture(WidgetTester tester, Widget surface, Key key) async {
  late _Raster raster;
  final previous = goldenFileComparator;
  goldenFileComparator = _CaptureComparator((value) => raster = value);
  try {
    await tester.pumpWidget(surface);
    await tester.pump();
    await expectLater(find.byKey(key), matchesGoldenFile('jex-guard.png'));
  } finally {
    goldenFileComparator = previous;
  }
  return raster;
}

Widget _tileSurface({
  required Color accent,
  required bool lightTheme,
  Widget? child,
  Key? key,
}) {
  final background = lightTheme
      ? const Color(0xFFF4F6F9)
      : const Color(0xFF101319);
  return Directionality(
    textDirection: TextDirection.ltr,
    child: MediaQuery(
      data: const MediaQueryData(
        size: Size(300, 300),
        devicePixelRatio: _pixelsPerDp,
        disableAnimations: true,
      ),
      child: ColoredBox(
        color: background,
        child: Center(
          child: RepaintBoundary(
            key: key ?? const ValueKey<String>('tile'),
            child: SizedBox(
              width: _tileDp * _pixelsPerDp,
              height: _tileDp * _pixelsPerDp,
              child: Transform.scale(
                scale: _pixelsPerDp,
                alignment: Alignment.topLeft,
                child: OverflowBox(
                  minWidth: _tileDp,
                  maxWidth: _tileDp,
                  minHeight: _tileDp,
                  maxHeight: _tileDp,
                  alignment: Alignment.topLeft,
                  child: JexStatusIconTile(
                    size: _tileDp,
                    accent: accent,
                    lightTheme: lightTheme,
                    child: child ?? const SizedBox.shrink(),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

Widget _glyph({
  required JexAnimatedIconKind kind,
  required Color accent,
  required bool lightTheme,
  required bool active,
  required double level,
  required int voltageLevel,
  required bool valueKnown,
}) {
  return SizedBox(
    width: _glyphDp,
    height: _glyphDp,
    child: JexAnimatedIcon(
      kind: kind,
      color: accent,
      size: _glyphDp,
      connected: active,
      active: active,
      continuousLoop: false,
      valueKnown: valueKnown,
      level: level,
      voltageLevel: voltageLevel,
      lightTheme: lightTheme,
      lightSurfaceColor: lightTheme
          ? const Color(0xFFF4F6F9)
          : const Color(0xFF101319),
      lightOutlineColor: lightTheme
          ? const Color(0xFF40444D)
          : const Color(0xFF737986),
    ),
  );
}

double _contrast(List<int> a, List<int> b) {
  final luminanceA = Color.fromARGB(255, a[0], a[1], a[2]).computeLuminance();
  final luminanceB = Color.fromARGB(255, b[0], b[1], b[2]).computeLuminance();
  final hi = luminanceA > luminanceB ? luminanceA : luminanceB;
  final lo = luminanceA > luminanceB ? luminanceB : luminanceA;
  return (hi + .05) / (lo + .05);
}

class _InkMetrics {
  _InkMetrics({
    required this.bounds,
    required this.coverage,
    required this.contrast,
  });

  /// Ink bounds in glyph-local dp, measured from the 30 dp viewport origin.
  final Rect bounds;
  final double coverage;
  final double contrast;
}

/// Measures rendered ink by diffing the glyph against the same tile without it,
/// so tile gradients, frames and wash never count as glyph ink.
_InkMetrics _measureInk(_Raster glyph, _Raster reference) {
  final pixelsPerDp = glyph.width / _tileDp;
  final origin = (_tileDp - _glyphDp) / 2 * pixelsPerDp;
  final start = origin.round();
  final end = (origin + _glyphDp * pixelsPerDp).round();
  var minX = glyph.width;
  var minY = glyph.height;
  var maxX = -1;
  var maxY = -1;
  var ink = 0;
  var bestContrast = 0.0;
  for (var y = start; y < end; y++) {
    for (var x = start; x < end; x++) {
      final rgb = glyph.rgbAt(x, y);
      final background = reference.rgbAt(x, y);
      final delta =
          (rgb[0] - background[0]).abs() +
          (rgb[1] - background[1]).abs() +
          (rgb[2] - background[2]).abs();
      if (delta <= 12) continue;
      ink++;
      final ratio = _contrast(rgb, background);
      if (ratio > bestContrast) bestContrast = ratio;
      if (x < minX) minX = x;
      if (x > maxX) maxX = x;
      if (y < minY) minY = y;
      if (y > maxY) maxY = y;
    }
  }
  final span = _glyphDp * pixelsPerDp;
  return _InkMetrics(
    bounds: Rect.fromLTRB(
      (minX - origin) / pixelsPerDp,
      (minY - origin) / pixelsPerDp,
      (maxX + 1 - origin) / pixelsPerDp,
      (maxY + 1 - origin) / pixelsPerDp,
    ),
    coverage: ink / (span * span),
    contrast: bestContrast,
  );
}

/// Most-changed pixel colour of [raster] against [reference]: the ink identity.
List<int> _dominantInk(_Raster raster, _Raster reference) {
  var best = 0;
  var colour = <int>[0, 0, 0];
  for (var index = 0; index < raster.bytes.length; index += 4) {
    final delta =
        (raster.bytes[index] - reference.bytes[index]).abs() +
        (raster.bytes[index + 1] - reference.bytes[index + 1]).abs() +
        (raster.bytes[index + 2] - reference.bytes[index + 2]).abs();
    if (delta > best) {
      best = delta;
      colour = <int>[
        raster.bytes[index],
        raster.bytes[index + 1],
        raster.bytes[index + 2],
      ];
    }
  }
  return colour;
}

double _colourDistance(List<int> a, List<int> b) => math
    .sqrt(
      math.pow(a[0] - b[0], 2) +
          math.pow(a[1] - b[1], 2) +
          math.pow(a[2] - b[2], 2),
    )
    .toDouble();

/// Share of differing pixels inside the 30 dp glyph viewport only.
double _renderedDifference(_Raster a, _Raster b) {
  var differing = 0;
  var total = 0;
  final pixelsPerDp = a.width / _tileDp;
  final origin = ((_tileDp - _glyphDp) / 2 * pixelsPerDp).round();
  final span = (_glyphDp * pixelsPerDp).round();
  for (var y = origin; y < origin + span; y++) {
    for (var x = origin; x < origin + span; x++) {
      final index = (y * a.width + x) * 4;
      total++;
      final alphaA = a.bytes[index + 3];
      final alphaB = b.bytes[index + 3];
      if ((alphaA - alphaB).abs() > 20) {
        differing++;
        continue;
      }
      if (alphaA <= 12 && alphaB <= 12) continue;
      for (var channel = 0; channel < 3; channel++) {
        if ((a.bytes[index + channel] - b.bytes[index + channel]).abs() > 20) {
          differing++;
          break;
        }
      }
    }
  }
  return differing / total;
}

typedef _GlyphCase = ({
  JexAnimatedIconKind kind,
  Color accent,
  double level,
  int voltageLevel,
  bool valueKnown,
});

final Map<String, _GlyphCase> _cases = <String, _GlyphCase>{
  'battery': (
    kind: JexAnimatedIconKind.battery,
    accent: jexThermalBatteryColor('35°C'),
    level: jexThermalBatteryLevel('35°C'),
    voltageLevel: 5,
    valueKnown: true,
  ),
  'hotside': (
    kind: JexAnimatedIconKind.hotside,
    accent: jexHotsideTemperatureColor('38°C', hotLimit: 55),
    level: jexTemperatureIndicatorLevel(
      '38°C',
      minC: 30,
      maxC: 55,
      fallback: 0,
    ),
    voltageLevel: 5,
    valueKnown: true,
  ),
  'voltage': (
    kind: JexAnimatedIconKind.voltage,
    accent: jexVoltageIndicatorColor('12V'),
    level: jexVoltageEnergyLevel('12V'),
    voltageLevel: jexVoltageAnimationLevel('12V'),
    valueKnown: true,
  ),
  'adaptive': (
    kind: JexAnimatedIconKind.adaptive,
    accent: const Color(0xFFC05BFF),
    level: 1,
    voltageLevel: 5,
    valueKnown: true,
  ),
  'peltier': (
    kind: JexAnimatedIconKind.peltier,
    accent: const Color(0xFF18DFFF),
    level: 1,
    voltageLevel: 5,
    valueKnown: true,
  ),
  'fan': (
    kind: JexAnimatedIconKind.fan,
    accent: const Color(0xFF38E3AD),
    level: .72,
    voltageLevel: 5,
    valueKnown: true,
  ),
  'speed': (
    kind: JexAnimatedIconKind.speed,
    accent: const Color(0xFFFFCD38),
    level: .72,
    voltageLevel: 5,
    valueKnown: true,
  ),
};

void main() {
  for (final lightTheme in <bool>[false, true]) {
    final themeName = lightTheme ? 'light' : 'dark';

    testWidgets('Home glyph family renders unclipped, centred and legible in '
        '$themeName mode', (tester) async {
      tester.view.devicePixelRatio = _pixelsPerDp;
      tester.view.physicalSize = const Size(1200, 1200);
      addTearDown(tester.view.reset);

      for (final entry in _cases.entries) {
        final sample = entry.value;
        final accent = JexStatusIconTile.resolvedAccent(
          accent: sample.accent,
          lightTheme: lightTheme,
        );
        final reference = await _capture(
          tester,
          _tileSurface(
            accent: accent,
            lightTheme: lightTheme,
            key: const ValueKey<String>('reference'),
          ),
          const ValueKey<String>('reference'),
        );
        final rendered = await _capture(
          tester,
          _tileSurface(
            accent: accent,
            lightTheme: lightTheme,
            child: _glyph(
              kind: sample.kind,
              accent: accent,
              lightTheme: lightTheme,
              active: true,
              level: sample.level,
              voltageLevel: sample.voltageLevel,
              valueKnown: sample.valueKnown,
            ),
          ),
          const ValueKey<String>('tile'),
        );
        final metrics = _measureInk(rendered, reference);
        final reason = '${entry.key} ($themeName)';

        expect(
          metrics.coverage,
          greaterThanOrEqualTo(_minimumCoverage),
          reason: '$reason drew too little ink: ${metrics.coverage}',
        );
        expect(
          metrics.bounds.left,
          greaterThanOrEqualTo(-_clipToleranceDp),
          reason: '$reason is clipped on the left: ${metrics.bounds}',
        );
        expect(
          metrics.bounds.top,
          greaterThanOrEqualTo(-_clipToleranceDp),
          reason: '$reason is clipped at the top: ${metrics.bounds}',
        );
        expect(
          metrics.bounds.right,
          lessThanOrEqualTo(_glyphDp + _clipToleranceDp),
          reason: '$reason is clipped on the right: ${metrics.bounds}',
        );
        expect(
          metrics.bounds.bottom,
          lessThanOrEqualTo(_glyphDp + _clipToleranceDp),
          reason: '$reason is clipped at the bottom: ${metrics.bounds}',
        );
        expect(
          metrics.bounds.center.dx,
          closeTo(_glyphDp / 2, _centreToleranceDp),
          reason: '$reason is off centre horizontally: ${metrics.bounds}',
        );
        // The gauge keeps its documented optical centre above the box centre
        // (ICON_SYSTEM.md section 6); every other glyph is centred on the grid.
        expect(
          metrics.bounds.center.dy,
          closeTo(
            _glyphDp / 2 +
                JexIconSpec.of(sample.kind).opticalCentreDy *
                    _glyphDp /
                    jexGlyphGrid,
            _centreToleranceDp,
          ),
          reason: '$reason is off centre vertically: ${metrics.bounds}',
        );
        expect(
          metrics.contrast,
          greaterThanOrEqualTo(JexStatusIconTile.minimumGlyphContrast),
          reason: '$reason ink contrast is ${metrics.contrast}',
        );
      }
      expect(tester.takeException(), isNull);
    });

    testWidgets('Voltage glyph distinguishes a live 5V reading from '
        'not-connected in $themeName mode', (tester) async {
      tester.view.devicePixelRatio = _pixelsPerDp;
      tester.view.physicalSize = const Size(1200, 1200);
      addTearDown(tester.view.reset);

      Future<(_Raster, _Raster)> render(
        String label, {
        required bool connected,
      }) async {
        final accent = JexStatusIconTile.resolvedAccent(
          accent: connected
              ? jexVoltageIndicatorColor('5V')
              : jexVoltageUnknownColor,
          lightTheme: lightTheme,
        );
        final reference = await _capture(
          tester,
          _tileSurface(
            accent: accent,
            lightTheme: lightTheme,
            key: const ValueKey<String>('reference'),
          ),
          const ValueKey<String>('reference'),
        );
        final rendered = await _capture(
          tester,
          _tileSurface(
            accent: accent,
            lightTheme: lightTheme,
            child: _glyph(
              kind: JexAnimatedIconKind.voltage,
              accent: accent,
              lightTheme: lightTheme,
              active: connected,
              level: connected ? jexVoltageEnergyLevel('5V') : 0,
              voltageLevel: connected
                  ? jexVoltageAnimationLevel('5V')
                  : 5,
              valueKnown: connected,
            ),
          ),
          const ValueKey<String>('tile'),
        );
        return (rendered, reference);
      }

      final (live, liveReference) = await render('5V', connected: true);
      final (idle, idleReference) = await render('--', connected: false);
      // The live state draws the accent fill over the bottom of the bolt plus a
      // brighter stroke, so it must repaint a measurable share of the viewport.
      expect(
        _renderedDifference(live, idle),
        greaterThanOrEqualTo(.06),
        reason:
            'A live 5V glyph must not look like the not-connected state '
            '($themeName mode).',
      );
      expect(
        _colourDistance(
          _dominantInk(live, liveReference),
          _dominantInk(idle, idleReference),
        ),
        greaterThanOrEqualTo(40),
        reason:
            'A live 5V glyph must not share the not-connected ink colour '
            '($themeName mode).',
      );
      expect(tester.takeException(), isNull);
    });
  }

  test('Thermal ramp stays warm and monotonic from 31 to 39 C', () {
    JexOklch at(double celsius, {bool hotside = false}) => jexColorToOklch(
      hotside
          ? jexHotsideTemperatureColor('$celsius°C', hotLimit: 45)
          : jexThermalBatteryColor('$celsius°C'),
    );

    for (final hotside in <bool>[false, true]) {
      final ramp = <JexOklch>[
        for (var celsius = 31.0; celsius <= 39.0; celsius++) at(celsius, hotside: hotside),
      ];
      final name = hotside ? 'hotside' : 'battery';
      for (var index = 1; index < ramp.length; index++) {
        expect(
          ramp[index].hue,
          lessThanOrEqualTo(ramp[index - 1].hue + .5),
          reason: '$name hue reversed at index $index',
        );
        expect(
          ramp[index - 1].hue - ramp[index].hue,
          lessThanOrEqualTo(60),
          reason: '$name hue jumped at index $index',
        );
      }
      for (var index = 0; index < ramp.length; index++) {
        expect(
          ramp[index].chroma,
          greaterThanOrEqualTo(.115),
          reason: '$name lost chroma at index $index: ${ramp[index]}',
        );
        expect(
          ramp[index].lightness,
          inInclusiveRange(.60, .92),
          reason: '$name left the legible lightness band at index $index',
        );
      }
      expect(ramp.first.hue - ramp.last.hue, greaterThan(100));
    }

    // 35 C is the battery band midpoint. Amber (Oklch hue ~86) or warmer is
    // required; the reported khaki sat at hue ~101 with the same lightness.
    final batteryMidpoint = at(35);
    expect(batteryMidpoint.hue, lessThanOrEqualTo(85));
    expect(batteryMidpoint.chroma, greaterThanOrEqualTo(.13));

    // The hotside midpoint for a 45 C limit is 37.5 C and must read amber too.
    final hotsideMidpoint = jexColorToOklch(
      jexHotsideTemperatureColor('37.5°C', hotLimit: 45),
    );
    expect(hotsideMidpoint.hue, lessThanOrEqualTo(85));
  });

  for (final width in <double>[360, 320]) {
    testWidgets('Home telemetry rows keep readable values at ${width.toInt()} dp', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1080, 2400);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      for (final language in AppLanguage.values) {
        appLanguageNotifier.value = language;
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: Brightness.dark, useMaterial3: true),
            home: const DashboardScreen(),
          ),
        );
        await tester.pump();
        final dynamic state = tester.state(find.byType(DashboardScreen));
        state.setState(() {
          state.connected = true;
          state.tabIndex = 0;
        });
        tester.view.physicalSize = Size(width * 3, 2400);
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));

        for (final key in <String>[
          'batteryTemperature',
          'hotsideTemperature',
          'voltageIndicator',
          'adaptiveMode',
          'peltierSwitch',
          'fanSwitch',
          'fanSpeedLabel',
        ]) {
          final label = JexText.of(key, language);
          final finder = find.text(label);
          expect(
            finder,
            findsOneWidget,
            reason: 'Missing Home label $key at ${width.toInt()} dp',
          );
          final labelBox = tester.getSize(
            find.ancestor(of: finder, matching: find.byType(FittedBox)).first,
          );
          expect(
            labelBox.height,
            JexLayoutTokens.homeMetricLabelHeight,
            reason: 'Home label $key changed its reserved line height',
          );
          final paragraph = tester.renderObject<RenderParagraph>(finder);
          expect(
            paragraph.didExceedMaxLines,
            isFalse,
            reason: 'Home label $key was truncated',
          );
        }

        // Values carry the telemetry: none may be clipped or ellipsized.
        for (final element in find.byType(Text).evaluate()) {
          final widget = element.widget as Text;
          final data = widget.data;
          if (data == null || widget.maxLines != 1) continue;
          final paragraph = element.renderObject! as RenderParagraph;
          expect(
            paragraph.didExceedMaxLines,
            isFalse,
            reason: 'Home value "$data" was truncated at ${width.toInt()} dp',
          );
        }
        expect(tester.takeException(), isNull);
      }
    });
  }
}
