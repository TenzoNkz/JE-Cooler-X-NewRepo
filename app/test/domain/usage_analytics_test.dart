import 'package:flutter_test/flutter_test.dart';
import 'package:je_cooler_x/data/storage/usage_stats_repository.dart';
import 'package:je_cooler_x/domain/usage_analytics.dart';

const int _now = 1766400000000; // fixed clock keeps every assertion deterministic
const int _minute = 60000;

UsagePoint _point(String metric, String? value, int minutesAgo, {int session = 1}) {
  return UsagePoint(
    metric: metric,
    value: value,
    timestampMillis: _now - minutesAgo * _minute,
    sessionId: session,
  );
}

void main() {
  group('UsageAnalytics', () {
    test('reports an empty window honestly', () {
      final report = UsageAnalytics.build(
        points: const <UsagePoint>[],
        window: UsageWindow.last24h,
        nowMillis: _now,
      );

      expect(report.hasData, isFalse);
      expect(report.sampleCount, 0);
      expect(report.sessionCount, 0);
      expect(report.coveragePercent, isNull);
      expect(report.metrics[UsageMetrics.hot]!.isEmpty, isTrue);
      expect(report.temperature.hasHot, isFalse);
    });

    test('averages samples that fall into the same bucket', () {
      final report = UsageAnalytics.build(
        points: [
          _point(UsageMetrics.hot, '40', 100),
          _point(UsageMetrics.hot, '42', 95),
        ],
        window: UsageWindow.last24h,
        nowMillis: _now,
      );

      final hot = report.metrics[UsageMetrics.hot]!;
      expect(hot.sampleCount, 2);
      expect(hot.average, closeTo(41, 0.001));
      expect(hot.latest, 42);
      expect(hot.minimum, 40);
      expect(hot.maximum, 42);
      final filled = hot.buckets.where((bucket) => bucket.value != null).toList();
      expect(filled.length, 1, reason: 'both samples share one hourly bucket');
      expect(filled.single.value, closeTo(41, 0.001));
      expect(filled.single.samples, 2);
    });

    test('keeps unsampled buckets as gaps instead of inventing values', () {
      final report = UsageAnalytics.build(
        points: [_point(UsageMetrics.hot, '38', 30)],
        window: UsageWindow.last24h,
        nowMillis: _now,
      );

      final buckets = report.metrics[UsageMetrics.hot]!.buckets;
      expect(buckets.length, UsageWindow.last24h.bucketCount);
      expect(buckets.where((bucket) => bucket.value == null).length,
          UsageWindow.last24h.bucketCount - 1);
    });

    test('drops samples outside the selected window', () {
      final points = [
        _point(UsageMetrics.voltage, '12.1', 60),
        _point(UsageMetrics.voltage, '12.4', 60 * 24 * 3),
      ];

      final day = UsageAnalytics.build(
        points: points,
        window: UsageWindow.last24h,
        nowMillis: _now,
      );
      final month = UsageAnalytics.build(
        points: points,
        window: UsageWindow.last30d,
        nowMillis: _now,
      );

      expect(day.metrics[UsageMetrics.voltage]!.sampleCount, 1);
      expect(month.metrics[UsageMetrics.voltage]!.sampleCount, 2);
    });

    test('builds contiguous state segments and an ON share', () {
      final report = UsageAnalytics.build(
        points: [
          _point(UsageMetrics.fan, 'ON', 120),
          _point(UsageMetrics.fan, 'OFF', 60),
        ],
        window: UsageWindow.last24h,
        nowMillis: _now,
      );

      final fan = report.metrics[UsageMetrics.fan]!;
      expect(fan.segments.length, 2);
      expect(fan.segments.first.state, 'ON');
      expect(fan.segments.first.durationMillis, 60 * _minute);
      expect(fan.segments.last.state, 'OFF');
      // The trailing OFF segment runs to now, so ON is a third of the trace.
      expect(fan.onShare, closeTo(0.5, 0.001));
      expect(fan.stateDurationsMillis['ON'], 60 * _minute);
      expect(fan.stateDurationsMillis['OFF'], 60 * _minute);
      expect(fan.latest, isNull, reason: 'state metrics carry no numeric summary');
    });

    test('ignores values that are not ON or OFF', () {
      final report = UsageAnalytics.build(
        points: [_point(UsageMetrics.peltier, 'UNKNOWN', 10)],
        window: UsageWindow.last24h,
        nowMillis: _now,
      );

      final peltier = report.metrics[UsageMetrics.peltier]!;
      expect(peltier.segments, isEmpty);
      expect(peltier.stateDurationsMillis['ON'], 0);
    });

    test('counts hot-side samples at or above the firmware limit', () {
      final report = UsageAnalytics.build(
        points: [
          _point(UsageMetrics.hot, '58', 180),
          _point(UsageMetrics.hot, '61', 120),
          _point(UsageMetrics.hot, '70', 60),
        ],
        window: UsageWindow.last24h,
        nowMillis: _now,
        hotLimitC: 60,
      );

      expect(report.temperature.limitExceedances, 2);
      expect(report.temperature.hotMaximum, 70);
    });

    test('coverage counts only sessions with a firmware HOT sample', () {
      final report = UsageAnalytics.build(
        points: [
          _point(UsageMetrics.hot, '40', 30, session: 1),
          _point(UsageMetrics.voltage, '12.0', 20, session: 2),
        ],
        window: UsageWindow.last24h,
        nowMillis: _now,
      );

      expect(report.sessionCount, 2);
      expect(report.coverageSessions, 1);
      expect(report.coveragePercent, closeTo(50, 0.001));
    });

    test('exposes the 30-day retention window', () {
      final report = UsageAnalytics.build(
        points: const <UsagePoint>[],
        window: UsageWindow.last30d,
        nowMillis: _now,
      );

      expect(report.retentionDays, UsageStatsRepository.retentionDays);
      expect(report.window.bucketCount, 30);
    });
  });
}
