import 'package:flutter_test/flutter_test.dart';
import 'package:je_cooler_x/domain/p1_contract.dart';

/// These expectations are copied from the JE X FYZ V7.3 sketch. If a value
/// here changes, the firmware changed first.
void main() {
  test('only the three hardware rails exist', () {
    expect(P1.rails, <String>['5V', '9V', '12V']);
    expect(P1.rails, isNot(contains('15V')));
    expect(P1.rails, isNot(contains('20V')));
    expect(P1.isRail('12v'), isTrue);
    expect(P1.isRail('20V'), isFalse);
    expect(P1.railIndex('9V'), 1);
  });

  test('voltage and lock are different commands', () {
    expect(P1.voltageCommand('12V'), 'VOLTAGE:12V');
    expect(P1.voltageCommand('5v'), 'VOLTAGE:5V');
    expect(P1.voltageLockCommand(true), 'VOLTAGE_LOCK:ON');
    expect(P1.voltageLockCommand(false), 'VOLTAGE_LOCK:OFF');
  });

  test('fan speed snaps to 50-100 in ten percent steps', () {
    expect(P1.fanSpeed(0), 50);
    expect(P1.fanSpeed(49), 50);
    expect(P1.fanSpeed(55), 60);
    expect(P1.fanSpeed(100), 100);
    expect(P1.fanSpeed(140), 100);
    // A request below the floor snaps first, then clamps to 50.
    expect(P1.fanSpeedCommand(37), 'FANSPEED:50');
    expect(P1.fanSpeedCommand(64), 'FANSPEED:60');
    expect(P1.fanSpeedCommand(100), 'FANSPEED:100');
  });

  test('brightness stays inside 1-100', () {
    expect(P1.brightness(0), 1);
    expect(P1.brightness(45), 45);
    expect(P1.brightness(250), 100);
    expect(P1.brightnessCommand(0), 'BRIGHTNESS:1');
  });

  test('thermal limits match the firmware ranges', () {
    expect(P1.hotLimitCommand(39), 'HOTLIMIT:40');
    expect(P1.hotLimitCommand(45), 'HOTLIMIT:45');
    expect(P1.hotLimitCommand(60), 'HOTLIMIT:50');
    expect(P1.battery5Command(35), 'BATT5:30');
    expect(P1.battery5Command(10), 'BATT5:20');
    expect(P1.battery12Command(20), 'BATT12:30');
    expect(P1.battery12Command(45), 'BATT12:40');
  });

  test('LED modes use the stable firmware ids and skip the retired id 3', () {
    expect(P1.ledModes.map((mode) => mode.id), <int>[1, 2, 4, 5, 6, 7]);
    expect(P1.ledModeById(3), isNull);
    expect(P1.modeCommand(4), 'MODE:4');
    expect(P1.ledModeByName('comet')?.id, 4);
    expect(P1.ledModeByName('SPECTRUM'), isNull);
  });

  test('the running effect resolves from a LED_SYNC frame', () {
    expect(P1.currentLedMode('7,120,900')?.name, 'Rainbow');
    expect(P1.currentLedMode('4')?.name, 'Comet');
    expect(P1.currentLedMode('3'), isNull);
    expect(P1.currentLedMode('--'), isNull);
  });

  test('adaptive profiles are the firmware names', () {
    expect(P1.adaptiveCommand(true), 'ADAPTIVE:ON');
    expect(P1.adaptiveProfileCommand('HOTSIDE'), 'ADAPTIVE_PROFILE:HOTSIDE');
    expect(
      P1.adaptiveProfileCommand('hotside_battery'),
      'ADAPTIVE_PROFILE:HOTSIDE_BATTERY',
    );
  });
}
