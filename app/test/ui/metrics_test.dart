import 'package:flutter_test/flutter_test.dart';
import 'package:je_cooler_x/design/je_metrics.dart';
import 'package:je_cooler_x/design/widgets/je_instruments.dart';
import 'package:material_ui/material_ui.dart';

import '../support/harness.dart';

/// Proves that the 360 dp design canvas scales uniformly instead of being
/// pinned, and that no widget keeps a hard-coded dimension.
void main() {
  // Load before any widget tree exists: the font load schedules a system-font
  // frame, which would otherwise outlive the first test's tree.
  setUpAll(loadJeFonts);

  group('JeMetrics', () {
    test('clamps the scale to the phone range', () {
      expect(JeMetrics.scaleFor(320), 1.0);
      expect(JeMetrics.scaleFor(360), 1.0);
      expect(JeMetrics.scaleFor(412), closeTo(412 / 360, 1e-9));
      expect(JeMetrics.scaleFor(430), JeMetrics.maxScale);
      expect(JeMetrics.scaleFor(600), JeMetrics.maxScale);
      expect(JeMetrics.scaleFor(900), JeMetrics.maxScale);
    });

    test('scales geometry and type by the same factor', () {
      const metrics = JeMetrics(
        scale: 1.16,
        width: 417.6,
        child: SizedBox.shrink(),
      );
      expect(metrics.dp(45), closeTo(52.2, 1e-9));
      expect(metrics.font(18.5), closeTo(21.46, 1e-9));
      expect(metrics.dp(45) / metrics.font(45), 1.0);
    });
  });

  for (final width in <double>[320, 360, 412, 430]) {
    testWidgets('home telemetry keeps its proportions at ${width.toInt()} dp', (
      tester,
    ) async {
      await pumpJeApp(
        tester,
        size: Size(width * 3, 800 * 3),
        devicePixelRatio: 3,
      );
      final scale = JeMetrics.scaleFor(width);

      // The home telemetry uses the instrument row, whose frame carries the
      // glyph and whose minimum height keeps the predecessor rhythm.
      final row = tester.getSize(find.byType(JeInstrumentRow).first);
      expect(row.height, greaterThanOrEqualTo(41 * scale - 0.01));

      final tile = tester.getSize(find.byType(JeInstrumentFrame).first);
      expect(tile.width, closeTo(42 * scale, 0.01));
      expect(tile.height, closeTo(42 * scale, 0.01));
    });
  }
}
