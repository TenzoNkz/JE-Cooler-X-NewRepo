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
    if (!scanAllowed) {
      throw StateError('Bluetooth scan permission is required.');
    }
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
        emit(
          '<SYNC_START>\nPROTOCOL:P1\nBLE_SESSION:READY\n'
          'VOLTAGE:12V\nVOLTAGE_LOCK:OFF\nHOT:31.2\nBATTERY:28.5\n'
          'FAN:OFF\nPELTIER:OFF\nADAPTIVE:OFF\nADAPTIVE_PROFILE:HOTSIDE\n'
          'ADAPTIVE_CEILING:12V\nFAN_SPEED:50\nBRIGHTNESS:40\n'
          'RGB:OFF\nMODE:1\nLED_SYNC:1,0,1200\nVERSION:1.4.2\n'
          'TEMP_HOT_LIMIT:45\nBATT_5:25\nBATT_12:35\n<SYNC_END>',
        );
      });
    }
    if (autoAckCommands) {
      final item = _ackItem(command);
      if (item != null) {
        final deltas = _deltasFor(command);
        scheduleMicrotask(() {
          emit('ACK:$item=OK;REASON=OK\n');
          if (deltas.isNotEmpty) emit('${deltas.join('\n')}\n');
        });
      }
    }
    return true;
  }

  /// Firmware answers a command with a delta, not just an ACK. Mirroring that
  /// keeps widget tests on the same state transitions the device performs.
  static List<String> _deltasFor(String command) {
    final upper = command.trim().toUpperCase();
    final colon = upper.indexOf(':');
    if (colon < 0) return const <String>[];
    final key = upper.substring(0, colon);
    final value = command.trim().substring(colon + 1).trim().toUpperCase();
    switch (key) {
      case 'FAN':
      case 'PELTIER':
      case 'ADAPTIVE':
      case 'RGB':
      case 'VOLTAGE_LOCK':
        return <String>['$key:$value'];
      case 'VOLTAGE':
        return <String>['VOLTAGE:$value'];
      case 'ADAPTIVE_PROFILE':
        return <String>['ADAPTIVE_PROFILE:$value'];
      case 'FANSPEED':
        return <String>['FAN_SPEED:$value'];
      case 'BRIGHTNESS':
        return <String>['BRIGHTNESS:$value'];
      case 'MODE':
        return <String>['MODE:$value', 'LED_SYNC:$value,0,1200'];
      default:
        return const <String>[];
    }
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
