import 'package:flutter_test/flutter_test.dart';
import 'package:je_cooler_x/domain/device_state_reducer.dart';
import 'package:je_cooler_x/domain/models.dart';

void main() {
  group('DeviceStateReducer', () {
    test('applies telemetry lines with firmware provenance', () {
      var state = DeviceStateReducer.reduce(
        const DeviceState(linkState: LinkState.syncing),
        const LineReceived('VOLTAGE:12.4', 100),
      );
      state = DeviceStateReducer.reduce(state, const LineReceived('hot:31.2', 200));
      expect(state.telemetry.voltage, '12.4');
      expect(state.telemetry.hotSideC, '31.2');
      expect(state.telemetry.updatedAtMillis, 200);
      expect(state.telemetry.raw['HOT'], '31.2');
    });

    test('splits an LED_SYNC frame into effect, phase and cycle', () {
      var state = DeviceStateReducer.reduce(
        const DeviceState(linkState: LinkState.syncing),
        const LineReceived('LED_SYNC:5,420,1100', 300),
      );
      expect(state.telemetry.mode, '5');
      expect(state.telemetry.ledPhaseMs, 420);
      expect(state.telemetry.ledCycleMs, 1100);

      // A frame that only names the effect leaves the previous timing alone
      // rather than inventing a phase the firmware never sent.
      state = DeviceStateReducer.reduce(
        state,
        const LineReceived('LED_SYNC:7', 400),
      );
      expect(state.telemetry.mode, '7');
    });

    test('ignores unsupported keys and protocol control lines', () {
      var state = DeviceStateReducer.reduce(
        const DeviceState(linkState: LinkState.syncing),
        const LineReceived('PROTOCOL:P1', 1),
      );
      expect(state.protocolValid, isFalse);
      expect(state.telemetry.raw, isEmpty);
      state = DeviceStateReducer.reduce(state, const LineReceived('UNKNOWN:1', 2));
      expect(state.telemetry.raw, isEmpty);
    });

    test('reaches READY only after SYNC frame, SYNC_READY ACK and P1 protocol', () {
      var state = const DeviceState(linkState: LinkState.syncing);
      state = DeviceStateReducer.reduce(
        state,
        const SyncFrameReceived('PROTOCOL:P1\nVOLTAGE:12.4\nFAN:ON\nPELTIER:ON', 10),
      );
      expect(state.syncFrameReceived, isTrue);
      expect(state.linkState, LinkState.syncing);
      state = DeviceStateReducer.reduce(state, const LineReceived('ACK:SYNC_READY=OK;REASON=OK', 11));
      expect(state.syncReadyAck, isTrue);
      expect(state.sessionReady, isTrue);
      expect(state.linkState, LinkState.ready);
    });

    test('does not treat a rejected SYNC_READY as ready', () {
      var state = const DeviceState(linkState: LinkState.syncing);
      state = DeviceStateReducer.reduce(state, const SyncFrameReceived('PROTOCOL:P1', 1));
      state = DeviceStateReducer.reduce(state, const AckReceived('SYNC_READY', 'REJECTED'));
      expect(state.syncReadyAck, isFalse);
      expect(state.sessionReady, isFalse);
      expect(state.linkState, LinkState.syncing);
    });

    test('a BLE_SESSION that is not READY clears the SYNC_READY acknowledgement', () {
      var state = const DeviceState(
        linkState: LinkState.ready,
        syncFrameReceived: true,
        syncReadyAck: true,
        protocolValid: true,
      );
      // Protocol control keys are evaluated with the rest of the SYNC snapshot,
      // which matches the established P1 reducer contract.
      state = DeviceStateReducer.reduce(
        state,
        const SyncFrameReceived('PROTOCOL:P1\nVOLTAGE:12.4\nBLE_SESSION:LOST', 5),
      );
      expect(state.telemetry.voltage, '12.4');
      expect(state.syncReadyAck, isFalse);
      expect(state.sessionReady, isFalse);
    });

    test('disconnect clears telemetry, readiness and the remote identity', () {
      final connected = const DeviceState(
        linkState: LinkState.ready,
        remoteId: 'AA:BB',
        syncFrameReceived: true,
        syncReadyAck: true,
        protocolValid: true,
        telemetry: Telemetry(voltage: '12.4', fan: 'ON'),
      );
      final state = DeviceStateReducer.reduce(connected, const LinkChanged(LinkState.disconnected));
      expect(state.remoteId, isNull);
      expect(state.telemetry.voltage, '--');
      expect(state.syncFrameReceived, isFalse);
      expect(state.syncReadyAck, isFalse);
      expect(state.protocolValid, isFalse);
      expect(state.linkState, LinkState.disconnected);
    });

    test('command lifecycle tracks the pending command and final result', () {
      var state = DeviceStateReducer.reduce(const DeviceState(), const CommandStarted('FAN:ON'));
      expect(state.pendingCommand, 'FAN:ON');
      expect(state.lastCommandResult, isNull);
      state = DeviceStateReducer.reduce(state, const CommandFinished('FAN:ON', 'OK'));
      expect(state.pendingCommand, isNull);
      expect(state.lastCommandResult, 'OK');
    });

    test('runtime outputs stay unknown until firmware reports them', () {
      final state = DeviceStateReducer.reduce(
        const DeviceState(linkState: LinkState.syncing),
        const LineReceived('VOLTAGE:12.4', 1),
      );
      expect(state.runtimeOutputsKnown, isFalse);
    });
  });
}
