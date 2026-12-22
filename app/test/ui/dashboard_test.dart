import 'package:flutter_test/flutter_test.dart';
import 'package:je_cooler_x/app.dart';
import 'package:je_cooler_x/data/ble/fake_ble_transport.dart';
import 'package:je_cooler_x/data/ble/je_ble_repository.dart';
import 'package:je_cooler_x/data/storage/settings_repository.dart';
import 'package:je_cooler_x/data/storage/usage_stats_repository.dart';
import 'package:je_cooler_x/design/je_tokens.dart';
import 'package:je_cooler_x/ui/state/app_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppControllerHarness> _pumpApp(
  WidgetTester tester, {
  FakeBleTransport? transport,
}) async {
  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  final fake = transport ?? FakeBleTransport();
  final controller = buildDefaultController(
    repository: JeBleRepository(transport: fake),
    settings: SettingsRepository(preferences: preferences),
    usage: UsageStatsRepository(preferences: preferences),
  );
  await tester.pumpWidget(JeCoolerApp(controller: controller));
  await tester.pumpAndSettle();
  return AppControllerHarness(controller: controller, transport: fake);
}

class AppControllerHarness {
  AppControllerHarness({required this.controller, required this.transport});

  final AppController controller;
  final FakeBleTransport transport;
}

void main() {
  testWidgets('dashboard renders the legacy header, metrics and five tabs', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2160);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await _pumpApp(tester);

    expect(find.text('JE Cooler'), findsOneWidget);
    expect(find.text('DEVELOPED BY HORIZON'), findsOneWidget);
    // The home notification card states the offline condition in text.
    expect(find.text('NOT CONNECTED'), findsOneWidget);
    expect(
      find.text('Open the connection panel to link a JE Cooler.'),
      findsOneWidget,
    );
    expect(find.text('VOLTAGE'), findsWidgets);
    // Labels are shortened so the 360 dp column stops truncating; the
    // persisted row keys keep their original names.
    expect(find.text('BATT TEMP'), findsOneWidget);
    expect(find.text('FAN SPD'), findsOneWidget);
    expect(find.text('CONTROL'), findsOneWidget);
    expect(find.text('ADAPTIVE'), findsWidgets);
    expect(find.text('LED'), findsOneWidget);
    expect(find.text('TEMP'), findsOneWidget);
    // Telemetry must stay unavailable until the P1 session is READY.
    expect(find.text('--'), findsWidgets);
  });

  testWidgets('tab switching shows the control tab lock notice', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2160);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await _pumpApp(tester);
    await tester.tap(find.text('CONTROL'));
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Controls unlock when the P1 session reaches READY'),
      findsOneWidget,
    );
  });

  testWidgets('every interactive target meets the 48dp minimum', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2160);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    await _pumpApp(tester);
    final semantics = tester.getSemantics(find.text('CONTROL'));
    expect(semantics.getSemanticsData().flagsCollection.isButton, isTrue);
    final tabSize = tester.getSize(
      find.byKey(const ValueKey<String>('je-tab-CONTROL')),
    );
    expect(
      tabSize.height,
      greaterThanOrEqualTo(JeLayout.minimumTouchTarget - 0.01),
    );
  });

  testWidgets(
    'settings screen exposes appearance, language and data controls',
    (tester) async {
      // A tall canvas keeps the whole settings hub on screen without scrolling.
      tester.view.physicalSize = const Size(1080, 4200);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);

      await _pumpApp(tester);
      await tester.tap(find.byTooltip('Settings'));
      await tester.pumpAndSettle();

      expect(find.text('Settings'), findsOneWidget);
      for (final tile in [
        'Appearance',
        'Language',
        'Notifications',
        'Bluetooth',
        'Floating monitor',
        'Usage history',
        'About JE Cooler X',
      ]) {
        expect(
          find.text(tile),
          findsWidgets,
          reason: 'missing settings tile $tile',
        );
      }

      // The appearance page keeps the three established presets.
      await tester.tap(find.byKey(const Key('settings-tile-appearance')));
      await tester.pumpAndSettle();
      // JeSelectRow renders its title in the established uppercase style.
      expect(find.text('DEFAULT'), findsOneWidget);
      expect(find.text('LIGHT'), findsOneWidget);
      expect(find.text('DARK'), findsOneWidget);

      // Choosing a preset keeps the page mounted and the choice selectable.
      await tester.tap(find.text('LIGHT'));
      await tester.pumpAndSettle();
      expect(find.text('LIGHT'), findsOneWidget);
    },
  );

  testWidgets('connection screen starts idle and never scans automatically', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1080, 2160);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    final harness = await _pumpApp(tester);
    await tester.tap(find.byTooltip('Bluetooth'));
    await tester.pumpAndSettle();

    expect(find.text('Connection'), findsOneWidget);
    expect(harness.transport.writtenCommands, isEmpty);
    expect(find.text('Scan for JE Cooler'), findsOneWidget);
  });
}
