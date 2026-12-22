import 'package:material_ui/material_ui.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import '../../design/je_tokens.dart';
import '../../design/je_motion.dart';
import '../../design/widgets/je_animated_icon.dart';
import '../../design/widgets/je_controls.dart';
import '../../design/widgets/je_led_pattern_swatch.dart';
import '../../design/widgets/je_led_strip_preview.dart';
import '../../design/widgets/je_widgets.dart';
import '../../domain/models.dart';
import '../../domain/p1_contract.dart';
import '../state/app_controller.dart';

/// Shared scaffold for the five dashboard tabs: the P1 lock notice followed by
/// the tab content, composed from the established JE row/card primitives.
class _TabScaffold extends StatelessWidget {
  const _TabScaffold({required this.state, required this.children});

  final DeviceState state;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        AnimatedSize(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: state.sessionReady
              ? const SizedBox(width: double.infinity)
              : const JeInfoBanner(
                  message: 'Controls unlock when the P1 session reaches READY.',
                ).jeSwapIn(context),
        ),
        // A short stagger reads as the panel settling rather than as a page
        // load; the last child lands early enough to stay out of the worker's
        // way.
        for (final (index, child) in children.indexed)
          child.jeEnter(context, index: index),
      ],
    );
  }
}

class _CommandResult extends StatelessWidget {
  const _CommandResult({required this.state});

  final DeviceState state;

  @override
  Widget build(BuildContext context) {
    final result = state.pendingCommand != null
        ? 'SENDING ${state.pendingCommand}'
        : state.lastCommandResult;
    if (result == null || result.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 8, left: 4),
      child: Text(
        result,
        style: TextStyle(
          fontSize: 10.5,
          color: Theme.of(context).colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class VoltageTab extends StatelessWidget {
  const VoltageTab({super.key, required this.controller, required this.state});

  final AppController controller;
  final DeviceState state;

  @override
  Widget build(BuildContext context) {
    final enabled = state.sessionReady;
    final measured = state.telemetry.voltage.trim().toUpperCase();
    final locked = state.telemetry.voltageLock.toUpperCase() == 'ON';
    final adaptiveOn = state.telemetry.adaptive.toUpperCase() == 'ON';
    // Firmware refuses a rail change while the 5 V lock or Adaptive owns the
    // selector, so the rows are disabled instead of failing silently.
    final railChangeable = enabled && !locked && !adaptiveOn;
    final railNotice = locked
        ? (measured == '5V'
              ? 'Locked at 5V. Voltage selection is disabled.'
              : 'Lock active — returning to 5V. The measured value stays live telemetry.')
        : adaptiveOn
        ? 'Adaptive owns the selector. Turn Adaptive off to choose a rail.'
        : 'Requested rail, confirmed by firmware telemetry.';

    return _TabScaffold(
      state: state,
      children: [
        JeSectionTitle('Voltage', subtitle: 'Firmware-reported rail and lock'),
        JeCard(
          child: Row(
            children: [
              Expanded(
                child: JeMetricTile(
                  icon: PhosphorIconsRegular.lightning,
                  label: 'MEASURED',
                  value: state.telemetry.voltage,
                  unit: 'V',
                  unavailable: !state.sessionReady,
                ),
              ),
              Expanded(
                child: JeMetricTile(
                  icon: PhosphorIconsRegular.lock,
                  label: 'LOCK',
                  value: state.telemetry.voltageLock,
                  unavailable: !state.sessionReady,
                ),
              ),
            ],
          ),
        ),
        JeSectionTitle(
          'Rail',
          subtitle: 'Hardware selector: 5 V, 9 V or 12 V only',
        ),
        JeCard(
          padding: const EdgeInsets.all(9),
          child: Column(
            children: [
              for (final (index, rail) in P1.rails.indexed) ...[
                if (index > 0) const SizedBox(height: 8),
                JeSelectRow(
                  badge: rail,
                  title: '$rail rail',
                  subtitle: measured == rail
                      ? 'Active rail — firmware reported'
                      : 'Request rail',
                  selected: measured == rail,
                  enabled: railChangeable,
                  accent: JeAccents.voltageFor(rail),
                  onTap: () => controller.send(P1.voltageCommand(rail)),
                ),
              ],
            ],
          ),
        ),
        JeSectionTitle(
          'Rail lock',
          subtitle: 'Locks the selector to 5 V until released',
        ),
        JeCard(
          padding: const EdgeInsets.all(9),
          child: JeToggleRow(
            title: '5 V lock',
            subtitle: railNotice,
            icon: PhosphorIconsRegular.lock,
            accent: JeAccents.voltage5,
            connected: enabled,
            level: locked ? 1 : 0,
            stateKnown: state.telemetry.voltageLock != '--',
            value: locked,
            enabled: enabled,
            onChanged: (value) => controller.send(P1.voltageLockCommand(value)),
          ),
        ),
        _CommandResult(state: state),
      ],
    );
  }
}

class ControlTab extends StatelessWidget {
  const ControlTab({super.key, required this.controller, required this.state});

  final AppController controller;
  final DeviceState state;

  @override
  Widget build(BuildContext context) {
    final enabled = state.sessionReady;
    final fanSpeed = int.tryParse(state.telemetry.fanSpeed) ?? 0;
    final fanOn = state.telemetry.fan == 'ON';
    final railLevel = jeVoltageVisualLevel(state.telemetry.voltage);
    final fanSpeedEditable =
        enabled &&
        fanOn &&
        state.telemetry.adaptive.toUpperCase() != 'ON' &&
        state.telemetry.voltage.trim().toUpperCase() == '12V';
    return _TabScaffold(
      state: state,
      children: [
        JeSectionTitle(
          'Outputs',
          subtitle: 'Fan and Peltier gating is firmware-enforced',
        ),
        JeCard(
          padding: const EdgeInsets.all(9),
          child: Column(
            children: [
              JeToggleRow(
                title: 'Peltier',
                subtitle: 'Thermoelectric cooling',
                icon: PhosphorIconsRegular.snowflake,
                animatedKind: JeAnimatedIconKind.peltier,
                accent: JeAccents.peltier,
                connected: enabled,
                level: state.telemetry.peltier == 'ON' ? 1 : 0,
                voltageLevel: railLevel,
                stateKnown: state.telemetry.peltier != 'UNKNOWN',
                value: state.telemetry.peltier == 'ON',
                enabled: enabled,
                onChanged: (value) =>
                    controller.send(value ? 'PELTIER:ON' : 'PELTIER:OFF'),
              ),
              const SizedBox(height: 8),
              JeToggleRow(
                title: 'Fan',
                subtitle: 'Cooling airflow',
                icon: PhosphorIconsRegular.fan,
                animatedKind: JeAnimatedIconKind.fan,
                accent: JeAccents.fan,
                connected: enabled,
                level: fanSpeed / 100,
                voltageLevel: railLevel,
                stateKnown: state.telemetry.fan != 'UNKNOWN',
                value: fanOn,
                enabled: enabled,
                onChanged: (value) =>
                    controller.send(value ? 'FAN:ON' : 'FAN:OFF'),
              ),
              const SizedBox(height: 10),
              // Firmware accepts 50–100 in 10 % steps and only at 12 V while
              // Adaptive is off, so the control says that instead of offering
              // a range the device would reject.
              JeSliderPanel(
                title: 'Fan speed',
                value: fanSpeed
                    .clamp(P1.fanSpeedMin, P1.fanSpeedMax)
                    .toDouble(),
                min: P1.fanSpeedMin.toDouble(),
                max: P1.fanSpeedMax.toDouble(),
                divisions: (P1.fanSpeedMax - P1.fanSpeedMin) ~/ P1.fanSpeedStep,
                enabled: fanSpeedEditable,
                accent: JeAccents.fanSpeed,
                connected: fanSpeedEditable,
                voltageLevel: railLevel,
                onChanged: (_) {},
                onChangeEnd: (value) =>
                    controller.send(P1.fanSpeedCommand(value.round())),
              ),
              if (!fanSpeedEditable)
                Padding(
                  padding: const EdgeInsets.only(top: 6, left: 4),
                  child: Text(
                    'Fan speed needs 12 V, Fan on and Adaptive off.',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        ),
        _CommandResult(state: state),
      ],
    );
  }
}

class AdaptiveTab extends StatelessWidget {
  const AdaptiveTab({super.key, required this.controller, required this.state});

  final AppController controller;
  final DeviceState state;

  static const List<(String, String, String)> _profiles = [
    (P1.profileHotSide, 'Hotside', 'Hotside sensor drives every step'),
    (
      P1.profileHotSideBattery,
      'Hotside + battery',
      'Phone battery inside the safe ceiling',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final enabled = state.sessionReady;
    final adaptiveOn = state.telemetry.adaptive == 'ON';
    return _TabScaffold(
      state: state,
      children: [
        JeSectionTitle('Adaptive', subtitle: 'Profile-based automatic control'),
        JeCard(
          padding: const EdgeInsets.all(9),
          child: JeToggleRow(
            title: 'Adaptive mode',
            subtitle: 'Firmware raises and lowers the rail itself',
            icon: PhosphorIconsRegular.sparkle,
            animatedKind: JeAnimatedIconKind.adaptive,
            accent: JeAccents.adaptive,
            connected: enabled,
            level: adaptiveOn ? 1 : 0,
            stateKnown: state.telemetry.adaptive != 'UNKNOWN',
            value: adaptiveOn,
            enabled: enabled,
            onChanged: (value) => controller.send(P1.adaptiveCommand(value)),
          ),
        ),
        JeSectionTitle(
          'Adaptive profile',
          subtitle: 'Applied only while Adaptive is on',
        ),
        JeCard(
          padding: const EdgeInsets.all(9),
          child: Column(
            children: [
              for (final (index, profile) in _profiles.indexed) ...[
                if (index > 0) const SizedBox(height: 8),
                JeChoiceCard(
                  title: profile.$2,
                  subtitle: profile.$3,
                  icon: profile.$1 == P1.profileHotSideBattery
                      ? PhosphorIconsRegular.batteryCharging
                      : PhosphorIconsRegular.thermometer,
                  accent: JeAccents.adaptive,
                  selected:
                      state.telemetry.adaptiveProfile.toUpperCase() ==
                      profile.$1,
                  enabled: enabled && !adaptiveOn,
                  onTap: () =>
                      controller.send(P1.adaptiveProfileCommand(profile.$1)),
                ),
              ],
              if (state.telemetry.adaptiveCeiling != '--')
                Padding(
                  padding: const EdgeInsets.only(top: 8, left: 4),
                  child: Text(
                    'Ceiling reported by firmware: '
                    '${state.telemetry.adaptiveCeiling}',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              const SizedBox(height: 10),
              JeInfoBanner(
                icon: PhosphorIconsRegular.info,
                accent: JeAccents.adaptive,
                message: adaptiveOn
                    ? 'Adaptive is active. Manual fan changes stay subordinate to the profile.'
                    : 'Adaptive is off. Manual control is available in the Control tab.',
              ),
            ],
          ),
        ),
        _CommandResult(state: state),
      ],
    );
  }
}

class LedTab extends StatelessWidget {
  const LedTab({super.key, required this.controller, required this.state});

  final AppController controller;
  final DeviceState state;

  static const List<P1LedMode> _modes = P1.ledModes;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = state.sessionReady;
    final brightness =
        int.tryParse(state.telemetry.brightness) ?? P1.brightnessMin;
    final rgbOn = state.telemetry.rgb == 'ON';
    return _TabScaffold(
      state: state,
      children: [
        JeSectionTitle('Lighting', subtitle: 'RGB state reported by firmware'),
        JeCard(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              JeLedStripPreview(
                modeId: P1.currentLedMode(state.telemetry.mode)?.id,
                active: enabled && rgbOn,
                level: brightness / 100,
                accent: JeAccents.led,
                phaseMs: state.telemetry.ledPhaseMs,
                cycleMs: state.telemetry.ledCycleMs,
                semanticLabel:
                    'LED strip preview, '
                    '${P1.currentLedMode(state.telemetry.mode)?.name ?? 'effect unknown'}, '
                    '${enabled && rgbOn ? 'lit' : 'off'}',
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      P1.currentLedMode(
                            state.telemetry.mode,
                          )?.name.toUpperCase() ??
                          'STRIP PREVIEW',
                      style: TextStyle(
                        fontFamily: JeTypography.display,
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        letterSpacing: .8,
                        color: scheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      enabled
                          ? (rgbOn
                                ? 'Brightness $brightness% · phase from firmware'
                                : 'Strip is off in the selected effect')
                          : 'Lights when the P1 session reaches READY',
                      style: TextStyle(
                        fontSize: 10.5,
                        height: 1.35,
                        color: scheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        JeCard(
          padding: const EdgeInsets.all(9),
          child: Column(
            children: [
              JeToggleRow(
                title: 'RGB lighting',
                subtitle: 'Local indicator only',
                icon: PhosphorIconsRegular.lightbulb,
                animatedKind: JeAnimatedIconKind.led,
                connected: enabled,
                level: brightness / 100,
                stateKnown: state.telemetry.rgb != 'UNKNOWN',
                value: rgbOn,
                enabled: enabled,
                onChanged: (value) =>
                    controller.send(value ? 'RGB:ON' : 'RGB:OFF'),
              ),
              const SizedBox(height: 10),
              JeSliderPanel(
                title: 'Brightness',
                value: brightness.toDouble(),
                min: P1.brightnessMin.toDouble(),
                max: P1.brightnessMax.toDouble(),
                divisions: 10,
                enabled: enabled,
                animatedKind: JeAnimatedIconKind.led,
                connected: enabled && rgbOn,
                onChanged: (_) {},
                onChangeEnd: (value) =>
                    controller.send(P1.brightnessCommand(value.round())),
              ),
            ],
          ),
        ),
        JeSectionTitle('Effect'),
        JeCard(
          padding: const EdgeInsets.all(9),
          child: Column(
            children: [
              for (final (index, mode) in _modes.indexed) ...[
                if (index > 0) const SizedBox(height: 8),
                JeChoiceCard(
                  title: mode.name,
                  subtitle: mode.subtitle,
                  preview: JeLedPatternSwatch(
                    modeId: mode.id,
                    accent: JeAccents.led,
                    width: 26,
                    height: 20,
                  ),
                  accent: JeAccents.led,
                  selected:
                      P1.currentLedMode(state.telemetry.mode)?.id == mode.id,
                  enabled: enabled,
                  onTap: () => controller.send(P1.modeCommand(mode.id)),
                ),
              ],
            ],
          ),
        ),
        _CommandResult(state: state),
      ],
    );
  }
}

class TemperatureTab extends StatelessWidget {
  const TemperatureTab({
    super.key,
    required this.controller,
    required this.state,
  });

  final AppController controller;
  final DeviceState state;

  @override
  Widget build(BuildContext context) {
    final limitsEditable =
        state.sessionReady && state.telemetry.adaptive.toUpperCase() != 'ON';
    return _TabScaffold(
      state: state,
      children: [
        JeSectionTitle(
          'Temperature',
          subtitle: 'Firmware sensors; absent values stay unavailable',
        ),
        JeCard(
          child: Column(
            children: [
              JeMetricTile(
                icon: PhosphorIconsRegular.thermometer,
                label: 'HOT SIDE',
                value: state.telemetry.hotSideC,
                unit: '°C',
                unavailable: !state.sessionReady,
              ),
              JeMetricTile(
                icon: PhosphorIconsRegular.batteryCharging,
                label: 'BATTERY',
                value: state.telemetry.batteryC,
                unit: '°C',
                unavailable: !state.sessionReady,
              ),
            ],
          ),
        ),
        JeSectionTitle(
          'Limits',
          subtitle: 'Firmware rejects these while Adaptive is active',
        ),
        JeCard(
          padding: const EdgeInsets.all(9),
          child: Column(
            children: [
              JeSliderPanel(
                title: 'Hotside limit',
                value: (int.tryParse(state.telemetry.hotLimit) ?? 45)
                    .clamp(P1.hotLimitMin, P1.hotLimitMax)
                    .toDouble(),
                min: P1.hotLimitMin.toDouble(),
                max: P1.hotLimitMax.toDouble(),
                divisions: P1.hotLimitMax - P1.hotLimitMin,
                unit: '°C',
                icon: PhosphorIconsRegular.thermometer,
                enabled: limitsEditable,
                accent: JeAccents.peltier,
                onChanged: (_) {},
                onChangeEnd: (value) =>
                    controller.send(P1.hotLimitCommand(value.round())),
              ),
              const SizedBox(height: 10),
              JeSliderPanel(
                title: 'Battery limit at 5 V',
                value: (int.tryParse(state.telemetry.battery5Limit) ?? 25)
                    .clamp(P1.battery5Min, P1.battery5Max)
                    .toDouble(),
                min: P1.battery5Min.toDouble(),
                max: P1.battery5Max.toDouble(),
                divisions: P1.battery5Max - P1.battery5Min,
                unit: '°C',
                icon: PhosphorIconsRegular.batteryCharging,
                enabled: limitsEditable,
                accent: JeAccents.voltage5,
                onChanged: (_) {},
                onChangeEnd: (value) =>
                    controller.send(P1.battery5Command(value.round())),
              ),
              const SizedBox(height: 10),
              JeSliderPanel(
                title: 'Battery limit at 12 V',
                value: (int.tryParse(state.telemetry.battery12Limit) ?? 35)
                    .clamp(P1.battery12Min, P1.battery12Max)
                    .toDouble(),
                min: P1.battery12Min.toDouble(),
                max: P1.battery12Max.toDouble(),
                divisions: P1.battery12Max - P1.battery12Min,
                unit: '°C',
                icon: PhosphorIconsRegular.batteryCharging,
                enabled: limitsEditable,
                accent: JeAccents.voltage12,
                onChanged: (_) {},
                onChangeEnd: (value) =>
                    controller.send(P1.battery12Command(value.round())),
              ),
              if (!limitsEditable)
                Padding(
                  padding: const EdgeInsets.only(top: 8, left: 4),
                  child: Text(
                    'Turn Adaptive off to change the thermal limits.',
                    style: TextStyle(
                      fontSize: 10.5,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
        ),
        JeSectionTitle('Identity', subtitle: 'Official App authorization'),
        JeCard(
          child: Text(
            state.identityAuthorization,
            style: TextStyle(
              fontSize: 11,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        _CommandResult(state: state),
      ],
    );
  }
}
