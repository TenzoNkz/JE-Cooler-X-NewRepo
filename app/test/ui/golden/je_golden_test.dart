import 'package:flutter_test/flutter_test.dart';
import 'package:je_cooler_x/data/storage/settings_repository.dart';
import 'package:material_ui/material_ui.dart';

import '../../support/harness.dart';

/// Layout goldens for the master canvas.
///
/// They pin geometry, spacing and the shell chrome across themes and tabs.
/// Text renders with the test font, so these catch layout drift rather than
/// typography.
void main() {
  for (final appearance in JeAppearance.values) {
    testWidgets('golden: dashboard in ${appearance.name} appearance', (tester) async {
      await pumpJeApp(
        tester,
        devicePixelRatio: 1,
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
      await pumpJeApp(tester, devicePixelRatio: 1);
      await tester.tap(find.byKey(ValueKey<String>('je-tab-$tab')));
      await tester.pumpAndSettle();
      await expectLater(
        find.byType(MaterialApp),
        matchesGoldenFile('goldens/tab_${tab.toLowerCase()}.png'),
      );
    });
  }

  testWidgets('golden: ready session shell', (tester) async {
    final harness = await pumpJeApp(tester, devicePixelRatio: 1);
    await connectCooler(tester, harness);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/session_ready.png'),
    );
  });

  testWidgets('golden: settings hub', (tester) async {
    await pumpJeApp(tester, size: const Size(360, 1400), devicePixelRatio: 1);
    await openSettings(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/settings_hub.png'),
    );
  });
}
