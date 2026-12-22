import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../data/ble/je_ble_repository.dart';
import '../../data/platform/notification_service.dart';
import '../../data/platform/platform_bridge.dart';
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
    PlatformBridge? bridge,
    NotificationService? notifications,
    int Function()? clock,
  })  : _repository = repository,
        _settings = settings,
        _usage = usage,
        _bridge = bridge ?? const PlatformBridge(),
        _notifications = notifications,
        _clock = clock ?? _wallClock;

  static int _wallClock() => DateTime.now().millisecondsSinceEpoch;

  final JeBleRepository _repository;
  final SettingsRepository _settings;
  final UsageStatsRepository _usage;
  final PlatformBridge _bridge;
  final NotificationService? _notifications;
  final int Function() _clock;

  StreamSubscription<DeviceState>? _subscription;
  DeviceState _state = const DeviceState();
  JeSettings _settingsValue = const JeSettings();
  bool _initialized = false;
  int _sessionId = 0;
  bool _overlayActive = false;
  bool _foregroundActive = false;
  String? _lastAlertedMessage;

  DeviceState get state => _state;

  JeSettings get settings => _settingsValue;

  bool get initialized => _initialized;

  JeBleRepository get repository => _repository;

  bool get overlayActive => _overlayActive;

  /// Phone battery temperature in °C, or `--` when the platform cannot report it.
  String get phoneBatteryTempC => _phoneBatteryTempC;
  String _phoneBatteryTempC = '--';

  Future<void> initialize() async {
    _settingsValue = await _settings.load();
    _subscription = _repository.states.listen(_onState);
    _initialized = true;
    unawaited(refreshPhoneBatteryTemperature());
    notifyListeners();
  }

  /// Rolling window of hot-side readings for the dashboard trend card.
  final List<double> _hotHistory = <double>[];

  /// Last [hotHistoryLimit] hot-side temperatures, oldest first.
  List<double> get hotHistory => List.unmodifiable(_hotHistory);

  static const int hotHistoryLimit = 60;

  void _onState(DeviceState next) {
    final previous = _state;
    _state = next;
    if (next.sessionReady &&
        next.telemetry.updatedAtMillis != previous.telemetry.updatedAtMillis) {
      final hot = double.tryParse(next.telemetry.hotSideC);
      if (hot != null) {
        _hotHistory.add(hot);
        if (_hotHistory.length > hotHistoryLimit) {
          _hotHistory.removeAt(0);
        }
      }
    }
    if (!next.sessionReady) _hotHistory.clear();
    if (next.linkState == LinkState.ready && previous.linkState != LinkState.ready) {
      _sessionId = _clock();
    }
    if (next.sessionReady &&
        next.telemetry.updatedAtMillis != previous.telemetry.updatedAtMillis) {
      unawaited(_recordTelemetry(next));
    }
    unawaited(_syncPlatformSurfaces(next, previous));
    notifyListeners();
  }

  /// Keeps the foreground notification, floating monitor and alert channel in
  /// step with the session without ever prompting the owner.
  Future<void> _syncPlatformSurfaces(DeviceState next, DeviceState previous) async {
    final summary = overlaySummary(next);
    if (next.sessionReady && !_foregroundActive) {
      _foregroundActive = true;
      await _bridge.startForeground(summary);
    } else if (next.sessionReady && _foregroundActive) {
      await _bridge.updateForeground(summary);
    } else if (!next.sessionReady && _foregroundActive) {
      _foregroundActive = false;
      await _bridge.stopForeground();
    }
    if (_overlayActive) await _bridge.updateOverlay(summary);
    final message = next.lastError;
    if (message != null && message != _lastAlertedMessage) {
      _lastAlertedMessage = message;
      await _notifications?.alert(
        settings: _settingsValue,
        message: message,
        category: NotificationCategory.bluetooth,
      );
    }
  }

  /// Compact one-line summary used by the notification and floating monitor.
  String overlaySummary(DeviceState state) {
    if (!state.sessionReady) {
      return switch (state.linkState) {
        LinkState.error => 'JE Cooler link error',
        LinkState.scanning => 'Looking for JE Cooler',
        LinkState.connecting || LinkState.discovering => 'Connecting to JE Cooler',
        _ => 'JE Cooler offline',
      };
    }
    final telemetry = state.telemetry;
    final fields = <String>[
      if (_settingsValue.showsOverlayField('VOLTAGE')) '${telemetry.voltage}V',
      if (_settingsValue.showsOverlayField('HOT')) 'HOT ${telemetry.hotSideC}°C',
      if (_settingsValue.showsOverlayField('BATTERY')) 'BAT ${telemetry.batteryC}°C',
    ];
    return 'JE ${fields.join(' · ')}';
  }

  Future<bool> enableOverlay() async {
    if (!await _bridge.canDrawOverlays()) {
      await _bridge.requestOverlayPermission();
      return false;
    }
    try {
      await _bridge.startOverlay(overlaySummary(_state));
      _overlayActive = true;
    } on Object {
      _overlayActive = false;
    }
    notifyListeners();
    return _overlayActive;
  }

  Future<void> disableOverlay() async {
    await _bridge.stopOverlay();
    _overlayActive = false;
    notifyListeners();
  }

  /// Refreshes the phone battery temperature shown on the home panel.
  Future<void> refreshPhoneBatteryTemperature() async {
    final value = await _bridge.phoneBatteryTemperatureC();
    if (value == null || value == _phoneBatteryTempC) return;
    _phoneBatteryTempC = value;
    notifyListeners();
  }

  Future<void> requestNotificationPermission() async {
    await _notifications?.requestPermission();
  }

  /// Sends the phone battery temperature to firmware when the owner asks for it.
  ///
  /// Returns the reported value, or null when the platform cannot provide one.
  Future<String?> sendPhoneBatteryTemperature() async {
    final value = await _bridge.phoneBatteryTemperatureC();
    if (value == null || !_state.sessionReady) return value;
    await send('PHONE:BT=$value');
    return value;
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
    unawaited(_bridge.stopForeground());
    unawaited(_bridge.stopOverlay());
    super.dispose();
  }
}
