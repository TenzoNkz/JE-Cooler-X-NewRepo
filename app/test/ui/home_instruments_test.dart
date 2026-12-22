import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:je_cooler_x/design/widgets/je_instruments.dart';
import 'package:material_ui/material_ui.dart';

import '../support/harness.dart';

/// Guards the instrument vocabulary against the two failures that made the
/// previous dashboard read as a generic app: labels that truncate on a narrow
/// phone, and readings that carry no magnitude.
void main() {
  for (final width in <double>[320, 360, 412]) {
    testWidgets('home telemetry never truncates a label at ${width.toInt()} dp', (
      tester,
    ) async {
      await pumpJeApp(
        tester,
        size: Size(width * 3, 800 * 3),
        devicePixelRatio: 3,
      );

      expect(tester.takeException(), isNull);

      for (final label in <String>[
        'BATT TEMP',
        'HOT SIDE',
        'VOLTAGE',
        'ADAPTIVE',
        'PELTIER',
        'FAN',
        'FAN SPD',
      ]) {
        final finder = find.descendant(
          of: find.byType(JeInstrumentRow),
          matching: find.text(label),
        );
        expect(finder, findsOneWidget, reason: '$label missing at $width dp');
        final paragraph = tester.renderObject<RenderParagraph>(finder);
        expect(
          paragraph.didExceedMaxLines,
          isFalse,
          reason: '$label truncated at $width dp',
        );
      }
    });
  }

  testWidgets('every reading carries an instrument, not just text', (
    tester,
  ) async {
    await pumpJeApp(tester, size: const Size(1080, 2400), devicePixelRatio: 3);

    expect(find.byType(JeInstrumentRow), findsNWidgets(7));
    expect(find.byType(JeInstrumentFrame), findsNWidgets(7));
    // Battery, hot side and voltage carry a magnitude scale; fan speed an arc;
    // the three binary readings a lamp.
    expect(find.byType(JeScaleBar), findsNWidgets(2));
    expect(find.byType(JeLimitBar), findsOneWidget);
    expect(find.byType(JeArcGauge), findsOneWidget);
    expect(find.byType(JeStateLamp), findsNWidgets(3));
  });

  testWidgets('the frame stays neutral while the reading carries the colour', (
    tester,
  ) async {
    await pumpJeApp(tester, size: const Size(1080, 2400), devicePixelRatio: 3);

    final frames = tester.widgetList<JeInstrumentFrame>(
      find.byType(JeInstrumentFrame),
    );
    // Seven different state colours, one frame treatment: the rainbow-box look
    // is what the neutral frames remove.
    final accents = frames.map((f) => f.accent).toSet();
    expect(accents.length, greaterThan(3));
    // Every reading uses the same frame geometry; only the glyph differs.
    expect(frames.map((f) => f.size).toSet(), <double>{42});
  });

  testWidgets('an unavailable reading is shown as unavailable, not as zero', (
    tester,
  ) async {
    await pumpJeApp(tester, size: const Size(1080, 2400), devicePixelRatio: 3);

    // Nothing is connected, so every numeric reading is unavailable and the
    // indicators must be empty rather than filled with an invented value.
    expect(find.text('--'), findsWidgets);
    final arcs = tester.widgetList<JeArcGauge>(find.byType(JeArcGauge));
    expect(arcs.every((a) => a.value == 0), isTrue);
    final scales = tester.widgetList<JeScaleBar>(find.byType(JeScaleBar));
    expect(scales.any((s) => s.level == 0), isTrue);
  });

  testWidgets('the trend card refuses to invent history', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: SizedBox(
            width: 360,
            child: JeTrendCard(values: [], color: Color(0xFF38E3AD)),
          ),
        ),
      ),
    );

    expect(find.text('Not enough history yet'), findsOneWidget);
    expect(find.text('--'), findsOneWidget);
  });
}
