import 'package:flutter_test/flutter_test.dart';
import 'package:je_cooler_x/app.dart';
import 'package:je_cooler_x/data/ble/fake_ble_transport.dart';
import 'package:je_cooler_x/data/ble/je_ble_repository.dart';
import 'package:je_cooler_x/data/storage/settings_repository.dart';
import 'package:je_cooler_x/data/storage/usage_stats_repository.dart';
import 'package:je_cooler_x/domain/models.dart';
import 'package:je_cooler_x/ui/state/app_controller.dart';
import 'package:material_ui/material_ui.dart';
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

/// Boots the real app with the fake transport and in-memory preferences.
Future<JeHarness> pumpJeApp(
  WidgetTester tester, {
  Size size = const Size(1080, 2160),
  double devicePixelRatio = 3,
  Map<String, Object> initialValues = const <String, Object>{},
  List<BleDeviceInfo> devices = const <BleDeviceInfo>[testCooler],
}) async {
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
