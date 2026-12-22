import 'package:flutter_test/flutter_test.dart';
import 'package:je_cooler_x/data/storage/settings_repository.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/harness.dart';

/// Layout goldens for the master canvas.
///
/// They pin geometry, spacing and the shell chrome across themes and tabs.
/// Surfaces are 1080p phone renders (1080 x 2400 at DPR 3 = 360 x 800 dp) with
/// the bundled Roboto loaded, so these catch both layout drift and typography.
void main() {
  for (final appearance in JeAppearance.values) {
    testWidgets('golden: dashboard in ${appearance.name} appearance', (tester) async {
      await pumpJeApp(
        tester,
        devicePixelRatio: 3,
        initialValues: {'flutter.appearance': appearance.name},
      );
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/dashboard_${appearance.name}.png'),
      );
    });
  }

  for (final tab in const ['CONTROL', 'ADAPTIVE', 'LED', 'TEMP', 'VOLTAGE']) {
    testWidgets('golden: $tab tab', (tester) async {
      await pumpJeApp(tester, devicePixelRatio: 3);
      await tester.tap(find.byKey(ValueKey<String>('je-tab-$tab')));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/tab_${tab.toLowerCase()}.png'),
      );
    });
  }

  testWidgets('golden: 412 dp phone keeps the same proportions', (
    tester,
  ) async {
    await pumpJeApp(
      tester,
      size: const Size(1236, 2676),
      devicePixelRatio: 3,
    );
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/dashboard_412dp.png'),
    );
  });

  testWidgets('golden: ready session shell', (tester) async {
    final harness = await pumpJeApp(tester, devicePixelRatio: 3);
    await connectCooler(tester, harness);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/session_ready.png'),
    );
  });

  testWidgets('golden: settings hub', (tester) async {
    await pumpJeApp(
      tester,
      size: const Size(1080, 4200),
      devicePixelRatio: 3,
    );
    await openSettings(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/settings_hub.png'),
    );
  });
}
