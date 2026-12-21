/// P1 telemetry line parsing.
///
/// The protocol key case is preserved; only the first colon separates key and
/// value, and ACK lines are routed separately by the caller.
class P1TelemetryEntry {
  const P1TelemetryEntry(this.key, this.value);

  final String key;
  final String value;
}

abstract final class P1TelemetryContract {
  static P1TelemetryEntry? parseLine(String line) {
    if (line.isEmpty || line.startsWith('ACK:')) return null;
    final separator = line.indexOf(':');
    if (separator <= 0) return null;
    final key = line.substring(0, separator).trim();
    if (key.isEmpty) return null;
    return P1TelemetryEntry(key, line.substring(separator + 1).trim());
  }
}
