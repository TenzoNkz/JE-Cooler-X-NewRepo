import 'package:flutter/semantics.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:je_cooler_x/app.dart';
import 'package:je_cooler_x/data/ble/fake_ble_transport.dart';
import 'package:je_cooler_x/data/ble/je_ble_repository.dart';
import 'package:je_cooler_x/data/storage/settings_repository.dart';
import 'package:je_cooler_x/data/storage/usage_stats_repository.dart';
import 'package:je_cooler_x/design/widgets/je_animated_icon.dart';
import 'package:je_cooler_x/design/widgets/je_controls.dart';
import 'package:je_cooler_x/domain/models.dart';
import 'package:je_cooler_x/ui/state/app_controller.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

const BleDeviceInfo _cooler = BleDeviceInfo(
  name: 'JE Cooler',
  address: 'AA:BB:CC:DD:EE:FF',
  rssi: -52,
);

class _Harness {
  _Harness({required this.controller, required this.transport});

  final AppController controller;
  final FakeBleTransport transport;
}

Future<_Harness> _pumpApp(
  WidgetTester tester, {
  Size size = const Size(1080, 2160),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues({});
  final preferences = await SharedPreferences.getInstance();
  final transport = FakeBleTransport(devices: const <BleDeviceInfo>[_cooler]);
  final controller = buildDefaultController(
    repository: JeBleRepository(transport: transport),
    settings: SettingsRepository(preferences: preferences),
    usage: UsageStatsRepository(preferences: preferences),
  );
  await tester.pumpWidget(JeCoolerApp(controller: controller));
  await tester.pumpAndSettle();
  return _Harness(controller: controller, transport: transport);
}

Future<void> _connect(WidgetTester tester, _Harness harness) async {
  await harness.controller.connect(_cooler);
  await tester.pumpAndSettle();
  expect(harness.controller.state.sessionReady, isTrue);
}

Future<void> _openTab(WidgetTester tester, String label) async {
  await tester.tap(find.byKey(ValueKey<String>('je-tab-$label')));
  await tester.pumpAndSettle();
}

Finder _rowTitle(String title) =>
    find.descendant(of: find.byType(JeToggleRow), matching: find.text(title));

/// Scrolls the target into the tab viewport and taps it, then drains the P1 ACK
/// timeout timer so the test cannot finish with a pending timer.
Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
  await tester.pump(const Duration(seconds: 4));
  await tester.pumpAndSettle();
}

void main() {
  group('animated icon policy', () {
    test('generic and bluetooth glyphs never animate', () {
      for (final kind in <JeAnimatedIconKind>[
        JeAnimatedIconKind.generic,
        JeAnimatedIconKind.bluetooth,
      ]) {
        expect(
          jeIconAnimationPermitted(
            connected: true,
            kind: kind,
            stateActive: true,
          ),
          isFalse,
        );
      }
    });

    test('status glyphs need a connected session and a known active state', () {
      expect(
        jeIconAnimationPermitted(
          connected: false,
          kind: JeAnimatedIconKind.fan,
          stateActive: true,
        ),
        isFalse,
      );
      expect(
        jeIconAnimationPermitted(
          connected: true,
          kind: JeAnimatedIconKind.fan,
          stateActive: false,
        ),
        isFalse,
      );
      expect(
        jeIconAnimationPermitted(
          connected: true,
          kind: JeAnimatedIconKind.fan,
          stateActive: true,
        ),
        isTrue,
      );
    });

    test('reduced motion always disables animation', () {
      expect(
        jeIconAnimationPermitted(
          connected: true,
          kind: JeAnimatedIconKind.fan,
          stateActive: true,
          reduceMotion: true,
        ),
        isFalse,
      );
    });

    test('speed follows real telemetry instead of a decorative cycle', () {
      expect(
        jeIconAnimationPermitted(
          connected: true,
          kind: JeAnimatedIconKind.speed,
          stateActive: true,
          level: 0,
        ),
        isFalse,
      );
      expect(
        jeIconAnimationPermitted(
          connected: true,
          kind: JeAnimatedIconKind.speed,
          stateActive: true,
          level: 0.7,
        ),
        isTrue,
      );
    });

    test(
      'rail level and peltier intensity stay bounded presentation values',
      () {
        expect(jeVoltageVisualLevel('5V'), 5);
        expect(jeVoltageVisualLevel('12v'), 12);
        expect(jeVoltageVisualLevel('--'), 5);
        expect(jePeltierVisualIntensity(12), 1.0);
        expect(
          jePeltierVisualIntensity(5),
          lessThan(jePeltierVisualIntensity(9)),
        );
      },
    );
  });

  testWidgets('reduced motion keeps the indicator static', (tester) async {
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Center(
            child: JeAnimatedIcon(
              kind: JeAnimatedIconKind.fan,
              connected: true,
              active: true,
              level: 1,
            ),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 120));
    expect(tester.binding.transientCallbackCount, 0);
  });

  testWidgets('connected indicators animate while the session is active', (
    tester,
  ) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: JeAnimatedIcon(
            kind: JeAnimatedIconKind.fan,
            connected: true,
            active: true,
            level: 1,
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 60));
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pumpAndSettle();
  });

  testWidgets('voltage tab lists every rail and sends the exact lock command', (
    tester,
  ) async {
    final harness = await _pumpApp(tester);
    await _connect(tester, harness);
    await _openTab(tester, 'VOLTAGE');

    for (final rail in <String>['5V', '9V', '12V', '15V', '20V']) {
      expect(find.text('$rail RAIL'), findsOneWidget);
    }

    await _tapVisible(tester, find.text('15V RAIL'));
    expect(harness.transport.writtenCommands, contains('VOLTAGE_LOCK:15V'));
  });

  testWidgets(
    'control tab sends the exact fan, peltier and fan-speed commands',
    (tester) async {
      final harness = await _pumpApp(tester);
      await _connect(tester, harness);
      await _openTab(tester, 'CONTROL');

      expect(_rowTitle('PELTIER'), findsOneWidget);
      expect(_rowTitle('FAN'), findsOneWidget);

      await _tapVisible(tester, _rowTitle('FAN'));
      expect(harness.transport.writtenCommands, contains('FAN:ON'));

      await _tapVisible(tester, _rowTitle('PELTIER'));
      expect(harness.transport.writtenCommands, contains('PELTIER:ON'));

      await _tapVisible(tester, find.byType(Slider));
      await tester.drag(find.byType(Slider), const Offset(60, 0));
      await tester.pumpAndSettle();
      expect(
        harness.transport.writtenCommands
            .where((command) => command.startsWith('FANSPEED:'))
            .length,
        greaterThan(0),
      );
    },
  );

  testWidgets(
    'adaptive and LED choices send the exact profile and effect commands',
    (tester) async {
      final harness = await _pumpApp(tester);
      await _connect(tester, harness);

      await _openTab(tester, 'ADAPTIVE');
      await _tapVisible(tester, _rowTitle('ADAPTIVE MODE'));
      expect(harness.transport.writtenCommands, contains('ADAPTIVE:ON'));

      await _tapVisible(tester, find.text('PERFORMANCE'));
      expect(
        harness.transport.writtenCommands,
        contains('ADAPTIVE_PROFILE:PERFORMANCE'),
      );

      await _openTab(tester, 'LED');
      await _tapVisible(tester, _rowTitle('RGB LIGHTING'));
      expect(harness.transport.writtenCommands, contains('RGB:ON'));

      await _tapVisible(tester, find.text('PULSE'));
      expect(harness.transport.writtenCommands, contains('MODE:PULSE'));
    },
  );

  testWidgets('temperature tab keeps firmware values and the identity notice', (
    tester,
  ) async {
    final harness = await _pumpApp(tester);
    await _connect(tester, harness);
    await _openTab(tester, 'TEMP');

    expect(find.text('HOT SIDE'), findsWidgets);
    expect(find.text('BATTERY'), findsWidgets);
    expect(find.textContaining('Official'), findsWidgets);
  });

  testWidgets('rows expose their state to screen readers', (tester) async {
    final handle = tester.ensureSemantics();
    final harness = await _pumpApp(tester);
    await _connect(tester, harness);
    await _openTab(tester, 'CONTROL');

    final data = tester
        .getSemantics(find.bySemanticsLabel('Fan, Cooling airflow'))
        .getSemanticsData();
    expect(data.label, 'Fan, Cooling airflow');
    expect(data.hasAction(SemanticsAction.tap), isTrue);
    // The state is also stated in text so it never depends on color alone.
    expect(find.text('OFF'), findsWidgets);
    handle.dispose();
  });

  testWidgets(
    'every tab stays overflow-free on a compact 320dp canvas at 200% text',
    (tester) async {
      final harness = await _pumpApp(tester, size: const Size(960, 1920));
      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      await _connect(tester, harness);
      await tester.pumpAndSettle();

      for (final tab in <String>[
        'VOLTAGE',
        'CONTROL',
        'ADAPTIVE',
        'LED',
        'TEMP',
      ]) {
        await _openTab(tester, tab);
        expect(tester.takeException(), isNull, reason: 'tab $tab overflowed');
      }
    },
  );
}
