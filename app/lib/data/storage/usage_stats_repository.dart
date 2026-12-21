import 'package:shared_preferences/shared_preferences.dart';

class UsagePoint {
  const UsagePoint({
    required this.metric,
    required this.value,
    required this.timestampMillis,
    required this.sessionId,
  });

  final String metric;
  final String? value;
  final int timestampMillis;
  final int sessionId;
}

/// Local-only usage history with the established 30-day retention window.
class UsageStatsRepository {
  UsageStatsRepository({SharedPreferences? preferences}) : _preferencesOverride = preferences;

  static const String preferencesName = 'je_usage_stats_v1';
  static const Set<String> supportedMetrics = {
    'HOT',
    'BATTERY',
    'VOLTAGE',
    'FAN',
    'PELTIER',
    'ADAPTIVE',
  };
  static const int retentionDays = 30;
  static const int _millisPerDay = 86400000;

  final SharedPreferences? _preferencesOverride;
  SharedPreferences? _cached;

  Future<SharedPreferences> _prefs() async {
    final override = _preferencesOverride;
    if (override != null) return override;
    return _cached ??= await SharedPreferences.getInstance();
  }

  Future<void> record(
    String metric,
    String? value,
    int sessionId, {
    required int timestampMillis,
  }) async {
    if (!supportedMetrics.contains(metric)) {
      throw ArgumentError.value(metric, 'metric', 'Unsupported usage metric');
    }
    final prefs = await _prefs();
    final current = prefs.getStringList('samples')?.toSet() ?? <String>{};
    current.add([sessionId.toString(), timestampMillis.toString(), metric, value ?? ''].join('|'));
    final cutoff = timestampMillis - retentionDays * _millisPerDay;
    final retained = current.where((row) {
      final parts = row.split('|');
      if (parts.length < 2) return false;
      final timestamp = int.tryParse(parts[1]);
      return timestamp != null && timestamp >= cutoff;
    }).toSet();
    await prefs.setStringList('samples', retained.toList());
  }

  Future<List<UsagePoint>> readAll() async {
    final prefs = await _prefs();
    final points = <UsagePoint>[];
    for (final row in prefs.getStringList('samples') ?? const <String>[]) {
      final parts = row.split('|');
      if (parts.length != 4) continue;
      final timestamp = int.tryParse(parts[1]);
      final session = int.tryParse(parts[0]);
      if (timestamp == null || session == null) continue;
      points.add(UsagePoint(
        metric: parts[2],
        value: parts[3].isEmpty ? null : parts[3],
        timestampMillis: timestamp,
        sessionId: session,
      ));
    }
    points.sort((a, b) => a.timestampMillis.compareTo(b.timestampMillis));
    return points;
  }

  Future<void> clear() async {
    await (await _prefs()).remove('samples');
  }
}
