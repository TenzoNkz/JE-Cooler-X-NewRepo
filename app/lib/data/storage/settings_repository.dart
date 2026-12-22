import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum JeLanguage { english, indonesia }

enum JeAppearance { defaultAppearance, light, dark }

class JeSettings {
  const JeSettings({
    this.language = JeLanguage.english,
    this.appearance = JeAppearance.defaultAppearance,
    this.notifySafety = true,
    this.notifyFirmware = true,
    this.notifyBluetooth = true,
    this.autoConnect = false,
    this.hiddenHomeRows = const <String>{},
    this.overlayFields = defaultOverlayFields,
  });

  final JeLanguage language;
  final JeAppearance appearance;
  final bool notifySafety;
  final bool notifyFirmware;
  final bool notifyBluetooth;
  final bool autoConnect;

  /// Home telemetry rows the owner hid from the dashboard display menu.
  /// An empty set keeps the full predecessor layout visible.
  final Set<String> hiddenHomeRows;

  static const List<String> homeRows = [
    'BATTERY TEMP',
    'HOT SIDE TEMP',
    'VOLTAGE',
    'ADAPTIVE MODE',
    'PELTIER',
    'FAN',
    'FAN SPEED',
  ];

  bool showsHomeRow(String row) => !hiddenHomeRows.contains(row);

  /// Fields shown in the floating monitor and the foreground notification.
  final Set<String> overlayFields;

  static const Set<String> defaultOverlayFields = {'VOLTAGE', 'HOT', 'BATTERY'};
  static const List<String> overlayFieldOptions = ['VOLTAGE', 'HOT', 'BATTERY'];

  bool showsOverlayField(String field) => overlayFields.contains(field);

  /// Toggles one overlay field while always keeping at least one visible.
  JeSettings toggleOverlayField(String field) {
    final next = Set<String>.of(overlayFields);
    if (!next.remove(field)) next.add(field);
    if (next.isEmpty) return this;
    return copyWith(overlayFields: next);
  }

  /// Firmware hot-side safety limit shown on the home panel.
  int get hotLimitC => 60;

  JeSettings copyWith({
    JeLanguage? language,
    JeAppearance? appearance,
    bool? notifySafety,
    bool? notifyFirmware,
    bool? notifyBluetooth,
    bool? autoConnect,
    Set<String>? hiddenHomeRows,
    Set<String>? overlayFields,
  }) {
    return JeSettings(
      language: language ?? this.language,
      appearance: appearance ?? this.appearance,
      notifySafety: notifySafety ?? this.notifySafety,
      notifyFirmware: notifyFirmware ?? this.notifyFirmware,
      notifyBluetooth: notifyBluetooth ?? this.notifyBluetooth,
      autoConnect: autoConnect ?? this.autoConnect,
      hiddenHomeRows: hiddenHomeRows ?? this.hiddenHomeRows,
      overlayFields: overlayFields ?? this.overlayFields,
    );
  }

  /// Returns a copy with one home row toggled, never hiding every row.
  JeSettings toggleHomeRow(String row) {
    final next = Set<String>.of(hiddenHomeRows);
    if (!next.remove(row)) next.add(row);
    if (next.length >= homeRows.length) return this;
    return copyWith(hiddenHomeRows: next);
  }
}

/// Persists the established JE settings surface.
///
/// Wi-Fi credentials stay in the platform keystore-backed secure store; they are
/// never written to plain preferences or logs.
class SettingsRepository {
  SettingsRepository({SharedPreferences? preferences, FlutterSecureStorage? secure})
      : _preferencesOverride = preferences,
        _secure = secure ?? const FlutterSecureStorage();

  static const String preferencesName = 'je_x_fyz_settings_v1';

  final SharedPreferences? _preferencesOverride;
  final FlutterSecureStorage _secure;
  SharedPreferences? _cached;

  Future<SharedPreferences> _prefs() async {
    final override = _preferencesOverride;
    if (override != null) return override;
    return _cached ??= await SharedPreferences.getInstance();
  }

  Future<JeSettings> load() async {
    final prefs = await _prefs();
    return JeSettings(
      language: _parseLanguage(prefs.getString('language')),
      appearance: _parseAppearance(prefs.getString('appearance')),
      notifySafety: prefs.getBool('notifySafety') ?? true,
      notifyFirmware: prefs.getBool('notifyFirmware') ?? true,
      notifyBluetooth: prefs.getBool('notifyBluetooth') ?? true,
      autoConnect: prefs.getBool('autoConnect') ?? false,
      hiddenHomeRows: (prefs.getStringList('hiddenHomeRows') ?? const <String>[])
          .where(homeRowsContains)
          .toSet(),
      overlayFields: (prefs.getStringList('overlayFields') ?? JeSettings.defaultOverlayFields.toList())
          .where(JeSettings.overlayFieldOptions.contains)
          .toSet(),
    );
  }

  Future<void> save(JeSettings settings) async {
    final prefs = await _prefs();
    await prefs.setString('language', settings.language.name);
    await prefs.setString('appearance', settings.appearance.name);
    await prefs.setBool('notifySafety', settings.notifySafety);
    await prefs.setBool('notifyFirmware', settings.notifyFirmware);
    await prefs.setBool('notifyBluetooth', settings.notifyBluetooth);
    await prefs.setBool('autoConnect', settings.autoConnect);
    await prefs.setStringList('hiddenHomeRows', settings.hiddenHomeRows.toList());
    await prefs.setStringList('overlayFields', settings.overlayFields.toList());
  }

  Future<String?> knownCoolerId() async => (await _prefs()).getString('knownCoolerId');

  Future<void> saveKnownCoolerId(String value) async {
    await (await _prefs()).setString('knownCoolerId', value);
  }

  Future<void> forgetKnownCooler() async {
    await (await _prefs()).remove('knownCoolerId');
  }

  Future<void> saveWifiCredential(String name, String value) async {
    await _secure.write(key: 'wifi.$name', value: value);
  }

  Future<String?> readWifiCredential(String name) => _secure.read(key: 'wifi.$name');

  Future<void> deleteWifiCredential(String name) => _secure.delete(key: 'wifi.$name');

  static bool homeRowsContains(String row) => JeSettings.homeRows.contains(row);

  static JeLanguage _parseLanguage(String? value) {
    for (final candidate in JeLanguage.values) {
      if (candidate.name == value) return candidate;
    }
    return JeLanguage.english;
  }

  static JeAppearance _parseAppearance(String? value) {
    for (final candidate in JeAppearance.values) {
      if (candidate.name == value) return candidate;
    }
    return JeAppearance.defaultAppearance;
  }
}
