import 'package:material_ui/material_ui.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import '../../data/storage/settings_repository.dart';
import '../../design/je_metrics.dart';
import '../../design/je_motion.dart';
import '../../design/je_tokens.dart';
import '../../design/widgets/je_instruments.dart';
import '../../design/widgets/je_notify_card.dart';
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
    final metrics = JeMetrics.of(context);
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
      padding: EdgeInsets.fromLTRB(
        metrics.dp(12),
        metrics.dp(4),
        metrics.dp(12),
        metrics.dp(5),
      ),
      child: Column(
        children: [
          ConstrainedBox(
            constraints: BoxConstraints(minHeight: metrics.dp(48)),
            child: Row(
              children: [
                SizedBox(
                  width: metrics.dp(48),
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    constraints: BoxConstraints.tightFor(
                      width: metrics.dp(48),
                      height: metrics.dp(48),
                    ),
                    tooltip: connected ? 'Disconnect' : 'Bluetooth',
                    icon: Icon(
                      PhosphorIconsRegular.bluetooth,
                      size: metrics.dp(25),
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
                          fontFamily: JeTypography.display,
                          color: headerForeground,
                          fontWeight: FontWeight.w700,
                          fontSize: metrics.font(21),
                          letterSpacing: 0.6 * metrics.scale,
                        ),
                      ),
                      SizedBox(height: metrics.dp(1)),
                      Text(
                        'DEVELOPED BY HORIZON',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontFamily: JeTypography.display,
                          color: mutedSubtitle,
                          fontWeight: FontWeight.w600,
                          fontSize: metrics.font(7.4),
                          letterSpacing: 1.5 * metrics.scale,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: metrics.dp(48),
                  child: IconButton(
                    padding: EdgeInsets.zero,
                    constraints: BoxConstraints.tightFor(
                      width: metrics.dp(48),
                      height: metrics.dp(48),
                    ),
                    tooltip: 'Settings',
                    icon: Icon(
                      PhosphorIconsRegular.gear,
                      size: metrics.dp(25),
                      color: headerForeground,
                    ),
                    onPressed: onOpenSettings,
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: metrics.dp(2)),
          Expanded(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  flex: 12,
                  child: SingleChildScrollView(
                    physics: const ClampingScrollPhysics(),
                    child: Column(
                      children: [
                        if (controller.settings.showsHomeRow('BATTERY TEMP'))
                          JeInstrumentRow(
                            label: 'BATT TEMP',
                            value: battery,
                            unit: battery == '--' ? null : '°C',
                            accent: _thermalColor(battery, palette),
                            glyph: JeGlyph.battery,
                            active: battery != '--',
                            warning: _thermalWarning(battery),
                            level: _fraction(battery, 60),
                            trailing: JeScaleBar(
                              level: _fraction(battery, 60),
                              color: _thermalColor(battery, palette),
                              warning: _thermalWarning(battery),
                            ),
                          ),
                        if (controller.settings.showsHomeRow('HOT SIDE TEMP'))
                          JeInstrumentRow(
                            label: 'HOT SIDE',
                            value: value(telemetry.hotSideC),
                            unit: value(telemetry.hotSideC) == '--'
                                ? null
                                : '°C',
                            accent: _hotColor(
                              telemetry.hotSideC,
                              hotLimit,
                              palette,
                            ),
                            glyph: JeGlyph.thermometer,
                            active: live,
                            warning:
                                live &&
                                _hotWarning(telemetry.hotSideC, hotLimit),
                            level: _fraction(telemetry.hotSideC, hotLimit),
                            trailing: JeLimitBar(
                              level: _fraction(telemetry.hotSideC, hotLimit),
                              color: _hotColor(
                                telemetry.hotSideC,
                                hotLimit,
                                palette,
                              ),
                              limitFraction: 0.82,
                            ),
                          ),
                        if (controller.settings.showsHomeRow('VOLTAGE'))
                          JeInstrumentRow(
                            label: 'VOLTAGE',
                            value: value(telemetry.voltage),
                            accent: JeAccents.voltageFor(telemetry.voltage),
                            glyph: JeGlyph.bolt,
                            active: live,
                            level: _railLevel(telemetry.voltage),
                            trailing: JeScaleBar(
                              level: _railLevel(telemetry.voltage),
                              color: JeAccents.voltageFor(telemetry.voltage),
                            ),
                          ),
                        if (controller.settings.showsHomeRow('ADAPTIVE MODE'))
                          JeInstrumentRow(
                            label: 'ADAPTIVE',
                            value: stateValue(telemetry.adaptive),
                            accent: const Color(0xFFC05BFF),
                            glyph: JeGlyph.adaptive,
                            active: live,
                            level: stateValue(telemetry.adaptive) == 'ON'
                                ? 1
                                : 0,
                            trailing: JeStateLamp(
                              on: stateValue(telemetry.adaptive) == 'ON',
                              color: const Color(0xFFC05BFF),
                            ),
                          ),
                        if (controller.settings.showsHomeRow('PELTIER'))
                          JeInstrumentRow(
                            label: 'PELTIER',
                            value: stateValue(telemetry.peltier),
                            accent: const Color(0xFF18DFFF),
                            glyph: JeGlyph.peltier,
                            active: live,
                            level: stateValue(telemetry.peltier) == 'ON'
                                ? 1
                                : 0,
                            trailing: JeStateLamp(
                              on: stateValue(telemetry.peltier) == 'ON',
                              color: const Color(0xFF18DFFF),
                            ),
                          ),
                        if (controller.settings.showsHomeRow('FAN'))
                          JeInstrumentRow(
                            label: 'FAN',
                            value: stateValue(telemetry.fan),
                            accent: const Color(0xFF38E3AD),
                            glyph: JeGlyph.fan,
                            active: live,
                            level: stateValue(telemetry.fan) == 'ON' ? 1 : 0,
                            trailing: JeStateLamp(
                              on: stateValue(telemetry.fan) == 'ON',
                              color: const Color(0xFF38E3AD),
                            ),
                          ),
                        if (controller.settings.showsHomeRow('FAN SPEED'))
                          JeInstrumentRow(
                            label: 'FAN SPD',
                            value: fanSpeed,
                            accent: const Color(0xFFFFCD38),
                            glyph: JeGlyph.gauge,
                            active: live,
                            level: _fraction(fanSpeed, 100),
                            trailing: JeArcGauge(
                              value: _fraction(fanSpeed, 100),
                              color: const Color(0xFFFFCD38),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                SizedBox(width: metrics.dp(6)),
                Expanded(
                  flex: 11,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final imageHeight = (constraints.maxHeight * 0.99)
                          .clamp(200.0 * metrics.scale, 430.0 * metrics.scale)
                          .toDouble();
                      return Stack(
                        alignment: Alignment.centerRight,
                        children: [
                          // The product render is mostly dark, so on the dark
                          // canvas it needs a faint studio backdrop to read as a
                          // product shot instead of an empty area.
                          if (theme.brightness == Brightness.dark)
                            Positioned.fill(
                              child: IgnorePointer(
                                child: DecoratedBox(
                                  decoration: BoxDecoration(
                                    gradient: RadialGradient(
                                      center: const Alignment(0.25, 0),
                                      radius: 0.72,
                                      colors: [
                                        Colors.white.withValues(alpha: 0.055),
                                        Colors.white.withValues(alpha: 0.0),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          Transform.scale(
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
                          ),
                        ],
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
          SizedBox(height: metrics.dp(2)),
          // Keyed by severity so moving from NOT CONNECTED to P1 SESSION READY
          // reads as a change of state, not as the same card with new words.
          KeyedSubtree(
            key: ValueKey<JeNotifySeverity>(
              JeNotifyCard.fromState(state).severity,
            ),
            child: JeNotifyCard.fromState(state).jeSwapIn(context),
          ),
        ],
      ),
    );
  }

  /// Magnitude of a numeric telemetry string as a 0..1 fraction of [max].
  static double _fraction(String raw, double max) {
    final parsed = double.tryParse(raw);
    if (parsed == null || max <= 0) return 0;
    return (parsed / max).clamp(0.0, 1.0);
  }

  /// 5 V is the lowest rail, 12 V the highest, so the scale reads left to right.
  static double _railLevel(String raw) => switch (raw.trim().toUpperCase()) {
    '5V' => 0.34,
    '9V' => 0.67,
    '12V' => 1,
    _ => 0,
  };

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
