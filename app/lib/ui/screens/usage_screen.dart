import 'package:material_ui/material_ui.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import '../../data/storage/usage_stats_repository.dart';
import '../../design/widgets/je_controls.dart';
import '../../design/widgets/je_line_chart.dart';
import '../../design/widgets/je_timeline.dart';
import '../../design/widgets/je_widgets.dart';
import '../../domain/usage_analytics.dart';
import '../state/app_controller.dart';

/// Local 30-day history with the predecessor's analytics surface.
///
/// Every figure is computed from firmware-origin samples held on this device.
/// Nothing here leaves the phone, and an absent sample is shown as `--` rather
/// than being estimated.
class UsageScreen extends StatefulWidget {
  const UsageScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<UsageScreen> createState() => _UsageScreenState();
}

class _UsageScreenState extends State<UsageScreen> {
  List<UsagePoint> _points = const <UsagePoint>[];
  UsageWindow _window = UsageWindow.last24h;
  String _metric = UsageMetrics.hot;
  int? _nowMillis;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final points = await widget.controller.usageHistory();
    if (!mounted) return;
    setState(() {
      _points = points;
      _nowMillis = DateTime.now().millisecondsSinceEpoch;
      _loading = false;
    });
  }

  UsageReport get _report => UsageAnalytics.build(
    points: _points,
    window: _window,
    nowMillis: _nowMillis ?? 0,
    hotLimitC: widget.controller.settings.hotLimitC.toDouble(),
  );

  Future<void> _clear() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear usage history?'),
        content: const Text(
          'This deletes every local sample on this device. It cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Clear'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await widget.controller.clearUsageHistory();
    await _load();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final report = _report;
    final metric = report.metrics[_metric]!;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Usage history'),
        actions: [
          IconButton(
            tooltip: 'Clear history',
            onPressed: report.hasData ? _clear : null,
            icon: const Icon(PhosphorIconsRegular.trash),
          ),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
              children: [
                JeSectionTitle(
                  'Window',
                  subtitle: 'Local retention is ${report.retentionDays} days',
                ),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final window in UsageWindow.values)
                      ChoiceChip(
                        label: Text(window.label),
                        selected: _window == window,
                        onSelected: (_) => setState(() => _window = window),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                const JeSectionTitle('Metric'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final metricId in UsageMetrics.all)
                      ChoiceChip(
                        label: Text(UsageMetrics.label(metricId)),
                        selected: _metric == metricId,
                        onSelected: (_) => setState(() => _metric = metricId),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                JeSectionTitle(
                  UsageMetrics.label(_metric),
                  subtitle:
                      '${metric.sampleCount} samples in ${report.window.label}',
                ),
                JeCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (metric.isNumeric)
                        JeLineChart(
                          report: metric,
                          reduceMotion: MediaQuery.disableAnimationsOf(context),
                        )
                      else
                        JeStateTimeline(
                          report: metric,
                          onColor: switch (_metric) {
                            UsageMetrics.fan => const Color(0xFF38E3AD),
                            UsageMetrics.peltier => const Color(0xFF18DFFF),
                            _ => const Color(0xFFC05BFF),
                          },
                        ),
                      const SizedBox(height: 12),
                      if (metric.isNumeric)
                        Wrap(
                          spacing: 18,
                          runSpacing: 8,
                          children: [
                            _Stat(label: 'LATEST', value: metric.latest),
                            _Stat(label: 'MIN', value: metric.minimum),
                            _Stat(label: 'MAX', value: metric.maximum),
                            _Stat(label: 'AVG', value: metric.average),
                          ],
                        )
                      else
                        Wrap(
                          spacing: 18,
                          runSpacing: 8,
                          children: [
                            _Stat(
                              label: 'ON SHARE',
                              value: metric.sampleCount == 0
                                  ? null
                                  : metric.onShare * 100,
                              suffix: '%',
                              decimals: 0,
                            ),
                            _Stat(
                              label: 'ON TIME',
                              value:
                                  (metric.stateDurationsMillis['ON'] ?? 0) /
                                  60000,
                              suffix: ' min',
                              decimals: 0,
                            ),
                            _Stat(
                              label: 'OFF TIME',
                              value:
                                  (metric.stateDurationsMillis['OFF'] ?? 0) /
                                  60000,
                              suffix: ' min',
                              decimals: 0,
                            ),
                          ],
                        ),
                      if (!metric.isNumeric) ...[
                        const SizedBox(height: 6),
                        Text(
                          'A gap means no sample was recorded, not that the output was off.',
                          style: TextStyle(
                            fontSize: 10.5,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const JeSectionTitle(
                  'Temperature',
                  subtitle: 'Hot side against the firmware limit',
                ),
                JeCard(
                  child: Column(
                    children: [
                      _TemperatureRow(
                        label: 'HOT SIDE',
                        latest: report.temperature.hotLatest,
                        average: report.temperature.hotAverage,
                        maximum: report.temperature.hotMaximum,
                      ),
                      const Divider(height: 18),
                      _TemperatureRow(
                        label: 'BATTERY',
                        latest: report.temperature.batteryLatest,
                        average: null,
                        maximum: report.temperature.batteryMaximum,
                      ),
                      const Divider(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              'Samples at or above ${widget.controller.settings.hotLimitC}°C',
                              style: const TextStyle(fontSize: 11.5),
                            ),
                          ),
                          Text(
                            '${report.temperature.limitExceedances}',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: report.temperature.limitExceedances > 0
                                  ? theme.colorScheme.error
                                  : theme.colorScheme.onSurface,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const JeSectionTitle(
                  'Coverage',
                  subtitle: 'Verified firmware-origin telemetry',
                ),
                JeCard(
                  child: Column(
                    children: [
                      _CoverageRow(
                        label: 'Sessions',
                        value: '${report.sessionCount}',
                      ),
                      _CoverageRow(
                        label: 'Samples',
                        value: '${report.sampleCount}',
                      ),
                      _CoverageRow(
                        label: 'Sessions with HOT data',
                        value: report.coveragePercent == null
                            ? '--'
                            : '${report.coverageSessions} '
                                  '(${report.coveragePercent!.toStringAsFixed(0)}%)',
                      ),
                    ],
                  ),
                ),
                if (!report.hasData) ...[
                  const SizedBox(height: 10),
                  const JeInfoBanner(
                    message:
                        'No samples in this window yet. History starts once a P1 '
                        'session delivers firmware telemetry.',
                    icon: PhosphorIconsRegular.info,
                  ),
                ],
              ],
            ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.label,
    required this.value,
    this.suffix = '',
    this.decimals = 1,
  });

  final String label;
  final double? value;
  final String suffix;
  final int decimals;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(
            fontSize: 9,
            letterSpacing: 0.6,
            fontWeight: FontWeight.w800,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          value == null ? '--' : '${value!.toStringAsFixed(decimals)}$suffix',
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
      ],
    );
  }
}

class _TemperatureRow extends StatelessWidget {
  const _TemperatureRow({
    required this.label,
    required this.latest,
    required this.average,
    required this.maximum,
  });

  final String label;
  final double? latest;
  final double? average;
  final double? maximum;

  static String _format(double? value) =>
      value == null ? '--' : '${value.toStringAsFixed(1)}°C';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 2),
        Text(
          '${_format(latest)} · avg ${_format(average)} · max ${_format(maximum)}',
          style: TextStyle(
            fontSize: 10.5,
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _CoverageRow extends StatelessWidget {
  const _CoverageRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        children: [
          Expanded(child: Text(label, style: const TextStyle(fontSize: 11.5))),
          Text(
            value,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: theme.colorScheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}
