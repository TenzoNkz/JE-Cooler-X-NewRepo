import 'package:flutter_test/flutter_test.dart';
import 'package:je_cooler_x/data/storage/settings_repository.dart';
import 'package:je_cooler_x/ui/screens/settings_pages.dart';
import 'package:material_ui/material_ui.dart';

import '../support/harness.dart';

void main() {
  testWidgets('settings hub opens every section page', (tester) async {
    await pumpJeApp(tester, size: const Size(1080, 4200));
    await openSettings(tester);

    for (final entry in const <String, String>{
      'settings-tile-appearance': 'Appearance',
      'settings-tile-language': 'Language',
      'settings-tile-notifications': 'Notifications',
      'settings-tile-bluetooth': 'Bluetooth',
      'settings-tile-about': 'About',
    }.entries) {
      await tester.tap(find.byKey(Key(entry.key)));
      await tester.pumpAndSettle();
      expect(find.widgetWithText(AppBar, entry.value), findsOneWidget,
          reason: '${entry.key} did not open its page');
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('language page persists the selected language', (tester) async {
    final harness = await pumpJeApp(tester, size: const Size(1080, 4200));
    await openSettings(tester);
    await tester.tap(find.byKey(const Key('settings-tile-language')));
    await tester.pumpAndSettle();

    expect(harness.controller.settings.language, JeLanguage.english);
    await tester.tap(find.text('INDONESIA'));
    await tester.pumpAndSettle();

    expect(harness.controller.settings.language, JeLanguage.indonesia);
    final reloaded = await SettingsRepository(preferences: harness.preferences).load();
    expect(reloaded.language, JeLanguage.indonesia);
  });

  testWidgets('notification switches update each category independently', (tester) async {
    final harness = await pumpJeApp(tester, size: const Size(1080, 4200));
    await openSettings(tester);
    await tester.tap(find.byKey(const Key('settings-tile-notifications')));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Safety'));
    await tester.pumpAndSettle();
    expect(harness.controller.settings.notifySafety, isFalse);
    expect(harness.controller.settings.notifyFirmware, isTrue);
    expect(harness.controller.settings.notifyBluetooth, isTrue);

    // The permission is never requested on its own; the button is explicit.
    expect(find.text('Request notification permission'), findsOneWidget);
  });

  testWidgets('bluetooth page toggles Auto Connect and forgets the known cooler',
      (tester) async {
    final harness = await pumpJeApp(
      tester,
      size: const Size(1080, 4200),
      initialValues: const {'flutter.knownCoolerId': 'AA:BB:CC:DD:EE:FF'},
    );
    await openSettings(tester);
    await tester.tap(find.byKey(const Key('settings-tile-bluetooth')));
    await tester.pumpAndSettle();

    expect(find.text('AA:BB:CC:DD:EE:FF'), findsOneWidget);
    await tester.tap(find.text('Auto Connect'));
    await tester.pumpAndSettle();
    expect(harness.controller.settings.autoConnect, isTrue);

    await tester.tap(find.text('Forget'));
    await tester.pumpAndSettle();
    expect(find.text('No cooler remembered yet'), findsOneWidget);
    expect(await harness.controller.knownCoolerId(), isNull);
  });

  testWidgets('about page states the honest identity status', (tester) async {
    await pumpJeApp(tester, size: const Size(1080, 4200));
    await openSettings(tester);
    await tester.tap(find.byKey(const Key('settings-tile-about')));
    await tester.pumpAndSettle();

    expect(find.text('JE Cooler X'), findsOneWidget);
    expect(find.text('NOT IMPLEMENTED'), findsOneWidget);
    expect(find.text('com.horizontalzzz.jexfyz'), findsOneWidget);
    expect(find.textContaining('Trusted owner enrollment'), findsOneWidget);
    expect(find.text('Open source licences'), findsOneWidget);
  });

  testWidgets('settings pages stay overflow-free at 320dp and 200% text', (tester) async {
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await pumpJeApp(tester, size: const Size(960, 3000));
    await openSettings(tester);

    for (final key in const [
      'settings-tile-appearance',
      'settings-tile-language',
      'settings-tile-notifications',
      'settings-tile-bluetooth',
      'settings-tile-about',
    ]) {
      final tile = find.byKey(Key(key));
      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();
      await tester.tap(tile);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: '$key overflowed');
      await tester.pageBack();
      await tester.pumpAndSettle();
    }
  });

  testWidgets('About keeps the owner version name next to the version', (
    tester,
  ) async {
    await pumpJeApp(tester, size: const Size(1080, 4200));
    await openSettings(tester);
    await tester.tap(find.byKey(const Key('settings-tile-about')));
    await tester.pumpAndSettle();

    expect(find.text('Telegram @horizontalzzz'), findsOneWidget);
    expect(find.text('VERSION NAME'), findsOneWidget);
    expect(find.text(AboutSettingsPage.appVersion), findsOneWidget);
  });
}
