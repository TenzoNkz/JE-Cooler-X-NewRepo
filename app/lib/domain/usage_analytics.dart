import '../data/storage/usage_stats_repository.dart';

/// Aggregation windows for the local usage history.
enum UsageWindow {
  last24h(Duration(hours: 24), 24, '24 hours'),
  last7d(Duration(days: 7), 28, '7 days'),
  last30d(Duration(days: 30), 30, '30 days');

  const UsageWindow(this.span, this.bucketCount, this.label);

  final Duration span;
  final int bucketCount;
  final String label;

  int get bucketMillis => span.inMilliseconds ~/ bucketCount;
}

/// Metrics the App records. Numeric metrics are charted; state metrics are
/// charted as an on/off timeline.
abstract final class UsageMetrics {
  static const String hot = 'HOT';
  static const String battery = 'BATTERY';
  static const String voltage = 'VOLTAGE';
  static const String fan = 'FAN';
  static const String peltier = 'PELTIER';
  static const String adaptive = 'ADAPTIVE';

  static const List<String> all = [hot, battery, voltage, fan, peltier, adaptive];

  static const Set<String> numeric = {hot, battery, voltage};
  static const Set<String> stateful = {fan, peltier, adaptive};

  static String label(String metric) => switch (metric) {
        hot => 'Hot side',
        battery => 'Battery',
        voltage => 'Voltage',
        fan => 'Fan',
        peltier => 'Peltier',
        adaptive => 'Adaptive',
        _ => metric,
      };

  static String unit(String metric) => switch (metric) {
        hot || battery => '°C',
        voltage => 'V',
        _ => '',
      };

  static bool isNumeric(String metric) => numeric.contains(metric);
}

/// One aggregated chart bucket. `value` is null when the bucket has no sample,
/// which the chart renders as a gap instead of inventing a reading.
class UsageBucket {
  const UsageBucket({required this.startMillis, required this.value, required this.samples});

  final int startMillis;
  final double? value;
  final int samples;
}

/// A continuous period a state metric held one value.
class UsageStateSegment {
  const UsageStateSegment({
    required this.state,
    required this.startMillis,
    required this.endMillis,
  });

  final String state;
  final int startMillis;
  final int endMillis;

  int get durationMillis => endMillis - startMillis;
}

/// Aggregated report for a single metric.
class UsageMetricReport {
  const UsageMetricReport({
    required this.metric,
    required this.buckets,
    required this.segments,
    required this.stateDurationsMillis,
    required this.sampleCount,
    required this.latest,
    required this.minimum,
    required this.maximum,
    required this.average,
  });

  final String metric;
  final List<UsageBucket> buckets;
  final List<UsageStateSegment> segments;
  final Map<String, int> stateDurationsMillis;
  final int sampleCount;
  final double? latest;
  final double? minimum;
  final double? maximum;
  final double? average;

  bool get isNumeric => UsageMetrics.isNumeric(metric);

  bool get isEmpty => sampleCount == 0;

  /// Share of the window in which the state metric reported ON.
  double get onShare {
    if (!UsageMetrics.stateful.contains(metric)) return 0;
    final total = stateDurationsMillis.values.fold<int>(0, (sum, value) => sum + value);
    if (total <= 0) return 0;
    return (stateDurationsMillis['ON'] ?? 0) / total;
  }
}

/// Temperature summary across the hot-side and battery channels.
class UsageTemperatureSummary {
  const UsageTemperatureSummary({
    required this.hotLatest,
    required this.hotMinimum,
    required this.hotMaximum,
    required this.hotAverage,
    required this.batteryLatest,
    required this.batteryMaximum,
    required this.limitExceedances,
  });

  final double? hotLatest;
  final double? hotMinimum;
  final double? hotMaximum;
  final double? hotAverage;
  final double? batteryLatest;
  final double? batteryMaximum;
  final int limitExceedances;

  bool get hasHot => hotLatest != null || hotMaximum != null;
}

/// Full report for one window, including the honest coverage statement.
class UsageReport {
  const UsageReport({
    required this.window,
    required this.generatedAtMillis,
    required this.retentionDays,
    required this.sessionCount,
    required this.sampleCount,
    required this.metrics,
    required this.temperature,
    required this.coverageSessions,
  });

  final UsageWindow window;
  final int generatedAtMillis;
  final int retentionDays;
  final int sessionCount;
  final int sampleCount;
  final Map<String, UsageMetricReport> metrics;
  final UsageTemperatureSummary temperature;

  /// Sessions that produced at least one firmware-origin HOT sample. A session
  /// without one has no verified P1 telemetry coverage, so it is not counted.
  final int coverageSessions;

  bool get hasData => sampleCount > 0;

  /// Verified coverage in percent, or null when no session was recorded.
  double? get coveragePercent {
    if (sessionCount == 0) return null;
    return coverageSessions * 100 / sessionCount;
  }
}

/// Pure aggregation over the local usage history.
///
/// Every entry point takes an explicit `nowMillis` so the report is
/// deterministic in tests and never reads the wall clock implicitly.
abstract final class UsageAnalytics {
  static UsageReport build({
    required List<UsagePoint> points,
    required UsageWindow window,
    required int nowMillis,
    double hotLimitC = 60,
  }) {
    final windowStart = nowMillis - window.span.inMilliseconds;
    final inWindow = points
        .where((point) =>
            point.timestampMillis >= windowStart && point.timestampMillis <= nowMillis)
        .toList()
      ..sort((a, b) => a.timestampMillis.compareTo(b.timestampMillis));

    final sessions = <int>{};
    final metrics = <String, UsageMetricReport>{};
    for (final metric in UsageMetrics.all) {
      final samples = inWindow.where((point) => point.metric == metric).toList();
      for (final sample in samples) {
        sessions.add(sample.sessionId);
      }
      metrics[metric] = _reportFor(
        metric: metric,
        samples: samples,
        window: window,
        windowStart: windowStart,
        nowMillis: nowMillis,
      );
    }
    for (final sample in inWindow) {
      sessions.add(sample.sessionId);
    }

    final hotSessions = inWindow
        .where((point) => point.metric == UsageMetrics.hot && _numeric(point) != null)
        .map((point) => point.sessionId)
        .toSet();

    return UsageReport(
      window: window,
      generatedAtMillis: nowMillis,
      retentionDays: UsageStatsRepository.retentionDays,
      sessionCount: sessions.length,
      sampleCount: inWindow.length,
      metrics: metrics,
      temperature: _temperature(metrics, hotLimitC),
      coverageSessions: hotSessions.length,
    );
  }

  static UsageMetricReport _reportFor({
    required String metric,
    required List<UsagePoint> samples,
    required UsageWindow window,
    required int windowStart,
    required int nowMillis,
  }) {
    final numeric = <(int, double)>[];
    for (final sample in samples) {
      final value = _numeric(sample);
      if (value != null) numeric.add((sample.timestampMillis, value));
    }

    final buckets = <UsageBucket>[];
    if (UsageMetrics.isNumeric(metric)) {
      final bucketMillis = window.bucketMillis;
      for (var index = 0; index < window.bucketCount; index++) {
        final start = windowStart + index * bucketMillis;
        final end = start + bucketMillis;
        final values = numeric
            .where((entry) => entry.$1 >= start && entry.$1 < end)
            .map((entry) => entry.$2)
            .toList();
        buckets.add(UsageBucket(
          startMillis: start,
          value: values.isEmpty
              ? null
              : values.reduce((a, b) => a + b) / values.length,
          samples: values.length,
        ));
      }
    }

    final values = numeric.map((entry) => entry.$2).toList();
    return UsageMetricReport(
      metric: metric,
      buckets: buckets,
      segments: UsageMetrics.stateful.contains(metric)
          ? _segments(samples: samples, windowStart: windowStart, nowMillis: nowMillis)
          : const <UsageStateSegment>[],
      stateDurationsMillis: UsageMetrics.stateful.contains(metric)
          ? _durations(samples: samples, windowStart: windowStart, nowMillis: nowMillis)
          : const <String, int>{},
      sampleCount: samples.length,
      latest: values.isEmpty ? null : values.last,
      minimum: values.isEmpty ? null : values.reduce((a, b) => a < b ? a : b),
      maximum: values.isEmpty ? null : values.reduce((a, b) => a > b ? a : b),
      average: values.isEmpty
          ? null
          : values.reduce((a, b) => a + b) / values.length,
    );
  }

  /// Builds contiguous ON/OFF segments, clipped to the requested window.
  static List<UsageStateSegment> _segments({
    required List<UsagePoint> samples,
    required int windowStart,
    required int nowMillis,
  }) {
    final states = <(int, String)>[];
    for (final sample in samples) {
      final state = _state(sample);
      if (state != null) states.add((sample.timestampMillis, state));
    }
    if (states.isEmpty) return const <UsageStateSegment>[];

    final segments = <UsageStateSegment>[];
    for (var index = 0; index < states.length; index++) {
      final start = states[index].$1 < windowStart ? windowStart : states[index].$1;
      final end = index + 1 < states.length ? states[index + 1].$1 : nowMillis;
      if (end <= start) continue;
      segments.add(UsageStateSegment(
        state: states[index].$2,
        startMillis: start,
        endMillis: end,
      ));
    }
    return segments;
  }

  static Map<String, int> _durations({
    required List<UsagePoint> samples,
    required int windowStart,
    required int nowMillis,
  }) {
    final totals = <String, int>{'ON': 0, 'OFF': 0};
    for (final segment in _segments(
      samples: samples,
      windowStart: windowStart,
      nowMillis: nowMillis,
    )) {
      totals[segment.state] = (totals[segment.state] ?? 0) + segment.durationMillis;
    }
    return totals;
  }

  static UsageTemperatureSummary _temperature(
    Map<String, UsageMetricReport> metrics,
    double hotLimitC,
  ) {
    final hot = metrics[UsageMetrics.hot];
    final battery = metrics[UsageMetrics.battery];
    var exceedances = 0;
    if (hot != null) {
      for (final bucket in hot.buckets) {
        final value = bucket.value;
        if (value != null && value >= hotLimitC) exceedances++;
      }
    }
    return UsageTemperatureSummary(
      hotLatest: hot?.latest,
      hotMinimum: hot?.minimum,
      hotMaximum: hot?.maximum,
      hotAverage: hot?.average,
      batteryLatest: battery?.latest,
      batteryMaximum: battery?.maximum,
      limitExceedances: exceedances,
    );
  }

  static double? _numeric(UsagePoint point) => double.tryParse(point.value ?? '');

  static String? _state(UsagePoint point) {
    final raw = point.value?.trim().toUpperCase();
    if (raw == 'ON' || raw == 'OFF') return raw;
    return null;
  }
}
