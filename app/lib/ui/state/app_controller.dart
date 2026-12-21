import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/ble/je_ble_repository.dart';
import '../../data/storage/settings_repository.dart';
import '../../data/storage/usage_stats_repository.dart';
import '../../domain/models.dart';

/// Owns the live JE session state, persisted settings and local usage history.
///
/// Widgets read immutable snapshots and call intent methods; no widget performs
/// BLE or storage work directly.
class AppController extends ChangeNotifier {
  AppController({
    required JeBleRepository repository,
    required SettingsRepository settings,
    required UsageStatsRepository usage,
    int Function()? clock,
  })  : _repository = repository,
        _settings = settings,
        _usage = usage,
        _clock = clock ?? _wallClock;

  static int _wallClock() => DateTime.now().millisecondsSinceEpoch;

  final JeBleRepository _repository;
  final SettingsRepository _settings;
  final UsageStatsRepository _usage;
  final int Function() _clock;

  StreamSubscription<DeviceState>? _subscription;
  DeviceState _state = const DeviceState();
  JeSettings _settingsValue = const JeSettings();
  bool _initialized = false;
  int _sessionId = 0;

  DeviceState get state => _state;

  JeSettings get settings => _settingsValue;

  bool get initialized => _initialized;

  JeBleRepository get repository => _repository;

  Future<void> initialize() async {
    _settingsValue = await _settings.load();
    _subscription = _repository.states.listen(_onState);
    _initialized = true;
    notifyListeners();
  }

  void _onState(DeviceState next) {
    final previous = _state;
    _state = next;
    if (next.linkState == LinkState.ready && previous.linkState != LinkState.ready) {
      _sessionId = _clock();
    }
    if (next.sessionReady &&
        next.telemetry.updatedAtMillis != previous.telemetry.updatedAtMillis) {
      unawaited(_recordTelemetry(next));
    }
    notifyListeners();
  }

  Future<void> _recordTelemetry(DeviceState next) async {
    final telemetry = next.telemetry;
    final samples = <String, String?>{
      'VOLTAGE': telemetry.voltage,
      'HOT': telemetry.hotSideC,
      'BATTERY': telemetry.batteryC,
      'FAN': telemetry.fan,
      'PELTIER': telemetry.peltier,
      'ADAPTIVE': telemetry.adaptive,
    };
    for (final entry in samples.entries) {
      final value = entry.value;
      if (value == null || value == '--' || value == 'UNKNOWN') continue;
      await _usage.record(entry.key, value, _sessionId, timestampMillis: _clock());
    }
  }

  Future<List<BleDeviceInfo>> scan() => _repository.scan();

  Future<void> connect(BleDeviceInfo device) async {
    try {
      await _repository.connect(device.address, displayName: device.name);
    } catch (_) {
      // The repository already published the error state; the UI renders it.
    }
    notifyListeners();
  }

  Future<void> disconnect() async {
    await _repository.disconnect();
    notifyListeners();
  }

  Future<bool> send(String command) async {
    final result = await _repository.sendCommand(command);
    notifyListeners();
    return result;
  }

  Future<void> updateSettings(JeSettings next) async {
    _settingsValue = next;
    await _settings.save(next);
    notifyListeners();
  }

  Future<void> forgetKnownCooler() async {
    await _settings.forgetKnownCooler();
    notifyListeners();
  }

  Future<String?> knownCoolerId() => _settings.knownCoolerId();

  Future<void> clearUsageHistory() async {
    await _usage.clear();
    notifyListeners();
  }

  Future<List<UsagePoint>> usageHistory() => _usage.readAll();

  @override
  void dispose() {
    unawaited(_subscription?.cancel());
    super.dispose();
  }
}
