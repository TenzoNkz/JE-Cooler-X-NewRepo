import 'package:flutter_test/flutter_test.dart';
import 'package:je_cooler_x/data/storage/settings_repository.dart';
import 'package:je_cooler_x/data/storage/usage_stats_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SettingsRepository', () {
    test('returns documented defaults', () async {
      SharedPreferences.setMockInitialValues({});
      final repository = SettingsRepository(preferences: await SharedPreferences.getInstance());
      final settings = await repository.load();
      expect(settings.language, JeLanguage.english);
      expect(settings.appearance, JeAppearance.defaultAppearance);
      expect(settings.notifySafety, isTrue);
      expect(settings.notifyFirmware, isTrue);
      expect(settings.notifyBluetooth, isTrue);
      expect(settings.autoConnect, isFalse);
    });

    test('round-trips every setting', () async {
      SharedPreferences.setMockInitialValues({});
      final repository = SettingsRepository(preferences: await SharedPreferences.getInstance());
      await repository.save(const JeSettings(
        language: JeLanguage.indonesia,
        appearance: JeAppearance.light,
        notifySafety: false,
        notifyFirmware: false,
        notifyBluetooth: false,
        autoConnect: true,
      ));
      final settings = await repository.load();
      expect(settings.language, JeLanguage.indonesia);
      expect(settings.appearance, JeAppearance.light);
      expect(settings.notifySafety, isFalse);
      expect(settings.autoConnect, isTrue);
    });

    test('falls back to defaults for unknown stored values', () async {
      SharedPreferences.setMockInitialValues({
        'language': 'KLINGON',
        'appearance': 'NEON',
      });
      final repository = SettingsRepository(preferences: await SharedPreferences.getInstance());
      final settings = await repository.load();
      expect(settings.language, JeLanguage.english);
      expect(settings.appearance, JeAppearance.defaultAppearance);
    });

    test('persists and forgets the known cooler id', () async {
      SharedPreferences.setMockInitialValues({});
      final repository = SettingsRepository(preferences: await SharedPreferences.getInstance());
      expect(await repository.knownCoolerId(), isNull);
      await repository.saveKnownCoolerId('AA:BB:CC');
      expect(await repository.knownCoolerId(), 'AA:BB:CC');
      await repository.forgetKnownCooler();
      expect(await repository.knownCoolerId(), isNull);
    });
  });

  group('UsageStatsRepository', () {
    test('rejects unsupported metrics', () async {
      SharedPreferences.setMockInitialValues({});
      final repository = UsageStatsRepository(preferences: await SharedPreferences.getInstance());
      expect(
        () => repository.record('UNSUPPORTED', '1', 1, timestampMillis: 0),
        throwsArgumentError,
      );
    });

    test('records samples and drops rows older than 30 days', () async {
      SharedPreferences.setMockInitialValues({});
      final repository = UsageStatsRepository(preferences: await SharedPreferences.getInstance());
      final now = DateTime(2026, 12, 21).millisecondsSinceEpoch;
      final stale = now - const Duration(days: 31).inMilliseconds;
      await repository.record('HOT', '20', 1, timestampMillis: stale);
      await repository.record('HOT', '31.2', 2, timestampMillis: now);
      final points = await repository.readAll();
      expect(points, hasLength(1));
      expect(points.single.metric, 'HOT');
      expect(points.single.value, '31.2');
      expect(points.single.sessionId, 2);
    });

    test('clear removes all samples', () async {
      SharedPreferences.setMockInitialValues({});
      final repository = UsageStatsRepository(preferences: await SharedPreferences.getInstance());
      await repository.record('VOLTAGE', '12.4', 1, timestampMillis: DateTime(2026, 12, 21).millisecondsSinceEpoch);
      await repository.clear();
      expect(await repository.readAll(), isEmpty);
    });
  });
}
