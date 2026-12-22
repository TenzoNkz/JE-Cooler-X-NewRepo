import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:je_cooler_x/app.dart';
import 'package:je_cooler_x/data/ble/fake_ble_transport.dart';
import 'package:je_cooler_x/data/ble/je_ble_repository.dart';
import 'package:je_cooler_x/data/storage/settings_repository.dart';
import 'package:je_cooler_x/data/storage/usage_stats_repository.dart';
import 'package:je_cooler_x/domain/models.dart';
import 'package:je_cooler_x/ui/state/app_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

const BleDeviceInfo testCooler = BleDeviceInfo(
  name: 'JE Cooler',
  address: 'AA:BB:CC:DD:EE:FF',
  rssi: -52,
);

class JeHarness {
  JeHarness({
    required this.controller,
    required this.transport,
    required this.preferences,
  });

  final AppController controller;
  final FakeBleTransport transport;
  final SharedPreferences preferences;
}

bool _fontsLoaded = false;

/// Loads the bundled Roboto instances so widget tests and goldens draw real
/// text instead of the placeholder test font.
Future<void> loadJeFonts() async {
  if (_fontsLoaded) return;
  final manifest = await rootBundle.loadString('FontManifest.json');
  for (final entry in (json.decode(manifest) as List<dynamic>)) {
    final family = entry['family'] as String;
    final loader = FontLoader(family);
    for (final font in (entry['fonts'] as List<dynamic>)) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }
    await loader.load();
  }
  _fontsLoaded = true;
}

/// Boots the real app with the fake transport and in-memory preferences.
///
/// The default is a 1080p phone surface: 1080 x 2400 physical pixels at a
/// device pixel ratio of 3, which is a 360 x 800 dp logical canvas. Sizing the
/// view in physical pixels without dividing by the ratio would render a
/// 1080 dp canvas and misrepresent every layout.
Future<JeHarness> pumpJeApp(
  WidgetTester tester, {
  Size size = const Size(1080, 2400),
  double devicePixelRatio = 3,
  Map<String, Object> initialValues = const <String, Object>{},
  List<BleDeviceInfo> devices = const <BleDeviceInfo>[testCooler],
}) async {
  await loadJeFonts();
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = devicePixelRatio;
  addTearDown(tester.view.reset);

  SharedPreferences.setMockInitialValues(initialValues);
  final preferences = await SharedPreferences.getInstance();
  final transport = FakeBleTransport(devices: devices);
  final controller = buildDefaultController(
    repository: JeBleRepository(transport: transport),
    settings: SettingsRepository(preferences: preferences),
    usage: UsageStatsRepository(preferences: preferences),
  );
  await tester.pumpWidget(JeCoolerApp(controller: controller));
  await tester.pumpAndSettle();
  return JeHarness(
    controller: controller,
    transport: transport,
    preferences: preferences,
  );
}

Future<void> connectCooler(WidgetTester tester, JeHarness harness) async {
  await harness.controller.connect(testCooler);
  await tester.pumpAndSettle();
}

/// Opens the settings hub from the dashboard gear.
Future<void> openSettings(WidgetTester tester) async {
  await tester.tap(find.byTooltip('Settings'));
  await tester.pumpAndSettle();
}

/// Seeds usage history in the repository's own `session|timestamp|metric|value` form.
Map<String, Object> usageSamples(List<UsageSampleSeed> seeds) {
  final now = DateTime.now().millisecondsSinceEpoch;
  return {
    'flutter.samples': seeds
        .map((seed) =>
            '${seed.sessionId}|${now - seed.minutesAgo * 60000}|${seed.metric}|${seed.value}')
        .toList(),
  };
}

class UsageSampleSeed {
  const UsageSampleSeed({
    required this.metric,
    required this.value,
    required this.minutesAgo,
    this.sessionId = 1,
  });

  final String metric;
  final String value;
  final int minutesAgo;
  final int sessionId;
}
