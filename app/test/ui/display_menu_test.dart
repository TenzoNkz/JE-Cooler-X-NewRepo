import 'package:flutter_test/flutter_test.dart';
import 'package:je_cooler_x/data/storage/settings_repository.dart';
import 'package:je_cooler_x/design/widgets/je_widgets.dart';
import 'package:material_ui/material_ui.dart';

import '../support/harness.dart';

Future<void> _openDisplayMenu(WidgetTester tester) async {
  await openSettings(tester);
  final tile = find.byKey(const Key('settings-tile-display-menu'));
  await tester.scrollUntilVisible(
    tile,
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pumpAndSettle();
  await tester.tap(tile);
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('display menu lists every home row as a switch', (tester) async {
    await pumpJeApp(tester, size: const Size(1080, 4200));
    await _openDisplayMenu(tester);

    expect(find.text('Display menu'), findsWidgets);
    expect(find.text('All 7 rows visible'), findsOneWidget);
    for (final row in JeSettings.homeRows) {
      expect(find.widgetWithText(JeSwitchRow, row), findsOneWidget,
          reason: 'missing display switch for $row');
    }
  });

  testWidgets('hiding a row removes it from the dashboard and persists', (tester) async {
    final harness = await pumpJeApp(tester, size: const Size(1080, 4200));
    await _openDisplayMenu(tester);

    await tester.tap(find.widgetWithText(JeSwitchRow, 'FAN'));
    await tester.pumpAndSettle();
    expect(harness.controller.settings.hiddenHomeRows, contains('FAN'));
    expect(find.text('1 of 7 rows hidden'), findsOneWidget);

    // The dashboard honours the choice once the sheet and settings close.
    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();
    expect(find.text('FAN'), findsNothing);
    expect(find.text('FAN SPEED'), findsOneWidget);

    final reloaded = await SettingsRepository(preferences: harness.preferences).load();
    expect(reloaded.hiddenHomeRows, contains('FAN'));
  });

  testWidgets('the last visible row cannot be hidden', (tester) async {
    final harness = await pumpJeApp(tester, size: const Size(1080, 4200));
    final everythingButFan = JeSettings.homeRows.where((row) => row != 'FAN').toSet();
    await harness.controller.updateSettings(
      harness.controller.settings.copyWith(hiddenHomeRows: everythingButFan),
    );
    await tester.pumpAndSettle();

    await _openDisplayMenu(tester);
    await tester.tap(find.widgetWithText(JeSwitchRow, 'FAN'));
    await tester.pumpAndSettle();

    // The toggle is refused, so FAN stays visible and the guard message is shown.
    expect(harness.controller.settings.hiddenHomeRows.length, everythingButFan.length);
    expect(harness.controller.settings.showsHomeRow('FAN'), isTrue);
    expect(find.text('The last visible row cannot be hidden.'), findsOneWidget);
  });

  testWidgets('display menu stays overflow-free at 320dp and 200% text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await pumpJeApp(tester, size: const Size(960, 3000));
    await _openDisplayMenu(tester);
    expect(tester.takeException(), isNull);
  });
}
