import 'package:material_ui/material_ui.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import '../../data/storage/settings_repository.dart';
import '../../design/widgets/je_widgets.dart';
import '../state/app_controller.dart';

const Map<String, IconData> _rowIcons = {
  'BATTERY TEMP': PhosphorIconsRegular.batteryCharging,
  'HOT SIDE TEMP': PhosphorIconsRegular.thermometer,
  'VOLTAGE': PhosphorIconsRegular.lightning,
  'ADAPTIVE MODE': PhosphorIconsRegular.arrowsClockwise,
  'PELTIER': PhosphorIconsRegular.snowflake,
  'FAN': PhosphorIconsRegular.fan,
  'FAN SPEED': PhosphorIconsRegular.gauge,
};

/// Home display menu carried over from the predecessor.
///
/// The owner chooses which telemetry rows the dashboard shows. At least one row
/// always stays visible, so the dashboard can never be emptied by accident.
Future<void> showDisplayMenu(BuildContext context, AppController controller) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final settings = controller.settings;
        final hidden = settings.hiddenHomeRows.length;
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              mainAxisSize: MainAxisSize.min,
              children: [
                JeSectionTitle(
                  'Display menu',
                  subtitle: hidden == 0
                      ? 'All ${JeSettings.homeRows.length} rows visible'
                      : '$hidden of ${JeSettings.homeRows.length} rows hidden',
                ),
                JeCard(
                  padding: EdgeInsets.zero,
                  child: Column(
                    children: [
                      for (final row in JeSettings.homeRows)
                        JeSwitchRow(
                          icon: _rowIcons[row] ?? PhosphorIconsRegular.circle,
                          label: row,
                          subtitle: settings.showsHomeRow(row) ? 'Visible' : 'Hidden',
                          value: settings.showsHomeRow(row),
                          onChanged: (_) =>
                              controller.updateSettings(settings.toggleHomeRow(row)),
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'The last visible row cannot be hidden.',
                  style: TextStyle(
                    fontSize: 10.5,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        );
      },
    ),
  );
}
