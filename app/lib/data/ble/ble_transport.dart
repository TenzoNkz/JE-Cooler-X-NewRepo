import '../../domain/models.dart';

/// BLE capability boundary.
///
/// Hardware I/O stays behind this interface so protocol, state and UI logic can
/// be exercised deterministically with a fake transport and no real device.
abstract class BleTransport {
  Future<bool> isBluetoothEnabled();

  Future<bool> hasScanPermission();

  Future<bool> hasConnectPermission();

  Future<List<BleDeviceInfo>> scan({int timeoutMillis = 10000});

  /// Connects and subscribes to the P1 TX characteristic.
  ///
  /// [onChunk] receives raw notification text; [onDisconnected] fires once the
  /// link drops for any reason, including permission revocation.
  Future<void> connect(
    String address, {
    required void Function(String chunk) onChunk,
    required void Function(String? error) onDisconnected,
  });

  /// Writes one P1 command line and completes when the platform write settles.
  Future<bool> writeCommand(String command);

  bool get hasWriteCharacteristic;

  Future<void> disconnect();

  Future<void> dispose();
}
