/// Core JE Cooler X device state.
///
/// Firmware-origin P1 telemetry is the only authoritative measurement source;
/// absent values stay unavailable rather than being guessed.
enum LinkState {
  disconnected,
  scanning,
  connecting,
  discovering,
  syncing,
  ready,
  error,
}

class Telemetry {
  const Telemetry({
    this.voltage = '--',
    this.hotSideC = '--',
    this.batteryC = '--',
    this.fan = 'UNKNOWN',
    this.peltier = 'UNKNOWN',
    this.adaptive = 'UNKNOWN',
    this.fanSpeed = '--',
    this.brightness = '--',
    this.rgb = 'UNKNOWN',
    this.mode = '--',
    this.ledPhaseMs,
    this.ledCycleMs,
    this.firmwareVersion = '--',
    this.voltageLock = '--',
    this.adaptiveProfile = '--',
    this.adaptiveCeiling = '--',
    this.hotLimit = '--',
    this.battery5Limit = '--',
    this.battery12Limit = '--',
    this.updatedAtMillis,
    this.raw = const <String, String>{},
  });

  final String voltage;
  final String hotSideC;
  final String batteryC;
  final String fan;
  final String peltier;
  final String adaptive;
  final String fanSpeed;
  final String brightness;
  final String rgb;
  final String mode;

  /// LED phase and cycle reported by the firmware's LED_SYNC frame, in
  /// milliseconds. Absent until the device sends one.
  final int? ledPhaseMs;
  final int? ledCycleMs;
  final String firmwareVersion;
  final String voltageLock;
  final String adaptiveProfile;
  final String adaptiveCeiling;
  final String hotLimit;
  final String battery5Limit;
  final String battery12Limit;
  final int? updatedAtMillis;
  final Map<String, String> raw;

  Telemetry copyWith({
    String? voltage,
    String? hotSideC,
    String? batteryC,
    String? fan,
    String? peltier,
    String? adaptive,
    String? fanSpeed,
    String? brightness,
    String? rgb,
    String? mode,
    int? ledPhaseMs,
    int? ledCycleMs,
    String? firmwareVersion,
    String? voltageLock,
    String? adaptiveProfile,
    String? adaptiveCeiling,
    String? hotLimit,
    String? battery5Limit,
    String? battery12Limit,
    int? updatedAtMillis,
    Map<String, String>? raw,
  }) {
    return Telemetry(
      voltage: voltage ?? this.voltage,
      hotSideC: hotSideC ?? this.hotSideC,
      batteryC: batteryC ?? this.batteryC,
      fan: fan ?? this.fan,
      peltier: peltier ?? this.peltier,
      adaptive: adaptive ?? this.adaptive,
      fanSpeed: fanSpeed ?? this.fanSpeed,
      brightness: brightness ?? this.brightness,
      rgb: rgb ?? this.rgb,
      mode: mode ?? this.mode,
      ledPhaseMs: ledPhaseMs ?? this.ledPhaseMs,
      ledCycleMs: ledCycleMs ?? this.ledCycleMs,
      firmwareVersion: firmwareVersion ?? this.firmwareVersion,
      voltageLock: voltageLock ?? this.voltageLock,
      adaptiveProfile: adaptiveProfile ?? this.adaptiveProfile,
      adaptiveCeiling: adaptiveCeiling ?? this.adaptiveCeiling,
      hotLimit: hotLimit ?? this.hotLimit,
      battery5Limit: battery5Limit ?? this.battery5Limit,
      battery12Limit: battery12Limit ?? this.battery12Limit,
      updatedAtMillis: updatedAtMillis ?? this.updatedAtMillis,
      raw: raw ?? this.raw,
    );
  }
}

class DeviceState {
  const DeviceState({
    this.linkState = LinkState.disconnected,
    this.deviceName = 'JE Cooler',
    this.remoteId,
    this.syncFrameReceived = false,
    this.syncReadyAck = false,
    this.protocolValid = false,
    this.telemetry = const Telemetry(),
    this.pendingCommand,
    this.lastCommandResult,
    this.lastError,
    this.notification,
    this.identityAuthorization = DeviceAuthorizationStatus.explanation,
  });

  final LinkState linkState;
  final String deviceName;
  final String? remoteId;
  final bool syncFrameReceived;
  final bool syncReadyAck;
  final bool protocolValid;
  final Telemetry telemetry;
  final String? pendingCommand;
  final String? lastCommandResult;
  final String? lastError;
  final String? notification;
  final String identityAuthorization;

  bool get isConnected =>
      linkState == LinkState.ready || linkState == LinkState.syncing;

  bool get sessionReady =>
      linkState == LinkState.ready &&
      syncFrameReceived &&
      syncReadyAck &&
      protocolValid;

  bool get runtimeOutputsKnown =>
      telemetry.fan != 'UNKNOWN' && telemetry.peltier != 'UNKNOWN';

  DeviceState copyWith({
    LinkState? linkState,
    String? deviceName,
    String? remoteId,
    bool clearRemoteId = false,
    bool? syncFrameReceived,
    bool? syncReadyAck,
    bool? protocolValid,
    Telemetry? telemetry,
    String? pendingCommand,
    bool clearPendingCommand = false,
    String? lastCommandResult,
    bool clearLastCommandResult = false,
    String? lastError,
    bool clearLastError = false,
    String? notification,
    String? identityAuthorization,
  }) {
    return DeviceState(
      linkState: linkState ?? this.linkState,
      deviceName: deviceName ?? this.deviceName,
      remoteId: clearRemoteId ? null : (remoteId ?? this.remoteId),
      syncFrameReceived: syncFrameReceived ?? this.syncFrameReceived,
      syncReadyAck: syncReadyAck ?? this.syncReadyAck,
      protocolValid: protocolValid ?? this.protocolValid,
      telemetry: telemetry ?? this.telemetry,
      pendingCommand: clearPendingCommand
          ? null
          : (pendingCommand ?? this.pendingCommand),
      lastCommandResult: clearLastCommandResult
          ? null
          : (lastCommandResult ?? this.lastCommandResult),
      lastError: clearLastError ? null : (lastError ?? this.lastError),
      notification: notification ?? this.notification,
      identityAuthorization:
          identityAuthorization ?? this.identityAuthorization,
    );
  }
}

/// Honest status for the inherited BLE identity gap.
///
/// Bonding, encrypted BLE and SYNC_READY do not authenticate the official App.
/// The trusted enrollment/backend/firmware grant design is not deployed, so this
/// deliberately never claims official-App authorization.
abstract final class DeviceAuthorizationStatus {
  static const String status = 'NOT IMPLEMENTED';
  static const String explanation =
      'Encrypted BLE and SYNC_READY do not prove official App identity. '
      'Trusted owner enrollment and Firmware-side signature verification are not deployed.';
  static const bool officialAppAuthorized = false;
}

class BleDeviceInfo {
  const BleDeviceInfo({
    required this.name,
    required this.address,
    required this.rssi,
  });

  final String name;
  final String address;
  final int rssi;
}
