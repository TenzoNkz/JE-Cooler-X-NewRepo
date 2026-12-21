/// Established P1 command/ACK mapping and send gating.
abstract final class P1CommandContract {
  static String? ackItemForCommand(String command) {
    final c = command.trim().toUpperCase();
    if (c == 'SYNC_READY') return 'SYNC_READY';
    if (c == 'OTAENTER') return 'OTAENTER';
    if (c == 'CLOUDOTA') return 'CLOUDOTA';
    if (c == 'RGB:ON' || c == 'RGB:OFF') return 'RGB';
    if (c.startsWith('MODE:')) return 'MODE';
    if (c.startsWith('BRIGHTNESS:')) return 'BRIGHTNESS';
    if (c.startsWith('COLOR:')) return 'COLOR';
    if (c.startsWith('HOTLIMIT:')) return 'HOTLIMIT';
    if (c.startsWith('BATT5:')) return 'BATT5';
    if (c.startsWith('BATT12:')) return 'BATT12';
    if (c.startsWith('VOLTAGE_LOCK:')) return 'VOLTAGE_LOCK';
    if (c.startsWith('VOLTAGE:')) return 'VOLTAGE';
    if (c == 'FAN:ON' || c == 'FAN:OFF') return 'FAN';
    if (c == 'PELTIER:ON' || c == 'PELTIER:OFF') return 'PELTIER';
    if (c == 'ADAPTIVE:ON' || c == 'ADAPTIVE:OFF') return 'ADAPTIVE';
    if (c.startsWith('ADAPTIVE_PROFILE:')) return 'ADAPTIVE_PROFILE';
    if (c.startsWith('FANSPEED:')) return 'FANSPEED';
    if (c == 'RESET:TEMPERATURE') return 'RESET_TEMPERATURE';
    if (c.startsWith('SSID:')) return 'SSID';
    if (c.startsWith('PASS:')) return 'PASS';
    if (c.startsWith('URL:')) return 'URL';
    if (c.startsWith('VERSION:')) return 'VERSION';
    return null;
  }

  static bool canSendCommand({
    required bool bleReady,
    required bool hasWriteCharacteristic,
    required bool sessionReady,
    required String command,
  }) {
    if (!bleReady || !hasWriteCharacteristic) return false;
    if (sessionReady) return true;
    final normalized = command.trim().toUpperCase();
    return normalized == 'SYNC' || normalized == 'SYNC_READY';
  }

  static (String, String)? expectedTelemetryForCommand(String command) {
    final c = command.trim().toUpperCase();
    if (c == 'FAN:ON') return ('FAN', 'ON');
    if (c == 'FAN:OFF') return ('FAN', 'OFF');
    if (c == 'PELTIER:ON') return ('PELTIER', 'ON');
    if (c == 'PELTIER:OFF') return ('PELTIER', 'OFF');
    if (c == 'ADAPTIVE:ON') return ('ADAPTIVE', 'ON');
    if (c == 'ADAPTIVE:OFF') return ('ADAPTIVE', 'OFF');
    if (c.startsWith('VOLTAGE_LOCK:')) return ('VOLTAGE_LOCK', c.substring(13));
    if (c.startsWith('VOLTAGE:')) return ('VOLTAGE', c.substring(8));
    if (c == 'RGB:ON') return ('RGB', 'ON');
    if (c == 'RGB:OFF') return ('RGB', 'OFF');
    if (c.startsWith('MODE:')) return ('MODE', c.substring(5));
    if (c.startsWith('BRIGHTNESS:')) return ('BRIGHTNESS', c.substring(11));
    if (c.startsWith('COLOR:')) return ('RGB_COLOR', c.substring(6));
    if (c.startsWith('FANSPEED:')) return ('FAN_SPEED', c.substring(9));
    if (c.startsWith('HOTLIMIT:')) return ('TEMP_HOT_LIMIT', c.substring(9));
    if (c.startsWith('BATT5:')) return ('BATT_5', c.substring(6));
    if (c.startsWith('BATT12:')) return ('BATT_12', c.substring(7));
    if (c.startsWith('ADAPTIVE_PROFILE:')) return ('ADAPTIVE_PROFILE', c.substring(17));
    return null;
  }

  static bool requiresResponse(String command) {
    final c = command.trim().toUpperCase();
    return c == 'SYNC' ||
        c == 'SYNC_READY' ||
        c == 'CLOUDOTA' ||
        c == 'OTAENTER' ||
        c.startsWith('VOLTAGE_LOCK:') ||
        c.startsWith('VOLTAGE:') ||
        c.startsWith('SSID:') ||
        c.startsWith('PASS:') ||
        c.startsWith('URL:') ||
        c.startsWith('VERSION:') ||
        c.startsWith('FAN:') ||
        c.startsWith('PELTIER:') ||
        c.startsWith('ADAPTIVE_PROFILE:') ||
        c.startsWith('ADAPTIVE:') ||
        c.startsWith('FANSPEED:') ||
        c.startsWith('HOTLIMIT:') ||
        c.startsWith('BATT5:') ||
        c.startsWith('BATT12:') ||
        c.startsWith('RESET:') ||
        c.startsWith('PHONE:BT=');
  }

  static bool isAckSuccessReason(String reason) {
    const accepted = {'OK', 'ACCEPTED', 'READY', 'STARTING', 'ON', 'OFF'};
    return accepted.contains(reason.trim().toUpperCase());
  }
}

/// Fences late writes from a previous BLE session.
class P1WriteSessionFence {
  int _current = 0;

  int get current => _current;

  int beginSession() => ++_current;

  int invalidate() => ++_current;

  bool isCurrent(int generation) => generation == _current;
}
