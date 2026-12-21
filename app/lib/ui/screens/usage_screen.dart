import 'package:material_ui/material_ui.dart';

import '../../data/storage/usage_stats_repository.dart';
import '../../design/widgets/je_sparkline.dart';
import '../../design/widgets/je_widgets.dart';
import '../state/app_controller.dart';

/// Local 30-day history. Nothing here leaves the device.
class UsageScreen extends StatefulWidget {
  const UsageScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<UsageScreen> createState() => _UsageScreenState();
}

class _UsageScreenState extends State<UsageScreen> {
  static const List<(String, String, Color?)> _metrics = [
    ('HOT', 'Hot side °C', null),
    ('BATTERY', 'Battery °C', null),
    ('VOLTAGE', 'Voltage V', null),
    ('FAN', 'Fan state', null),
    ('PELTIER', 'Peltier state', null),
    ('ADAPTIVE', 'Adaptive state', null),
  ];

  String _selected = 'HOT';
  List<UsagePoint> _points = const <UsagePoint>[];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final points = await widget.controller.usageHistory();
    if (mounted) setState(() => _points = points);
  }

  List<double> get _series {
    final values = <double>[];
    for (final point in _points.where((point) => point.metric == _selected)) {
      final parsed = double.tryParse(point.value ?? '');
      if (parsed != null) values.add(parsed);
    }
    return values;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final series = _series;
    final label = _metrics.firstWhere((metric) => metric.$1 == _selected).$2;
    final latest = series.isEmpty ? null : series.last;
    final min = series.isEmpty ? null : series.reduce((a, b) => a < b ? a : b);
    final max = series.isEmpty ? null : series.reduce((a, b) => a > b ? a : b);

    return Scaffold(
      appBar: AppBar(title: const Text('Usage history')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          JeSectionTitle(
            'Last 30 days',
            subtitle: '${series.length} samples · local only',
          ),
          JeCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final metric in _metrics)
                      ChoiceChip(
                        label: Text(metric.$1),
                        selected: _selected == metric.$1,
                        onSelected: (_) => setState(() => _selected = metric.$1),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
                JeSparkline(values: series),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _Summary(label: 'LATEST', value: latest?.toStringAsFixed(1)),
                    _Summary(label: 'MIN', value: min?.toStringAsFixed(1)),
                    _Summary(label: 'MAX', value: max?.toStringAsFixed(1)),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  label,
                  style: TextStyle(
                    fontSize: 11,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () async {
              await widget.controller.clearUsageHistory();
              await _load();
            },
            icon: const Icon(Icons.delete_outline),
            label: const Text('Clear history'),
          ),
        ],
      ),
    );
  }
}

class _Summary extends StatelessWidget {
  const _Summary({required this.label, required this.value});

  final String label;
  final String? value;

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
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        Text(
          value ?? '--',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w800,
            color: theme.colorScheme.onSurface,
          ),
        ),
      ],
    );
  }
}
