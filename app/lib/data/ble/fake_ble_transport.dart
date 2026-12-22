import 'dart:async';

import '../../domain/models.dart';
import 'ble_transport.dart';

/// Deterministic transport for tests and emulator flows.
///
/// Never touches hardware: it records written commands and lets a test push P1
/// notification text or simulate a disconnect.
class FakeBleTransport implements BleTransport {
  FakeBleTransport({
    this.devices = const <BleDeviceInfo>[],
    this.bluetoothEnabled = true,
    this.scanAllowed = true,
    this.connectAllowed = true,
    this.autoRespondToSync = true,
    this.autoAckCommands = true,
    this.failConnect = false,
  });

  final List<BleDeviceInfo> devices;
  bool bluetoothEnabled;
  bool scanAllowed;
  bool connectAllowed;
  bool autoRespondToSync;
  bool autoAckCommands;
  bool failConnect;

  final List<String> writtenCommands = <String>[];
  int scanCalls = 0;
  int connectCalls = 0;
  int disconnectCalls = 0;

  void Function(String chunk)? _onChunk;
  void Function(String? error)? _onDisconnected;
  bool _connected = false;

  @override
  bool get hasWriteCharacteristic => _connected;

  @override
  Future<bool> isBluetoothEnabled() async => bluetoothEnabled;

  @override
  Future<bool> hasScanPermission() async => scanAllowed;

  @override
  Future<bool> hasConnectPermission() async => connectAllowed;

  @override
  Future<List<BleDeviceInfo>> scan({int timeoutMillis = 10000}) async {
    scanCalls++;
    if (!scanAllowed) throw StateError('Bluetooth scan permission is required.');
    return List<BleDeviceInfo>.from(devices)
      ..sort((a, b) => b.rssi.compareTo(a.rssi));
  }

  @override
  Future<void> connect(
    String address, {
    required void Function(String chunk) onChunk,
    required void Function(String? error) onDisconnected,
  }) async {
    connectCalls++;
    if (failConnect) {
      throw StateError('Simulated GATT connection failure.');
    }
    _onChunk = onChunk;
    _onDisconnected = onDisconnected;
    _connected = true;
  }

  @override
  Future<bool> writeCommand(String command) async {
    if (!_connected) return false;
    writtenCommands.add(command);
    if (autoRespondToSync && command == 'SYNC') {
      scheduleMicrotask(() {
        emit('<SYNC_START>\nPROTOCOL:P1\nVOLTAGE:12.4\nHOT:31.2\n'
            'BATTERY:28.5\nFAN:OFF\nPELTIER:OFF\nADAPTIVE:OFF\n'
            'FAN_SPEED:0\nBRIGHTNESS:40\nRGB:OFF\nMODE:STEADY\n'
            'VERSION:1.4.2\nVOLTAGE_LOCK:12V\n<SYNC_END>');
      });
    }
    if (autoAckCommands) {
      final item = _ackItem(command);
      if (item != null) {
        scheduleMicrotask(() => emit('ACK:$item=OK;REASON=OK\n'));
      }
    }
    return true;
  }

  static String? _ackItem(String command) {
    final upper = command.trim().toUpperCase();
    if (upper == 'SYNC_READY') return 'SYNC_READY';
    if (upper.startsWith('FAN:')) return 'FAN';
    if (upper.startsWith('PELTIER:')) return 'PELTIER';
    if (upper.startsWith('ADAPTIVE_PROFILE:')) return 'ADAPTIVE_PROFILE';
    if (upper.startsWith('ADAPTIVE:')) return 'ADAPTIVE';
    if (upper.startsWith('VOLTAGE_LOCK:')) return 'VOLTAGE_LOCK';
    if (upper.startsWith('VOLTAGE:')) return 'VOLTAGE';
    if (upper.startsWith('BRIGHTNESS:')) return 'BRIGHTNESS';
    if (upper.startsWith('MODE:')) return 'MODE';
    if (upper.startsWith('FANSPEED:')) return 'FANSPEED';
    if (upper.startsWith('RGB:')) return 'RGB';
    return null;
  }

  /// Pushes raw notification text as if it came from the TX characteristic.
  void emit(String chunk) => _onChunk?.call(chunk);

  /// Simulates the platform dropping the link.
  void dropConnection([String? error]) {
    _connected = false;
    _onDisconnected?.call(error);
  }

  @override
  Future<void> disconnect() async {
    disconnectCalls++;
    _connected = false;
  }

  @override
  Future<void> dispose() async {
    _connected = false;
  }
}
