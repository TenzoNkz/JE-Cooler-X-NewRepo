import 'package:flutter_test/flutter_test.dart';
import 'package:je_cooler_x/domain/protocol/p1_ack_waiters.dart';
import 'package:je_cooler_x/domain/protocol/p1_command_contract.dart';
import 'package:je_cooler_x/domain/protocol/p1_frame_decoder.dart';
import 'package:je_cooler_x/domain/protocol/p1_telemetry_contract.dart';

void main() {
  group('P1FrameDecoder', () {
    test('decodes newline lines incrementally', () {
      final decoder = P1FrameDecoder();
      expect(decoder.addChunk('VOLTAGE:12.4\nHOT:'), hasLength(1));
      final events = decoder.addChunk('31.2\n');
      expect(events, hasLength(1));
      expect((events.single as P1LineEvent).value, 'HOT:31.2');
    });

    test('extracts an atomic SYNC frame and trailing lines', () {
      final decoder = P1FrameDecoder();
      final events = decoder.addChunk(
        'PROTOCOL:P1\n<SYNC_START>VOLTAGE:12.4\nHOT:30.1<SYNC_END>\nFAN:ON\n',
      );
      expect(events.whereType<P1LineEvent>().map((event) => event.value), ['PROTOCOL:P1', 'FAN:ON']);
      final sync = events.whereType<P1SyncEvent>().single;
      expect(sync.payload, contains('VOLTAGE:12.4'));
    });

    test('keeps an incomplete SYNC frame buffered across chunks', () {
      final decoder = P1FrameDecoder();
      expect(decoder.addChunk('<SYNC_START>VOLTAGE:'), isEmpty);
      final events = decoder.addChunk('12.4<SYNC_END>');
      expect(events.whereType<P1SyncEvent>().single.payload, 'VOLTAGE:12.4');
    });

    test('truncates oversized buffers to the latest SYNC marker', () {
      final decoder = P1FrameDecoder();
      decoder.addChunk('x' * 20000);
      expect(decoder.pendingCharacters, 0);
      decoder.addChunk('y' * 20000 + '<SYNC_START>VOLTAGE:12');
      expect(decoder.pendingCharacters, lessThanOrEqualTo(P1FrameDecoder.maxBufferLength));
      expect(decoder.addChunk('.4<SYNC_END>').whereType<P1SyncEvent>().single.payload, 'VOLTAGE:12.4');
    });

    test('clear drops buffered characters', () {
      final decoder = P1FrameDecoder();
      decoder.addChunk('VOLTAGE:12');
      decoder.clear();
      expect(decoder.pendingCharacters, 0);
    });
  });

  group('P1CommandContract', () {
    test('maps commands to ACK items', () {
      expect(P1CommandContract.ackItemForCommand('SYNC_READY'), 'SYNC_READY');
      expect(P1CommandContract.ackItemForCommand('fan:on'), 'FAN');
      expect(P1CommandContract.ackItemForCommand('VOLTAGE_LOCK:12V'), 'VOLTAGE_LOCK');
      expect(P1CommandContract.ackItemForCommand('FANSPEED:50'), 'FANSPEED');
      expect(P1CommandContract.ackItemForCommand('UNKNOWN:1'), isNull);
    });

    test('gates commands until the session is ready', () {
      expect(
        P1CommandContract.canSendCommand(
          bleReady: true,
          hasWriteCharacteristic: true,
          sessionReady: false,
          command: 'SYNC',
        ),
        isTrue,
      );
      expect(
        P1CommandContract.canSendCommand(
          bleReady: true,
          hasWriteCharacteristic: true,
          sessionReady: false,
          command: 'FAN:ON',
        ),
        isFalse,
      );
      expect(
        P1CommandContract.canSendCommand(
          bleReady: false,
          hasWriteCharacteristic: true,
          sessionReady: true,
          command: 'FAN:ON',
        ),
        isFalse,
      );
    });

    test('reports expected telemetry and required responses', () {
      expect(P1CommandContract.expectedTelemetryForCommand('FAN:ON'), ('FAN', 'ON'));
      expect(P1CommandContract.expectedTelemetryForCommand('MODE:PULSE'), ('MODE', 'PULSE'));
      expect(P1CommandContract.requiresResponse('FAN:OFF'), isTrue);
      expect(P1CommandContract.requiresResponse('MODE:PULSE'), isFalse);
      expect(P1CommandContract.isAckSuccessReason('accepted'), isTrue);
      expect(P1CommandContract.isAckSuccessReason('rejected'), isFalse);
    });
  });

  group('P1TelemetryContract', () {
    test('parses the first colon only and keeps key case', () {
      final entry = P1TelemetryContract.parseLine('URL:http://host:8080')!;
      expect(entry.key, 'URL');
      expect(entry.value, 'http://host:8080');
    });

    test('rejects ACK lines, empty lines and lines without a separator', () {
      expect(P1TelemetryContract.parseLine('ACK:FAN=OK;REASON=OK'), isNull);
      expect(P1TelemetryContract.parseLine(''), isNull);
      expect(P1TelemetryContract.parseLine('NOCOLON'), isNull);
      expect(P1TelemetryContract.parseLine(':value'), isNull);
    });
  });

  group('P1AckWaiters', () {
    test('completes the oldest waiter first per item', () async {
      final waiters = P1AckWaiters();
      final first = waiters.register('FAN');
      final second = waiters.register('FAN');
      expect(waiters.completeNext('FAN', 'OK'), isTrue);
      expect(await first.future, 'OK');
      expect(second.isCompleted, isFalse);
      expect(waiters.completeNext('FAN', 'REJECTED'), isTrue);
      expect(await second.future, 'REJECTED');
      expect(waiters.completeNext('FAN', 'OK'), isFalse);
    });

    test('times out with TIMEOUT and removes the waiter', () async {
      final waiters = P1AckWaiters();
      final waiter = waiters.register('PELTIER');
      expect(await waiters.waitFor(waiter, timeoutMillis: 20), 'TIMEOUT');
      expect(waiters.pendingCount, 0);
    });

    test('cancel and completeAll release every waiter', () async {
      final waiters = P1AckWaiters();
      final cancelled = waiters.register('MODE');
      expect(waiters.cancel(cancelled, 'CANCELLED'), isTrue);
      expect(await cancelled.future, 'CANCELLED');
      final a = waiters.register('FAN');
      final b = waiters.register('RGB');
      expect(waiters.completeAll('DISCONNECTED'), 2);
      expect(await a.future, 'DISCONNECTED');
      expect(await b.future, 'DISCONNECTED');
      expect(waiters.pendingCount, 0);
    });
  });
}
