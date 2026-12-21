import 'dart:async';

import 'package:flutter_blue_plus/flutter_blue_plus.dart';
import 'package:permission_handler/permission_handler.dart';

import '../../domain/models.dart';
import 'ble_transport.dart';

/// Production BLE transport over the maintained Flutter Blue Plus plugin.
///
/// Scope is deliberately the P1 service only: one service UUID, one write
/// characteristic (RX) and one notify characteristic (TX) with CCCD
/// registration, matching the established GATT contract.
class FlutterBluePlusTransport implements BleTransport {
  static final Guid serviceUuid = Guid('6f1c0001-7f35-4d0f-9b9a-7e9b2f5c1001');
  static final Guid rxUuid = Guid('6f1c0002-7f35-4d0f-9b9a-7e9b2f5c1001');
  static final Guid txUuid = Guid('6f1c0003-7f35-4d0f-9b9a-7e9b2f5c1001');

  /// Flutter Blue Plus requires the App to declare its license tier on connect.
  ///
  /// JE Cooler X is a personal, non-commercial owner application, so the
  /// nonprofit tier is used. This is an owner-confirmed legal choice: if the App
  /// is ever distributed commercially, it must switch to [License.commercial].
  static const License license = License.nonprofit;

  BluetoothDevice? _device;
  BluetoothCharacteristic? _writeCharacteristic;
  StreamSubscription<List<int>>? _notificationSubscription;
  StreamSubscription<BluetoothConnectionState>? _connectionSubscription;

  @override
  bool get hasWriteCharacteristic => _writeCharacteristic != null;

  @override
  Future<bool> isBluetoothEnabled() async {
    final state = await FlutterBluePlus.adapterState.first;
    return state == BluetoothAdapterState.on;
  }

  @override
  Future<bool> hasScanPermission() async {
    final status = await Permission.bluetoothScan.status;
    return status.isGranted;
  }

  @override
  Future<bool> hasConnectPermission() async {
    final status = await Permission.bluetoothConnect.status;
    return status.isGranted;
  }

  @override
  Future<List<BleDeviceInfo>> scan({int timeoutMillis = 10000}) async {
    final found = <String, BleDeviceInfo>{};
    final completer = Completer<List<BleDeviceInfo>>();
    late final StreamSubscription<List<ScanResult>> subscription;
    subscription = FlutterBluePlus.scanResults.listen((results) {
      for (final result in results) {
        final address = result.device.remoteId.str;
        final name = result.advertisementData.advName.isNotEmpty
            ? result.advertisementData.advName
            : 'JE Cooler';
        found[address] = BleDeviceInfo(name: name, address: address, rssi: result.rssi);
      }
    });
    try {
      await FlutterBluePlus.startScan(
        withServices: [serviceUuid],
        timeout: Duration(milliseconds: timeoutMillis),
      );
      await FlutterBluePlus.isScanning.where((scanning) => scanning == false).first
          .timeout(Duration(milliseconds: timeoutMillis + 4000));
      completer.complete(found.values.toList()..sort((a, b) => b.rssi.compareTo(a.rssi)));
    } on TimeoutException {
      if (!completer.isCompleted) {
        completer.complete(found.values.toList()..sort((a, b) => b.rssi.compareTo(a.rssi)));
      }
    } catch (error) {
      if (!completer.isCompleted) completer.completeError(error);
    } finally {
      await subscription.cancel();
      await FlutterBluePlus.stopScan();
    }
    return completer.future;
  }

  @override
  Future<void> connect(
    String address, {
    required void Function(String chunk) onChunk,
    required void Function(String? error) onDisconnected,
  }) async {
    final device = BluetoothDevice.fromId(address);
    _device = device;
    await device.connect(license: license, timeout: const Duration(seconds: 8));
    _connectionSubscription = device.connectionState.listen((state) {
      if (state == BluetoothConnectionState.disconnected) {
        _writeCharacteristic = null;
        onDisconnected('GATT disconnected.');
      }
    });
    final services = await device.discoverServices();
    final service = services.where((candidate) => candidate.serviceUuid == serviceUuid).firstOrNull;
    if (service == null) {
      throw StateError('JE Cooler P1 service was not found.');
    }
    final write = service.characteristics
        .where((candidate) => candidate.characteristicUuid == rxUuid)
        .firstOrNull;
    final notify = service.characteristics
        .where((candidate) => candidate.characteristicUuid == txUuid)
        .firstOrNull;
    if (write == null || notify == null) {
      throw StateError('JE Cooler P1 RX/TX characteristic was not found.');
    }
    _writeCharacteristic = write;
    await notify.setNotifyValue(true);
    _notificationSubscription = notify.onValueReceived.listen((value) {
      if (value.isEmpty) return;
      onChunk(String.fromCharCodes(value));
    });
  }

  @override
  Future<bool> writeCommand(String command) async {
    final characteristic = _writeCharacteristic;
    if (characteristic == null) return false;
    final withoutResponse = characteristic.properties.writeWithoutResponse &&
        characteristic.properties.write == false;
    try {
      await characteristic
          .write(
            [...command.codeUnits, 0x0A],
            withoutResponse: withoutResponse,
          )
          .timeout(const Duration(seconds: 5));
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> disconnect() async {
    await _notificationSubscription?.cancel();
    _notificationSubscription = null;
    await _connectionSubscription?.cancel();
    _connectionSubscription = null;
    _writeCharacteristic = null;
    final device = _device;
    _device = null;
    if (device != null) {
      try {
        await device.disconnect();
      } catch (_) {
        // Already disconnected.
      }
    }
  }

  @override
  Future<void> dispose() => disconnect();
}
