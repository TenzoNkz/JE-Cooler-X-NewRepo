// AI-MEMORY / TEST CONTRACT
// Checks source ordering for Touch Adaptive-OFF state publication before acknowledgement.
// This is a static source contract, not proof of BLE timing or physical hardware response.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _firmwareSourcePath = '../firmware/sketches/JEXFYZ-V7.3/JEXFYZ-V7.3.ino';

void main() {
  test('Touch Adaptive-OFF publishes authoritative state before its ACK', () {
    final source = File(_firmwareSourcePath).readAsStringSync();
    expect(source, contains('FW_VERSION[] = "V7.3"'));
    final start = source.indexOf('static void executeTouchLong() {');
    final end = source.indexOf('static void processTouchInput()', start);

    expect(start, greaterThanOrEqualTo(0));
    expect(end, greaterThan(start));

    final touchHandler = source.substring(start, end);
    final stateChange = touchHandler.indexOf(
      'setAdaptiveState(false, reason);',
    );
    final successAck = touchHandler.indexOf(
      'sendAck("TOUCH_ADAPTIVE", true, "OFF");',
      stateChange,
    );

    expect(stateChange, greaterThanOrEqualTo(0));
    expect(successAck, greaterThan(stateChange));

    final publication = touchHandler.substring(stateChange, successAck);
    expect(
      publication,
      contains('sendDelta("ADAPTIVE", boolText(adaptiveOn));'),
    );
    expect(
      publication,
      contains(
        'sendDelta("ADAPTIVE_CEILING", voltageToString(adaptiveCeiling));',
      ),
    );
    expect(publication, contains('sendDelta("FAN", boolText(fanOn));'));
    expect(publication, contains('sendDelta("PELTIER", boolText(peltierOn));'));
    expect(publication, contains('sendDelta("FAN_SPEED", String(fanPwm));'));
  });

  test('App consumes Adaptive telemetry as the shared displayed state', () {
    final source = File('lib/main.dart').readAsStringSync();

    expect(
      source,
      contains("case 'ADAPTIVE':\n        adaptiveOn = value == 'ON';"),
    );
    expect(source, contains('adaptiveOn: connected && adaptiveOn,'));
  });
  test('V7.3 Touch single tap follows actual rail in a one-way cycle', () {
    final source = File(_firmwareSourcePath).readAsStringSync();
    expect(source, contains('FW_VERSION[] = "V7.3"'));
    final start = source.indexOf('static void executeTouchSingle() {');
    final end = source.indexOf('static void executeTouchDouble()', start);
    expect(start, isNonNegative);
    expect(end, greaterThan(start));
    final handler = source.substring(start, end);
    expect(handler, contains('currentVoltage == Voltage::V5'));
    expect(handler, contains('? Voltage::V9'));
    expect(
      handler,
      contains('currentVoltage == Voltage::V9 ? Voltage::V12 : Voltage::V5'),
    );
    expect(handler, isNot(contains('touchVoltageAscending')));
    expect(handler, contains('triggerVoltageLockRejectionFlash()'));
  });
}
