import 'dart:async';

import '../../domain/device_state_reducer.dart';
import '../../domain/models.dart';
import '../../domain/protocol/p1_ack_waiters.dart';
import '../../domain/protocol/p1_command_contract.dart';
import '../../domain/protocol/p1_frame_decoder.dart';
import '../storage/settings_repository.dart';
import 'ble_transport.dart';

/// P1 session orchestration over a [BleTransport].
///
/// Owns the single BLE session, the incremental frame decoder and the ACK
/// queues. All state changes flow through [DeviceStateReducer] so readiness,
/// ACK ordering and reconnect behaviour stay deterministic and testable.
class JeBleRepository {
  JeBleRepository({
    required BleTransport transport,
    SettingsRepository? settings,
    int Function()? clock,
  })  : _transport = transport,
        _settings = settings,
        _clock = clock ?? _wallClock;

  static int _wallClock() => DateTime.now().millisecondsSinceEpoch;

  static const Duration connectTimeout = Duration(seconds: 8);
  static const Duration discoveryTimeout = Duration(seconds: 8);
  static const Duration notificationTimeout = Duration(seconds: 6);
  static const Duration snapshotTimeout = Duration(milliseconds: 1500);
  static const Duration sessionReadyTimeout = Duration(milliseconds: 3500);
  static const Duration ackTimeout = Duration(seconds: 3);
  static const int snapshotAttempts = 5;

  final BleTransport _transport;
  final SettingsRepository? _settings;
  final int Function() _clock;
  final P1FrameDecoder _decoder = P1FrameDecoder();
  final P1AckWaiters _ackWaiters = P1AckWaiters();
  final StreamController<DeviceState> _states = StreamController<DeviceState>.broadcast();

  DeviceState _state = const DeviceState();
  bool _connecting = false;

  DeviceState get state => _state;

  Stream<DeviceState> get states => _states.stream;

  BleTransport get transport => _transport;

  Future<bool> hasScanPermission() => _transport.hasScanPermission();

  Future<bool> hasConnectPermission() => _transport.hasConnectPermission();

  Future<bool> isBluetoothEnabled() => _transport.isBluetoothEnabled();

  Future<List<BleDeviceInfo>> scan({int timeoutMillis = 10000}) async {
    if (!await _transport.hasScanPermission()) {
      throw StateError('Bluetooth scan permission is required.');
    }
    _apply(LinkChanged(LinkState.scanning));
    try {
      return await _transport.scan(timeoutMillis: timeoutMillis);
    } finally {
      if (_state.linkState == LinkState.scanning) {
        _apply(const LinkChanged(LinkState.disconnected));
      }
    }
  }

  /// Performs the full connect + P1 handshake sequence.
  ///
  /// Throws when the link, service discovery, notifications or the SYNC snapshot
  /// fail; the state always ends in [LinkState.error] with the reason recorded.
  Future<void> connect(String address, {String displayName = 'JE Cooler'}) async {
    if (!await _transport.hasConnectPermission()) {
      throw StateError('Bluetooth connect permission is required.');
    }
    if (_connecting) return;
    _connecting = true;
    try {
      await _transport.disconnect();
      _decoder.clear();
      _apply(LinkChanged(LinkState.connecting, name: displayName, address: address));
      await _transport
          .connect(
            address,
            onChunk: _consumeChunk,
            onDisconnected: _handleDisconnected,
          )
          .timeout(connectTimeout + discoveryTimeout + notificationTimeout);
      _apply(LinkChanged(LinkState.syncing, name: displayName, address: address));
      await _completeHandshake();
      await _settings?.saveKnownCoolerId(address);
      _apply(const Notice('Connected to JE Cooler. Firmware telemetry is authoritative.'));
    } catch (error) {
      _apply(LinkChanged(
        LinkState.error,
        name: displayName,
        address: address,
        error: _describe(error),
      ));
      await _transport.disconnect();
      rethrow;
    } finally {
      _connecting = false;
    }
  }

  Future<void> _completeHandshake() async {
    var snapshotReady = _state.syncFrameReceived;
    for (var attempt = 0; attempt < snapshotAttempts && !snapshotReady; attempt++) {
      await _writeCommand('SYNC', awaitAck: false);
      snapshotReady = await _waitForState((state) => state.syncFrameReceived, snapshotTimeout);
    }
    if (!snapshotReady) {
      throw StateError('P1 full SYNC snapshot was not received.');
    }
    await _writeCommand('SYNC_READY', awaitAck: true);
    final ready = await _waitForState((state) => state.sessionReady, sessionReadyTimeout);
    if (!ready) throw StateError('P1 session did not reach READY.');
  }

  Future<bool> _waitForState(bool Function(DeviceState) predicate, Duration timeout) async {
    if (predicate(_state)) return true;
    try {
      await _states.stream.firstWhere(predicate).timeout(timeout);
      return true;
    } on TimeoutException {
      return false;
    } on StateError {
      return false;
    }
  }

  /// Sends one owner-initiated command, honouring the P1 session gate.
  Future<bool> sendCommand(String command) async {
    if (!await _transport.hasConnectPermission()) {
      _apply(CommandFinished(
        command,
        'BLOCKED — Bluetooth connect permission is unavailable.',
      ));
      return false;
    }
    final allowed = P1CommandContract.canSendCommand(
      bleReady: _state.linkState == LinkState.syncing || _state.linkState == LinkState.ready,
      hasWriteCharacteristic: _transport.hasWriteCharacteristic,
      sessionReady: _state.sessionReady,
      command: command,
    );
    if (!allowed) {
      _apply(CommandFinished(command, 'BLOCKED — P1 session is not ready.'));
      return false;
    }
    final awaitAck = P1CommandContract.ackItemForCommand(command) != null &&
        P1CommandContract.requiresResponse(command);
    return _writeCommand(command, awaitAck: awaitAck);
  }

  Future<bool> _writeCommand(String command, {required bool awaitAck}) async {
    final item = awaitAck ? P1CommandContract.ackItemForCommand(command) : null;
    final waiter = item == null ? null : _ackWaiters.register(item);
    _apply(CommandStarted(command));
    final sent = await _transport.writeCommand(command);
    if (!sent) {
      if (waiter != null) _ackWaiters.cancel(waiter, 'WRITE_FAILED');
      _apply(CommandFinished(command, 'WRITE_FAILED'));
      return false;
    }
    if (waiter == null) {
      _apply(CommandFinished(command, 'WRITE_ACCEPTED'));
      return true;
    }
    final ack = await _ackWaiters.waitFor(waiter, timeoutMillis: ackTimeout.inMilliseconds);
    final success = P1CommandContract.isAckSuccessReason(ack);
    _apply(CommandFinished(command, ack));
    return success;
  }

  void _consumeChunk(String chunk) {
    if (chunk.isEmpty) return;
    for (final event in _decoder.addChunk(chunk)) {
      if (event is P1LineEvent) {
        _apply(LineReceived(event.value, _clock()));
        if (event.value.startsWith('ACK:')) {
          final fields = event.value.substring(4).split(';');
          final item = fields.first.split('=').first.trim().toUpperCase();
          final reasonField = fields.where((field) => field.startsWith('REASON='));
          final reason = reasonField.isEmpty
              ? 'UNKNOWN'
              : reasonField.first
                  .substring('REASON='.length)
                  .trim()
                  .toUpperCase();
          _ackWaiters.completeNext(item, reason);
        }
      } else if (event is P1SyncEvent) {
        _apply(SyncFrameReceived(event.payload, _clock()));
      }
    }
  }

  void _handleDisconnected(String? error) {
    _ackWaiters.completeAll('DISCONNECTED');
    _decoder.clear();
    _apply(LinkChanged(LinkState.disconnected, error: error));
  }

  Future<void> disconnect() async {
    _ackWaiters.completeAll('DISCONNECTED');
    _decoder.clear();
    await _transport.disconnect();
    _apply(const LinkChanged(LinkState.disconnected));
  }

  Future<void> dispose() async {
    await disconnect();
    await _transport.dispose();
    await _states.close();
  }

  void _apply(DeviceEvent event) {
    _state = DeviceStateReducer.reduce(_state, event);
    if (!_states.isClosed) _states.add(_state);
  }

  static String _describe(Object error) {
    if (error is StateError) return error.message;
    return error.toString();
  }
}
