import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:phosphor_icons/phosphor_icons.dart';
import 'package:jexfyz_cooler/jex_animated_glyph.dart';
import 'package:jexfyz_cooler/jex_animated_icon.dart';
import 'package:jexfyz_cooler/jex_icon_geometry.dart';
import 'package:jexfyz_cooler/jex_icon_spec.dart';
import 'package:jexfyz_cooler/jex_design_tokens.dart';

void main() {
  testWidgets('Home status icon family matches the dark theme golden', (
    tester,
  ) async {
    final previousComparator = goldenFileComparator;
    goldenFileComparator = _HomeGoldenCaptureComparator(
      previousComparator,
      theme: 'DARK',
      label: 'HOME_GOLDEN',
    );
    try {
      await tester.pumpWidget(_homeIconFixture(dark: true));
      await tester.pump();
      await expectLater(
        find.byKey(const ValueKey<String>('home-status-icon-family')),
        matchesGoldenFile('goldens/home_status_icons_dark.png'),
      );
    } finally {
      goldenFileComparator = previousComparator;
    }
  });

  testWidgets('Home status icon family matches the light theme golden', (
    tester,
  ) async {
    final previousComparator = goldenFileComparator;
    goldenFileComparator = _HomeGoldenCaptureComparator(
      previousComparator,
      theme: 'LIGHT',
      label: 'HOME_GOLDEN',
    );
    try {
      await tester.pumpWidget(_homeIconFixture(dark: false));
      await tester.pump();
      await expectLater(
        find.byKey(const ValueKey<String>('home-status-icon-family')),
        matchesGoldenFile('goldens/home_status_icons_light.png'),
      );
    } finally {
      goldenFileComparator = previousComparator;
    }
  });

  testWidgets('JEX Signal ten-kind atlas matches the dark golden', (
    tester,
  ) async {
    final previousComparator = goldenFileComparator;
    goldenFileComparator = _HomeGoldenCaptureComparator(
      previousComparator,
      theme: 'DARK',
      label: 'SIGNAL_ATLAS',
    );
    try {
      await tester.pumpWidget(_jexSignalAtlasFixture(dark: true));
      await tester.pump();
      await expectLater(
        find.byKey(const ValueKey<String>('jex-signal-icon-atlas')),
        matchesGoldenFile('goldens/jex_signal_icon_atlas_dark.png'),
      );
    } finally {
      goldenFileComparator = previousComparator;
    }
  });

  testWidgets('JEX Signal ten-kind atlas matches the light golden', (
    tester,
  ) async {
    final previousComparator = goldenFileComparator;
    goldenFileComparator = _HomeGoldenCaptureComparator(
      previousComparator,
      theme: 'LIGHT',
      label: 'SIGNAL_ATLAS',
    );
    try {
      await tester.pumpWidget(_jexSignalAtlasFixture(dark: false));
      await tester.pump();
      await expectLater(
        find.byKey(const ValueKey<String>('jex-signal-icon-atlas')),
        matchesGoldenFile('goldens/jex_signal_icon_atlas_light.png'),
      );
    } finally {
      goldenFileComparator = previousComparator;
    }
  });

  testWidgets('Home metric and action icons fit compact and standard sizes', (
    tester,
  ) async {
    for (final size in <double>[JexLayoutTokens.homeMetricIconGlyphSize, 32]) {
      await tester.pumpWidget(_homeIconFixture(dark: true, glyphSize: size));
      await tester.pump();

      expect(find.byType(JexAnimatedIcon), findsNWidgets(8));
      expect(find.byType(JexHandcraftedGlyph), findsNothing);
      expect(find.byType(JexAnimatedGlyph), findsOneWidget);
      expect(find.byIcon(PhosphorIconsRegular.gear), findsOneWidget);
      final voltageWidget = tester.widget<JexAnimatedIcon>(
        find.byWidgetPredicate(
          (widget) =>
              widget is JexAnimatedIcon &&
              widget.kind == JexAnimatedIconKind.voltage,
        ),
      );
      expect(voltageWidget.size, JexLayoutTokens.homeMetricIconGlyphSize);
      for (final frame in tester.widgetList<JexStatusIconTile>(
        find.byType(JexStatusIconTile),
      )) {
        expect(frame.size, JexLayoutTokens.homeMetricIconFrameSize);
      }
      for (var index = 0; index < 7; index++) {
        final row = find.byKey(ValueKey<String>('home-metric-$index'));
        expect(row, findsOneWidget);
        expect(tester.getSize(row).height, JexLayoutTokens.homeMetricRowHeight);
      }
      expect(
        tester.takeException(),
        isNull,
        reason: 'All Home icons must render at $size dp without overflow.',
      );
    }
  });

  testWidgets(
    'JEX Signal Home glyph family is centered and balanced in both themes',
    (tester) async {
      final previousComparator = goldenFileComparator;
      const metricKinds = <JexAnimatedIconKind>[
        JexAnimatedIconKind.battery,
        JexAnimatedIconKind.hotside,
        JexAnimatedIconKind.voltage,
        JexAnimatedIconKind.adaptive,
        JexAnimatedIconKind.peltier,
        JexAnimatedIconKind.fan,
        JexAnimatedIconKind.speed,
      ];
      try {
        for (final dark in <bool>[true, false]) {
          final boundsByKind = <JexAnimatedIconKind, Rect>{};
          for (final kind in metricKinds) {
            await tester.pumpWidget(
              _homeMetricRasterSurface(kind: kind, dark: dark),
            );
            await tester.pump();
            final tile = find.byKey(
              const ValueKey<String>('home-metric-raster-tile'),
            );
            final boundary = find.byKey(
              const ValueKey<String>('home-metric-raster-boundary'),
            );
            expect(tile, findsOneWidget);
            expect(tester.getSize(tile), const Size(42, 42));
            expect(boundary, findsOneWidget);
            expect(tester.getSize(boundary), const Size(30, 30));
            goldenFileComparator = _HomeMetricRasterComparator(
              Uri.parse('file:///jex_animated_icon_test.dart'),
              kind: kind,
              dark: dark,
              viewportSize: JexLayoutTokens.homeMetricIconGlyphSize,
              boundsByKind: boundsByKind,
            );
            await expectLater(
              boundary,
              matchesGoldenFile(Uri.parse('je-home-metric://${kind.name}')),
            );
          }
          const glyphSize = JexLayoutTokens.homeMetricIconGlyphSize;
          for (final kind in metricKinds) {
            final bounds = boundsByKind[kind]!;
            final spec = JexIconSpec.of(kind);
            // One keyline family: the long side fills the 24-unit grid, the short
            // side stays wide enough to read, and nothing touches the 30 dp edge.
            final longSide = math.max(bounds.width, bounds.height);
            final shortSide = math.min(bounds.width, bounds.height);
            expect(
              longSide,
              inInclusiveRange(18 * glyphSize / jexGlyphGrid, glyphSize - 1),
              reason: kind.name,
            );
            expect(
              shortSide,
              greaterThanOrEqualTo(8 * glyphSize / jexGlyphGrid),
              reason: kind.name,
            );
            expect(bounds.left, greaterThanOrEqualTo(0), reason: kind.name);
            expect(bounds.top, greaterThanOrEqualTo(0), reason: kind.name);
            expect(bounds.right, lessThanOrEqualTo(glyphSize), reason: kind.name);
            expect(bounds.bottom, lessThanOrEqualTo(glyphSize), reason: kind.name);
            expect(
              bounds.center.dx,
              closeTo(glyphSize / 2, 1.2),
              reason: kind.name,
            );
            // The gauge keeps its documented optical centre above the box centre;
            // every other glyph is centred on the grid.
            expect(
              bounds.center.dy,
              closeTo(
                glyphSize / 2 + spec.opticalCentreDy * glyphSize / jexGlyphGrid,
                1.2,
              ),
              reason: kind.name,
            );
          }
          debugPrint(
            'JEX_SIGNAL_HOME_RASTER theme=${dark ? 'dark' : 'light'} '
            '${metricKinds.map((kind) => '${kind.name}:${boundsByKind[kind]!.width.toStringAsFixed(1)}x${boundsByKind[kind]!.height.toStringAsFixed(1)}').join(',')}',
          );
        }
      } finally {
        goldenFileComparator = previousComparator;
      }
      expect(tester.takeException(), isNull);
    },
  );

  test('Voltage bolt is a tall, centred silhouette with no stray relief geometry', () {
    const size = 26.0;
    final bolt = jexVoltageBoltPath(size);
    final bounds = bolt.getBounds();
    // Taller than wide: the 26 dp Home glyph must read as a bolt, not a paper plane.
    expect(bounds.width, lessThan(bounds.height));
    // The contour lives on the 24-unit grid: 10.8 x 18.8 units of ink.
    expect(bounds.width / size, closeTo(10.8 / 24, .0001));
    expect(bounds.height / size, closeTo(18.8 / 24, .0001));
    expect(bounds.center.dx / size, closeTo(.5, .0005));
    expect(bounds.center.dy / size, closeTo(.5, .0005));

    final source = File('lib/jex_animated_icon.dart').readAsStringSync();
    final geometry = File('lib/jex_icon_geometry.dart').readAsStringSync();
    final painterStart = source.indexOf(
      'class _JexIconPainter extends CustomPainter {',
    );
    final painter = source.substring(painterStart);
    final voltageStart = painter.indexOf('void _paintVoltage(');
    final voltageEnd = painter.indexOf('void _drawEdgePulse(');
    expect(voltageStart, isNonNegative);
    expect(voltageEnd, greaterThan(voltageStart));
    final voltage = painter.substring(voltageStart, voltageEnd);
    // The accent climbs the bolt with the selected rail, and an unknown reading stays
    // hollow instead of borrowing the 5V look.
    expect(geometry, contains('Path jexVoltageBoltUnitPath()'));
    expect(
      voltage,
      contains('final bolt = voltageBoltGeometry?.path ?? jexVoltageBoltPath(s);'),
    );
    expect(voltage, contains('ui.Gradient.linear('));
    expect(voltage, contains('if (!valueKnown)'));
    expect(voltage, contains('_drawEdgePulse('));
    expect(source, contains('jexVoltageEdgePulsePath('));
    expect(source, isNot(contains('jexVoltageBoltCorePath')));
    expect(source, isNot(contains('jexVoltageEnergyPulsePath')));
  });

  test('Voltage accents ramp warm to cold and stay distinct from the alarm red', () {
    expect(jexVoltageIndicatorColor('5V'), const Color(0xFFFFB020));
    expect(jexVoltageIndicatorColor('9V'), const Color(0xFF52E6A2));
    expect(jexVoltageIndicatorColor('12V'), const Color(0xFF4D8CFF));
    expect(jexVoltageIndicatorColor('--'), jexVoltageUnknownColor);
    expect(jexVoltageEnergyLevel('--'), 0);
    final rails = <String>['5V', '9V', '12V'];
    expect(
      rails.map(jexVoltageIndicatorColor).toSet(),
      hasLength(3),
      reason: 'each rail keeps its own accent',
    );
    expect(
      jexVoltageIndicatorColor('--'),
      isNot(anyOf(rails.map(jexVoltageIndicatorColor).toList())),
      reason: 'an unknown reading must not look like a live rail',
    );
  });

  testWidgets(
    'Voltage phase loop remains state-gated at the compact Home size',
    (tester) async {
      Widget surface({
        required bool connected,
        required bool known,
        bool disableAnimations = false,
      }) {
        return Directionality(
          textDirection: TextDirection.ltr,
          child: MediaQuery(
            data: MediaQueryData(
              size: const Size(100, 100),
              disableAnimations: disableAnimations,
            ),
            child: SizedBox(
              width: 38,
              height: 38,
              child: Center(
                child: JexAnimatedIcon(
                  kind: JexAnimatedIconKind.voltage,
                  color: const Color(0xFF4D8CFF),
                  size: 26,
                  connected: connected,
                  active: connected && known,
                  valueKnown: known,
                  continuousLoop: true,
                ),
              ),
            ),
          ),
        );
      }

      await tester.pumpWidget(surface(connected: true, known: true));
      expect(tester.binding.transientCallbackCount, greaterThan(0));
      await tester.pump(const Duration(milliseconds: 250));
      expect(tester.binding.transientCallbackCount, greaterThan(0));

      await tester.pumpWidget(surface(connected: false, known: false));
      expect(tester.binding.transientCallbackCount, 0);
      await tester.pump(const Duration(seconds: 2));
      expect(tester.binding.transientCallbackCount, 0);

      await tester.pumpWidget(surface(connected: true, known: false));
      // A reconnect may finish its one-shot state settle; the loop must stay stopped.
      await tester.pump(const Duration(milliseconds: 300));
      expect(tester.binding.transientCallbackCount, 0);

      await tester.pumpWidget(
        surface(connected: true, known: true, disableAnimations: true),
      );
      expect(tester.binding.transientCallbackCount, 0);
      await tester.pumpWidget(const SizedBox.shrink());
      expect(tester.takeException(), isNull);
    },
  );
}

class _HomeGoldenCaptureComparator implements GoldenFileComparator {
  _HomeGoldenCaptureComparator(
    this._delegate, {
    required this.theme,
    this.label = 'HOME_GOLDEN',
  });

  final GoldenFileComparator _delegate;
  final String theme;
  final String label;

  @override
  Uri getTestUri(Uri key, int? version) => _delegate.getTestUri(key, version);

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final encoded = base64Encode(imageBytes);
    print('JE_${label}_${theme}_BEGIN');
    for (var offset = 0; offset < encoded.length; offset += 3000) {
      final end = offset + 3000 < encoded.length
          ? offset + 3000
          : encoded.length;
      print('JE_${label}_${theme}_CHUNK_${offset ~/ 3000}:');
      print(encoded.substring(offset, end));
    }
    print('JE_${label}_${theme}_END');
    return _delegate.compare(imageBytes, golden);
  }

  @override
  Future<void> update(Uri golden, Uint8List imageBytes) {
    return _delegate.update(golden, imageBytes);
  }
}

class _HomeMetricRasterComparator extends LocalFileComparator {
  _HomeMetricRasterComparator(
    super.testFile, {
    required this.kind,
    required this.dark,
    required this.viewportSize,
    required this.boundsByKind,
  });

  final JexAnimatedIconKind kind;
  final bool dark;
  final double viewportSize;
  final Map<JexAnimatedIconKind, Rect> boundsByKind;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    // This comparator consumes the actual Flutter-rendered boundary PNG. Each
    // icon is captured alone, so tile borders and tile background cannot inflate
    // the foreground glyph's measured bounds.
    final codec = await ui.instantiateImageCodec(imageBytes);
    try {
      final frame = await codec.getNextFrame();
      final raster = frame.image;
      try {
        final data = await raster.toByteData(
          format: ui.ImageByteFormat.rawRgba,
        );
        if (data == null) {
          throw StateError('Home metric raster decoding returned no bytes.');
        }
        final bytes = data.buffer.asUint8List(
          data.offsetInBytes,
          data.lengthInBytes,
        );
        var minX = raster.width;
        var minY = raster.height;
        var maxX = -1;
        var maxY = -1;
        for (var y = 0; y < raster.height; y++) {
          for (var x = 0; x < raster.width; x++) {
            final alpha = bytes[(y * raster.width + x) * 4 + 3];
            if (alpha <= 12) continue;
            if (x < minX) minX = x;
            if (x > maxX) maxX = x;
            if (y < minY) minY = y;
            if (y > maxY) maxY = y;
          }
        }

        expect(raster.width, viewportSize.round());
        expect(raster.height, viewportSize.round());
        expect(maxX, greaterThanOrEqualTo(minX));
        expect(maxY, greaterThanOrEqualTo(minY));
        final pixelsPerDp = raster.width / viewportSize;
        final bounds = Rect.fromLTRB(
          minX / pixelsPerDp,
          minY / pixelsPerDp,
          (maxX + 1) / pixelsPerDp,
          (maxY + 1) / pixelsPerDp,
        );
        // Measure each glyph at its production 30 dp viewport; the 42 dp
        // frame is asserted separately so its border cannot inflate glyph bounds.
        boundsByKind[kind] = bounds;
        debugPrint(
          'HOME_PEER_RASTER theme=${dark ? 'dark' : 'light'} dpr=1.0 '
          'kind=${kind.name} viewport=${viewportSize.toStringAsFixed(0)}dp '
          'pixels=${raster.width}x${raster.height} '
          'bounds=${bounds.width.toStringAsFixed(2)}x'
          '${bounds.height.toStringAsFixed(2)}dp '
          'center=${bounds.center.dx.toStringAsFixed(2)},'
          '${bounds.center.dy.toStringAsFixed(2)}',
        );
      } finally {
        raster.dispose();
      }
    } finally {
      codec.dispose();
    }
    return true;
  }
}

Widget _jexSignalAtlasFixture({required bool dark}) {
  const backgroundDark = Color(0xFF0E1520);
  const backgroundLight = Color(0xFFF4F6FA);
  final background = dark ? backgroundDark : backgroundLight;
  final kinds = JexAnimatedIconKind.values;

  Color accent(JexAnimatedIconKind kind) => switch (kind) {
    JexAnimatedIconKind.battery => jexThermalBatteryColor('35°C'),
    JexAnimatedIconKind.hotside => jexHotsideTemperatureColor(
      '38°C',
      hotLimit: 55,
    ),
    JexAnimatedIconKind.voltage => jexVoltageIndicatorColor('12V'),
    JexAnimatedIconKind.adaptive => const Color(0xFFC05BFF),
    JexAnimatedIconKind.peltier => const Color(0xFF18DFFF),
    JexAnimatedIconKind.fan => const Color(0xFF38E3AD),
    JexAnimatedIconKind.speed => const Color(0xFFFFCD38),
    JexAnimatedIconKind.led => const Color(0xFFFFA94A),
    JexAnimatedIconKind.bluetooth => const Color(0xFF4D8CFF),
    JexAnimatedIconKind.generic => const Color(0xFF91A3BA),
  };

  double level(JexAnimatedIconKind kind) => switch (kind) {
    JexAnimatedIconKind.battery => jexThermalBatteryLevel('35°C'),
    JexAnimatedIconKind.hotside => jexTemperatureIndicatorLevel(
      '38°C',
      minC: 30,
      maxC: 55,
      fallback: 0,
    ),
    JexAnimatedIconKind.voltage => jexVoltageEnergyLevel('12V'),
    JexAnimatedIconKind.fan || JexAnimatedIconKind.speed => .72,
    _ => 1.0,
  };

  return MaterialApp(
    theme: dark
        ? ThemeData.dark(useMaterial3: false)
        : ThemeData.light(useMaterial3: false),
    home: Scaffold(
      backgroundColor: background,
      body: MediaQuery(
        data: const MediaQueryData(
          size: Size(360, 208),
          devicePixelRatio: 1,
          disableAnimations: true,
        ),
        child: Center(
          child: RepaintBoundary(
            key: const ValueKey<String>('jex-signal-icon-atlas'),
            child: Container(
              width: 340,
              color: background,
              padding: const EdgeInsets.all(8),
              child: Wrap(
                alignment: WrapAlignment.center,
                spacing: 6,
                runSpacing: 6,
                children: kinds
                    .map((kind) {
                      final tint = accent(kind);
                      final active =
                          kind != JexAnimatedIconKind.bluetooth &&
                          kind != JexAnimatedIconKind.generic;
                      return SizedBox(
                        width: 60,
                        height: 76,
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            JexStatusIconTile(
                              size: 48,
                              accent: tint,
                              lightTheme: !dark,
                              child: JexAnimatedIcon(
                                kind: kind,
                                color: tint,
                                size: 30,
                                connected: true,
                                active: active,
                                continuousLoop: true,
                                valueKnown: true,
                                level: level(kind),
                                voltageLevel: 12,
                                lightTheme: !dark,
                                lightSurfaceColor: background,
                                lightOutlineColor: dark
                                    ? const Color(0xFF75869A)
                                    : const Color(0xFF424B57),
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              kind.name.toUpperCase(),
                              maxLines: 1,
                              overflow: TextOverflow.clip,
                              style: TextStyle(
                                color: dark
                                    ? const Color(0xFFD1D9E5)
                                    : const Color(0xFF34404E),
                                fontSize: 7,
                                fontWeight: FontWeight.w700,
                                letterSpacing: .15,
                              ),
                            ),
                          ],
                        ),
                      );
                    })
                    .toList(growable: false),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

Widget _homeMetricRasterSurface({
  required JexAnimatedIconKind kind,
  required bool dark,
}) {
  const backgroundDark = Color(0xFF101319);
  const backgroundLight = Color(0xFFF4F6F9);
  final background = dark ? backgroundDark : backgroundLight;
  final glyph = _homeMetricRasterGlyph(kind: kind, dark: dark);

  return Directionality(
    textDirection: TextDirection.ltr,
    child: MediaQuery(
      data: const MediaQueryData(
        size: Size(100, 100),
        devicePixelRatio: 1,
        disableAnimations: true,
      ),
      child: ColoredBox(
        color: background,
        child: Center(
          child: SizedBox(
            key: const ValueKey<String>('home-metric-raster-tile'),
            width: JexLayoutTokens.homeMetricIconFrameSize,
            height: JexLayoutTokens.homeMetricIconFrameSize,
            child: Center(
              child: RepaintBoundary(
                key: const ValueKey<String>('home-metric-raster-boundary'),
                child: SizedBox(
                  width: JexLayoutTokens.homeMetricIconGlyphSize,
                  height: JexLayoutTokens.homeMetricIconGlyphSize,
                  child: glyph,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

JexAnimatedIcon _homeMetricRasterGlyph({
  required JexAnimatedIconKind kind,
  required bool dark,
}) {
  const backgroundLight = Color(0xFFF4F6F9);
  Color accent;
  double level = 1;
  bool continuousLoop = true;

  switch (kind) {
    case JexAnimatedIconKind.battery:
      accent = jexThermalBatteryColor('35°C');
      level = jexThermalBatteryLevel('35°C');
      continuousLoop = true;
    case JexAnimatedIconKind.hotside:
      accent = jexHotsideTemperatureColor('38°C', hotLimit: 55);
      level = jexTemperatureIndicatorLevel(
        '38°C',
        minC: 30,
        maxC: 55,
        fallback: 0,
      );
      continuousLoop = false;
    case JexAnimatedIconKind.voltage:
      accent = jexVoltageIndicatorColor('12V');
      level = jexVoltageEnergyLevel('12V');
    case JexAnimatedIconKind.adaptive:
      accent = const Color(0xFFC05BFF);
    case JexAnimatedIconKind.peltier:
      accent = const Color(0xFF18DFFF);
    case JexAnimatedIconKind.fan:
      accent = const Color(0xFF38E3AD);
      level = .72;
    case JexAnimatedIconKind.speed:
      accent = const Color(0xFFFFCD38);
      level = .72;
    case JexAnimatedIconKind.led:
    case JexAnimatedIconKind.bluetooth:
    case JexAnimatedIconKind.generic:
      throw ArgumentError.value(kind, 'kind', 'Not a Home metric icon.');
  }

  return JexAnimatedIcon(
    kind: kind,
    color: accent,
    size: JexLayoutTokens.homeMetricIconGlyphSize,
    connected: true,
    active: true,
    continuousLoop: continuousLoop,
    level: level,
    voltageLevel: 12,
    lightTheme: !dark,
    lightSurfaceColor: backgroundLight,
    lightOutlineColor: dark ? const Color(0xFF737986) : const Color(0xFF40444D),
  );
}

Widget _homeIconFixture({
  required bool dark,
  double glyphSize = JexLayoutTokens.homeMetricIconGlyphSize,
  double voltageGlyphSize = JexLayoutTokens.homeMetricIconGlyphSize,
}) {
  const backgroundDark = Color(0xFF101319);
  const backgroundLight = Color(0xFFF4F6F9);
  final background = dark ? backgroundDark : backgroundLight;
  final headerForeground = dark
      ? const Color(0xFFF7F8FC)
      : const Color(0xFF16181D);

  Widget animated(
    JexAnimatedIconKind kind,
    Color color, {
    double level = 1,
    int voltageLevel = 12,
    bool continuousLoop = true,
  }) {
    return JexAnimatedIcon(
      kind: kind,
      color: color,
      size: kind == JexAnimatedIconKind.voltage ? voltageGlyphSize : glyphSize,
      connected: true,
      active: true,
      continuousLoop: continuousLoop,
      level: level,
      voltageLevel: voltageLevel,
      lightTheme: !dark,
      lightSurfaceColor: backgroundLight,
      lightOutlineColor: dark
          ? const Color(0xFF737986)
          : const Color(0xFF40444D),
    );
  }

  Widget metric(int index, Color accent, Widget glyph) {
    return SizedBox(
      key: ValueKey<String>('home-metric-$index'),
      width: 104,
      height: JexLayoutTokens.homeMetricRowHeight,
      child: Align(
        alignment: Alignment.centerLeft,
        child: SizedBox(
          width: JexLayoutTokens.homeMetricIconColumnWidth,
          height: JexLayoutTokens.homeMetricRowHeight,
          child: Center(
            child: JexStatusIconTile(
              accent: accent,
              lightTheme: !dark,
              size: JexLayoutTokens.homeMetricIconFrameSize,
              child: glyph,
            ),
          ),
        ),
      ),
    );
  }

  final metrics = <Widget>[
    metric(
      0,
      jexThermalBatteryColor('35°C'),
      animated(
        JexAnimatedIconKind.battery,
        jexThermalBatteryColor('35°C'),
        level: jexThermalBatteryLevel('35°C'),
        continuousLoop: true,
      ),
    ),
    metric(
      1,
      jexHotsideTemperatureColor('38°C', hotLimit: 55),
      animated(
        JexAnimatedIconKind.hotside,
        jexHotsideTemperatureColor('38°C', hotLimit: 55),
        level: jexTemperatureIndicatorLevel(
          '38°C',
          minC: 30,
          maxC: 55,
          fallback: 0,
        ),
        continuousLoop: true,
      ),
    ),
    metric(
      2,
      jexVoltageIndicatorColor('12V'),
      animated(
        JexAnimatedIconKind.voltage,
        jexVoltageIndicatorColor('12V'),
        level: jexVoltageEnergyLevel('12V'),
      ),
    ),
    metric(
      3,
      const Color(0xFFC05BFF),
      animated(JexAnimatedIconKind.adaptive, const Color(0xFFC05BFF)),
    ),
    metric(
      4,
      const Color(0xFF18DFFF),
      animated(JexAnimatedIconKind.peltier, const Color(0xFF18DFFF)),
    ),
    metric(
      5,
      const Color(0xFF38E3AD),
      animated(JexAnimatedIconKind.fan, const Color(0xFF38E3AD), level: .72),
    ),
    metric(
      6,
      const Color(0xFFFFCD38),
      animated(JexAnimatedIconKind.speed, const Color(0xFFFFCD38), level: .72),
    ),
  ];

  return MaterialApp(
    theme: dark
        ? ThemeData.dark(useMaterial3: false)
        : ThemeData.light(useMaterial3: false),
    home: Scaffold(
      backgroundColor: background,
      body: MediaQuery(
        data: const MediaQueryData(
          size: Size(360, 800),
          devicePixelRatio: 1,
          disableAnimations: true,
        ),
        child: Center(
          child: RepaintBoundary(
            key: const ValueKey<String>('home-status-icon-family'),
            child: Container(
              width: 104,
              color: background,
              padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    height: 48,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        SizedBox(
                          width: 48,
                          height: 48,
                          child: Center(
                            child: JexAnimatedIcon(
                              kind: JexAnimatedIconKind.bluetooth,
                              color: const Color(0xFF4D8CFF),
                              size: 25,
                              connected: true,
                              active: false,
                            ),
                          ),
                        ),
                        SizedBox(
                          width: 48,
                          height: 48,
                          child: Center(
                            child: JexAnimatedGlyph(
                              icon: PhosphorIconsRegular.gear,
                              color: headerForeground,
                              size: 25,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  ...metrics,
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
