/// Firmware-derived P1 control surface.
///
/// Every value here mirrors the JE X FYZ V7.3 sketch, which is the hardware
/// authority: the selector has only 5 V, 9 V and 12 V (GPIO4 = 9 V, GPIO3 =
/// 12 V), fan PWM accepts 50–100 in 10 % steps and only at 12 V outside
/// Adaptive, brightness accepts 1–100, the Hotside limit accepts 40–50 °C, the
/// battery limits accept 20–30 °C and 30–40 °C, and LED mode IDs are 1, 2, 4,
/// 5, 6 and 7 because ID 3 is retired.
///
/// The app must never offer a value the firmware would reject. Anything that
/// is not listed here is not a real capability of the device.
library;

/// One selectable LED effect. The numeric ID is the stable firmware value.
class P1LedMode {
  const P1LedMode(this.id, this.name, this.subtitle);

  final int id;
  final String name;
  final String subtitle;
}

/// Firmware constants and command builders.
abstract final class P1 {
  // Voltage selector.
  static const List<String> rails = <String>['5V', '9V', '12V'];

  // Fan PWM: 50–100 % in 10 % steps, manual 12 V only.
  static const int fanSpeedMin = 50;
  static const int fanSpeedMax = 100;
  static const int fanSpeedStep = 10;

  // RGB brightness.
  static const int brightnessMin = 1;
  static const int brightnessMax = 100;

  // Thermal limits.
  static const int hotLimitMin = 40;
  static const int hotLimitMax = 50;
  static const int battery5Min = 20;
  static const int battery5Max = 30;
  static const int battery12Min = 30;
  static const int battery12Max = 40;

  // Adaptive profiles accepted by the firmware.
  static const String profileHotSide = 'HOTSIDE';
  static const String profileHotSideBattery = 'HOTSIDE_BATTERY';

  // LED effects, in the firmware's stable ID order.
  static const List<P1LedMode> ledModes = <P1LedMode>[
    P1LedMode(1, 'Static', 'One steady colour'),
    P1LedMode(2, 'Breath', 'Slow brightness cycle'),
    P1LedMode(4, 'Comet', 'Single runner with a tail'),
    P1LedMode(5, 'Dual chase', 'Two runners in sequence'),
    P1LedMode(6, 'Left right', 'Mirrored sweep'),
    P1LedMode(7, 'Rainbow', 'Full spectrum, colour fixed'),
  ];

  static bool isRail(String rail) => rails.contains(rail.trim().toUpperCase());

  static int railIndex(String rail) => rails.indexOf(rail.trim().toUpperCase());

  /// Fan speed snapped to the firmware's 10 % grid and clamped to 50–100.
  static int fanSpeed(int requested) {
    final snapped = (requested / fanSpeedStep).round() * fanSpeedStep;
    return snapped.clamp(fanSpeedMin, fanSpeedMax);
  }

  static int brightness(int requested) =>
      requested.clamp(brightnessMin, brightnessMax);

  static P1LedMode? ledModeById(int id) {
    for (final mode in ledModes) {
      if (mode.id == id) return mode;
    }
    return null;
  }

  static P1LedMode? ledModeByName(String name) {
    final normalized = name.trim().toLowerCase();
    for (final mode in ledModes) {
      if (mode.name.toLowerCase() == normalized) return mode;
    }
    return null;
  }

  /// Resolves the effect the firmware is currently running. `LED_SYNC` frames
  /// carry `mode,phaseMs,cycleMs`, so the leading field is the only reliable
  /// source when a plain `MODE` delta is absent.
  static P1LedMode? currentLedMode(String telemetryMode) {
    final head = telemetryMode.split(',').first.trim();
    final id = int.tryParse(head);
    return id == null ? null : ledModeById(id);
  }

  static String voltageCommand(String rail) =>
      'VOLTAGE:${rail.trim().toUpperCase()}';

  static String voltageLockCommand(bool on) =>
      'VOLTAGE_LOCK:${on ? 'ON' : 'OFF'}';

  static String fanSpeedCommand(int percent) => 'FANSPEED:${fanSpeed(percent)}';

  static String modeCommand(int id) => 'MODE:$id';

  static String brightnessCommand(int value) =>
      'BRIGHTNESS:${brightness(value)}';

  static String hotLimitCommand(int celsius) =>
      'HOTLIMIT:${celsius.clamp(hotLimitMin, hotLimitMax)}';

  static String battery5Command(int celsius) =>
      'BATT5:${celsius.clamp(battery5Min, battery5Max)}';

  static String battery12Command(int celsius) =>
      'BATT12:${celsius.clamp(battery12Min, battery12Max)}';

  static String adaptiveCommand(bool on) => 'ADAPTIVE:${on ? 'ON' : 'OFF'}';

  static String adaptiveProfileCommand(String profile) =>
      'ADAPTIVE_PROFILE:${profile.trim().toUpperCase()}';
}
