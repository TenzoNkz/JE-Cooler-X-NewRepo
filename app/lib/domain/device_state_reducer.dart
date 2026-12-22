import 'models.dart';
import 'protocol/p1_telemetry_contract.dart';

/// Deterministic device events. Every state change goes through the reducer so
/// P1 ordering, readiness and telemetry provenance stay testable without a device.
sealed class DeviceEvent {
  const DeviceEvent();
}

class LinkChanged extends DeviceEvent {
  const LinkChanged(this.state, {this.name, this.address, this.error});

  final LinkState state;
  final String? name;
  final String? address;
  final String? error;
}

class LineReceived extends DeviceEvent {
  const LineReceived(this.line, this.nowMillis);

  final String line;
  final int nowMillis;
}

class SyncFrameReceived extends DeviceEvent {
  const SyncFrameReceived(this.payload, this.nowMillis);

  final String payload;
  final int nowMillis;
}

class AckReceived extends DeviceEvent {
  const AckReceived(this.item, this.reason);

  final String item;
  final String reason;
}

class CommandStarted extends DeviceEvent {
  const CommandStarted(this.command);

  final String command;
}

class CommandFinished extends DeviceEvent {
  const CommandFinished(this.command, this.result);

  final String command;
  final String result;
}

class Notice extends DeviceEvent {
  const Notice(this.message);

  final String? message;
}

abstract final class DeviceStateReducer {
  static const Set<String> supportedTelemetryKeys = {
    'VOLTAGE',
    'HOT',
    'BATTERY',
    'FAN',
    'PELTIER',
    'ADAPTIVE',
    'FAN_SPEED',
    'BRIGHTNESS',
    'RGB',
    'MODE',
    'LED_SYNC',
    'VERSION',
    'VOLTAGE_LOCK',
    'ADAPTIVE_PROFILE',
    'ADAPTIVE_CEILING',
    'TEMP_HOT_LIMIT',
    'BATT_5',
    'BATT_12',
    'RGB_COLOR',
    'VOLTAGE_LOCK_SAVED',
    'PROTOCOL',
    'BLE_SESSION',
  };

  static const Set<String> protocolControlKeys = {'PROTOCOL', 'BLE_SESSION'};

  static const Set<String> acceptedAckReasons = {
    'OK',
    'ACCEPTED',
    'READY',
    'STARTING',
    'ON',
    'OFF',
  };

  static DeviceState reduce(DeviceState state, DeviceEvent event) {
    if (event is LinkChanged) return _linkChanged(state, event);
    if (event is LineReceived) {
      return _applyLine(state, event.line, event.nowMillis);
    }
    if (event is SyncFrameReceived) return _syncFrame(state, event);
    if (event is AckReceived) return _ack(state, event);
    if (event is CommandStarted) {
      return state.copyWith(
        pendingCommand: event.command,
        clearLastCommandResult: true,
        clearLastError: true,
      );
    }
    if (event is CommandFinished) {
      return state.copyWith(
        clearPendingCommand: true,
        lastCommandResult: event.result,
      );
    }
    if (event is Notice) return state.copyWith(notification: event.message);
    return state;
  }

  static DeviceState _linkChanged(DeviceState state, LinkChanged event) {
    final resetsTelemetry =
        event.state == LinkState.disconnected ||
        event.state == LinkState.connecting;
    return state.copyWith(
      linkState: event.state,
      deviceName: event.name,
      remoteId: event.address,
      clearRemoteId: event.state == LinkState.disconnected,
      syncFrameReceived: resetsTelemetry ? false : null,
      syncReadyAck: resetsTelemetry ? false : null,
      protocolValid: resetsTelemetry ? false : null,
      telemetry: resetsTelemetry ? const Telemetry() : null,
      clearPendingCommand: true,
      lastError: event.error,
    );
  }

  static DeviceState _syncFrame(DeviceState state, SyncFrameReceived event) {
    final values = <String, String>{};
    for (final line in event.payload.split('\n')) {
      final entry = P1TelemetryContract.parseLine(line);
      if (entry == null) continue;
      values[entry.key.trim().toUpperCase()] = entry.value;
    }
    values.removeWhere((key, _) => !supportedTelemetryKeys.contains(key));
    final next = _applyTelemetry(
      state,
      values,
      event.nowMillis,
    ).copyWith(syncFrameReceived: true);
    return _readiness(next);
  }

  static DeviceState _ack(DeviceState state, AckReceived event) {
    final accepted = acceptedAckReasons.contains(event.reason.toUpperCase());
    final next = (event.item == 'SYNC_READY' && accepted)
        ? state.copyWith(syncReadyAck: true)
        : state;
    return _readiness(next);
  }

  static DeviceState _applyLine(DeviceState state, String line, int now) {
    if (line.startsWith('ACK:')) {
      final fields = line.substring(4).split(';');
      final item = fields.first.split('=').first.trim().toUpperCase();
      final reasonField =
          fields.where((field) => field.startsWith('REASON=')).isEmpty
          ? null
          : fields.firstWhere((field) => field.startsWith('REASON='));
      final reason = reasonField == null
          ? 'UNKNOWN'
          : reasonField.substring('REASON='.length).trim().toUpperCase();
      return reduce(state, AckReceived(item, reason));
    }
    final entry = P1TelemetryContract.parseLine(line);
    if (entry == null) return state;
    final key = entry.key.trim().toUpperCase();
    if (!supportedTelemetryKeys.contains(key) ||
        protocolControlKeys.contains(key)) {
      return state;
    }
    return _applyTelemetry(state, {key: entry.value}, now);
  }

  static DeviceState _applyTelemetry(
    DeviceState state,
    Map<String, String> values,
    int now,
  ) {
    final supportedValues = <String, String>{};
    for (final entry in values.entries) {
      final normalized = entry.key.trim().toUpperCase();
      if (supportedTelemetryKeys.contains(normalized) &&
          !protocolControlKeys.contains(normalized)) {
        supportedValues[normalized] = entry.value;
      }
    }
    if (supportedValues.isEmpty) return state;
    final merged = <String, String>{...state.telemetry.raw, ...supportedValues};
    var telemetry = state.telemetry.copyWith(raw: merged, updatedAtMillis: now);
    for (final entry in supportedValues.entries) {
      final value = entry.value;
      switch (entry.key) {
        case 'VOLTAGE':
          telemetry = telemetry.copyWith(voltage: value);
        case 'HOT':
          telemetry = telemetry.copyWith(hotSideC: value);
        case 'BATTERY':
          telemetry = telemetry.copyWith(batteryC: value);
        case 'FAN':
          telemetry = telemetry.copyWith(fan: value.toUpperCase());
        case 'PELTIER':
          telemetry = telemetry.copyWith(peltier: value.toUpperCase());
        case 'ADAPTIVE':
          telemetry = telemetry.copyWith(adaptive: value.toUpperCase());
        case 'FAN_SPEED':
          telemetry = telemetry.copyWith(fanSpeed: value);
        case 'BRIGHTNESS':
          telemetry = telemetry.copyWith(brightness: value);
        case 'RGB':
          telemetry = telemetry.copyWith(rgb: value.toUpperCase());
        case 'MODE':
          telemetry = telemetry.copyWith(mode: value);
        case 'LED_SYNC':
          final parts = value.split(',');
          telemetry = telemetry.copyWith(
            mode: parts.first,
            ledPhaseMs: parts.length > 1 ? int.tryParse(parts[1].trim()) : null,
            ledCycleMs: parts.length > 2 ? int.tryParse(parts[2].trim()) : null,
          );
        case 'VERSION':
          telemetry = telemetry.copyWith(firmwareVersion: value);
        case 'VOLTAGE_LOCK':
          telemetry = telemetry.copyWith(voltageLock: value.toUpperCase());
        case 'ADAPTIVE_PROFILE':
          telemetry = telemetry.copyWith(adaptiveProfile: value.toUpperCase());
        case 'ADAPTIVE_CEILING':
          telemetry = telemetry.copyWith(adaptiveCeiling: value.toUpperCase());
        case 'TEMP_HOT_LIMIT':
          telemetry = telemetry.copyWith(hotLimit: value);
        case 'BATT_5':
          telemetry = telemetry.copyWith(battery5Limit: value);
        case 'BATT_12':
          telemetry = telemetry.copyWith(battery12Limit: value);
      }
    }
    var next = state.copyWith(telemetry: telemetry);
    final protocol = values['PROTOCOL'];
    if (protocol != null) {
      next = next.copyWith(
        protocolValid: protocol.trim().toLowerCase() == 'p1',
      );
    }
    final session = values['BLE_SESSION'];
    if (session != null) {
      next = next.copyWith(
        syncReadyAck:
            next.syncReadyAck && session.trim().toUpperCase() == 'READY',
      );
    }
    return _readiness(next);
  }

  static DeviceState _readiness(DeviceState state) {
    final ready =
        state.syncFrameReceived && state.syncReadyAck && state.protocolValid;
    final LinkState linkState;
    if (ready) {
      linkState = LinkState.ready;
    } else if (state.linkState == LinkState.disconnected ||
        state.linkState == LinkState.error) {
      linkState = state.linkState;
    } else if (state.linkState == LinkState.connecting ||
        state.linkState == LinkState.discovering) {
      linkState = state.linkState;
    } else {
      linkState = LinkState.syncing;
    }
    return state.copyWith(linkState: linkState);
  }
}
