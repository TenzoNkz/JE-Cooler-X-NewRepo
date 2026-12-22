import 'package:material_ui/material_ui.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import '../../data/storage/settings_repository.dart';
import '../../design/je_tokens.dart';
import '../../design/widgets/je_notify_card.dart';
import '../../design/widgets/je_widgets.dart';
import '../../domain/models.dart';
import '../state/app_controller.dart';

/// Legacy-faithful home panel.
///
/// Reproduces the predecessor layout exactly: a 48 dp header with the Bluetooth
/// action on the left and the settings gear on the right, a flex-10 column of
/// seven 45 dp telemetry rows, the product hero on a flex-14 column, and the
/// notification strip underneath. The palette, geometry and accent colours come
/// from the shared tokens, so the panel inherits both App themes.
class JeHomePanel extends StatelessWidget {
  const JeHomePanel({
    super.key,
    required this.state,
    required this.controller,
    required this.onOpenConnection,
    required this.onOpenSettings,
  });

  final DeviceState state;
  final AppController controller;
  final VoidCallback onOpenConnection;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = JePalette.of(
      theme.brightness == Brightness.dark
          ? JeAppearance.defaultAppearance
          : JeAppearance.light,
    );
    final headerForeground = theme.brightness == Brightness.dark
        ? const Color(0xFFF7F8FC)
        : const Color(0xFF16181D);
    final mutedSubtitle = theme.brightness == Brightness.dark
        ? const Color(0xFF737986)
        : const Color(0xFF40444D);
    final connected = state.sessionReady;
    final telemetry = state.telemetry;
    final live = connected;
    final hotLimit = controller.settings.hotLimitC.toDouble();

    String value(String raw) =>
        live && raw.isNotEmpty && raw != 'UNKNOWN' ? raw : '--';
    String stateValue(String raw) {
      if (!live) return '--';
      return raw.toUpperCase() == 'ON'
          ? 'ON'
          : raw.toUpperCase() == 'OFF'
          ? 'OFF'
          : '--';
    }

    final battery = controller.phoneBatteryTempC;
    final fanOn = live && telemetry.fan.toUpperCase() == 'ON';
    final fanSpeed = fanOn && telemetry.fanSpeed != '--'
        ? telemetry.fanSpeed
        : (live ? 'OFF' : '--');

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 5),
      child: Column(
        children: [
          ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48),
            child: Row(
              children: [
                SizedBox(
                  width: 48,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 48,
                      height: 48,
                    ),
                    tooltip: connected ? 'Disconnect' : 'Bluetooth',
                    icon: Icon(
                      PhosphorIconsRegular.bluetooth,
                      size: 25,
                      color: connected
                          ? const Color(0xFF4D8CFF)
                          : headerForeground,
                    ),
                    onPressed: onOpenConnection,
                  ),
                ),
                Expanded(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        state.deviceName,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: headerForeground,
                          fontWeight: FontWeight.w900,
                          fontSize: 19,
                          letterSpacing: 0.2,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        'DEVELOPED BY HORIZON',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: mutedSubtitle,
                          fontWeight: FontWeight.w700,
                          fontSize: 6.8,
                          letterSpacing: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 48,
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints.tightFor(
                      width: 48,
                      height: 48,
                    ),
                    tooltip: 'Settings',
                    icon: Icon(
                      PhosphorIconsRegular.gear,
                      size: 25,
                      color: headerForeground,
                    ),
                    onPressed: onOpenSettings,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 10,
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    child: Column(
                      children: [
                        if (controller.settings.showsHomeRow('BATTERY TEMP'))
                          JeMetricRow(
                            label: 'BATTERY TEMP',
                            value: battery == '--' ? '--' : '$battery °C',
                            accent: _thermalColor(battery, palette),
                            icon: PhosphorIconsRegular.batteryCharging,
                            active: battery != '--',
                            warning: _thermalWarning(battery),
                          ),
                        if (controller.settings.showsHomeRow('HOT SIDE TEMP'))
                          JeMetricRow(
                            label: 'HOT SIDE TEMP',
                            value: value(telemetry.hotSideC) == '--'
                                ? '--'
                                : '${telemetry.hotSideC} °C',
                            accent: _hotColor(
                              telemetry.hotSideC,
                              hotLimit,
                              palette,
                            ),
                            icon: PhosphorIconsRegular.thermometer,
                            active: live,
                            warning:
                                live && _hotWarning(telemetry.hotSideC, hotLimit),
                          ),
                        if (controller.settings.showsHomeRow('VOLTAGE'))
                          JeMetricRow(
                            label: 'VOLTAGE',
                            value: value(telemetry.voltage),
                            accent: const Color(0xFF4D8CFF),
                            icon: PhosphorIconsRegular.lightning,
                            active: live,
                          ),
                        if (controller.settings.showsHomeRow('ADAPTIVE MODE'))
                          JeMetricRow(
                            label: 'ADAPTIVE MODE',
                            value: stateValue(telemetry.adaptive),
                            accent: const Color(0xFFC05BFF),
                            icon: PhosphorIconsRegular.arrowsClockwise,
                            active: live,
                          ),
                        if (controller.settings.showsHomeRow('PELTIER'))
                          JeMetricRow(
                            label: 'PELTIER',
                            value: stateValue(telemetry.peltier),
                            accent: const Color(0xFF18DFFF),
                            icon: PhosphorIconsRegular.snowflake,
                            active: live,
                          ),
                        if (controller.settings.showsHomeRow('FAN'))
                          JeMetricRow(
                            label: 'FAN',
                            value: stateValue(telemetry.fan),
                            accent: const Color(0xFF38E3AD),
                            icon: PhosphorIconsRegular.fan,
                            active: live,
                          ),
                        if (controller.settings.showsHomeRow('FAN SPEED'))
                          JeMetricRow(
                            label: 'FAN SPEED',
                            value: fanSpeed,
                            accent: const Color(0xFFFFCD38),
                            icon: PhosphorIconsRegular.gauge,
                            active: live,
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  flex: 14,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final imageHeight = (constraints.maxHeight * 0.99)
                          .clamp(200.0, 430.0)
                          .toDouble();
                      return Transform.scale(
                        scale: 1.08,
                        alignment: Alignment.centerRight,
                        child: Image.asset(
                          'assets/jexfyzcooler.png',
                          width: double.infinity,
                          height: imageHeight,
                          fit: BoxFit.contain,
                          alignment: Alignment.centerRight,
                          semanticLabel: 'JE Cooler X device',
                        ),
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 2),
          JeNotifyCard.fromState(state),
        ],
      ),
    );
  }

  static Color _thermalColor(String value, JePalette palette) {
    final c = double.tryParse(value);
    if (c == null) return palette.primary;
    if (c >= 45) return palette.error;
    if (c >= 40) return const Color(0xFFFFCD38);
    return const Color(0xFF38E3AD);
  }

  static bool _thermalWarning(String value) {
    final c = double.tryParse(value);
    return c != null && c >= 45;
  }

  static Color _hotColor(String value, double limit, JePalette palette) {
    final c = double.tryParse(value);
    if (c == null) return const Color(0xFF38E3AD);
    if (c >= limit) return palette.error;
    if (c >= limit - 8) return const Color(0xFFFFCD38);
    return const Color(0xFF38E3AD);
  }

  static bool _hotWarning(String value, double limit) {
    final c = double.tryParse(value);
    return c != null && c >= limit;
  }
}
