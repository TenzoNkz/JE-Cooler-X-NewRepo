import 'package:material_ui/material_ui.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import '../../design/je_tokens.dart';
import '../../design/widgets/je_animated_icon.dart';
import '../../design/widgets/je_controls.dart';
import '../../design/widgets/je_widgets.dart';
import '../../domain/models.dart';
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
        if (!state.sessionReady)
          const JeInfoBanner(
            message: 'Controls unlock when the P1 session reaches READY.',
          ),
        ...children,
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

  static const List<String> _locks = ['5V', '9V', '12V', '15V', '20V'];

  @override
  Widget build(BuildContext context) {
    final enabled = state.sessionReady;
    final activeLock = state.telemetry.voltageLock.trim().toUpperCase();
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
          'Rail lock',
          subtitle: 'Requested lock, confirmed by firmware',
        ),
        JeCard(
          padding: const EdgeInsets.all(9),
          child: Column(
            children: [
              for (final (index, lock) in _locks.indexed) ...[
                if (index > 0) const SizedBox(height: 8),
                JeSelectRow(
                  badge: lock,
                  title: '$lock rail',
                  subtitle: enabled && activeLock == lock
                      ? 'Active lock — firmware reported'
                      : 'Request lock',
                  selected: activeLock == lock,
                  enabled: enabled,
                  accent: JeAccents.voltage,
                  onTap: () => controller.send('VOLTAGE_LOCK:$lock'),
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

class ControlTab extends StatelessWidget {
  const ControlTab({super.key, required this.controller, required this.state});

  final AppController controller;
  final DeviceState state;

  @override
  Widget build(BuildContext context) {
    final enabled = state.sessionReady;
    final fanSpeed = int.tryParse(state.telemetry.fanSpeed) ?? 0;
    final fanOn = state.telemetry.fan == 'ON';
    final railLevel = jeVoltageVisualLevel(state.telemetry.voltageLock);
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
              JeSliderPanel(
                title: 'Fan speed',
                value: fanSpeed.toDouble(),
                min: 0,
                max: 100,
                divisions: 10,
                enabled: enabled,
                accent: JeAccents.fanSpeed,
                connected: enabled && fanOn,
                voltageLevel: railLevel,
                onChanged: (_) {},
                onChangeEnd: (value) =>
                    controller.send('FANSPEED:${value.round()}'),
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

  static const List<String> _profiles = ['QUIET', 'BALANCED', 'PERFORMANCE'];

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
            subtitle: 'Firmware decides the profile',
            icon: PhosphorIconsRegular.sparkle,
            animatedKind: JeAnimatedIconKind.adaptive,
            accent: JeAccents.adaptive,
            connected: enabled,
            level: adaptiveOn ? 1 : 0,
            stateKnown: state.telemetry.adaptive != 'UNKNOWN',
            value: adaptiveOn,
            enabled: enabled,
            onChanged: (value) =>
                controller.send(value ? 'ADAPTIVE:ON' : 'ADAPTIVE:OFF'),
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
                  title: profile,
                  icon: switch (profile) {
                    'QUIET' => PhosphorIconsRegular.moon,
                    'PERFORMANCE' => PhosphorIconsRegular.rocket,
                    _ => PhosphorIconsRegular.scales,
                  },
                  accent: JeAccents.adaptive,
                  selected: state.telemetry.mode.toUpperCase() == profile,
                  enabled: enabled,
                  onTap: () => controller.send('ADAPTIVE_PROFILE:$profile'),
                ),
              ],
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

  static const List<String> _modes = ['STEADY', 'PULSE', 'SPECTRUM'];

  @override
  Widget build(BuildContext context) {
    final enabled = state.sessionReady;
    final brightness = int.tryParse(state.telemetry.brightness) ?? 0;
    final rgbOn = state.telemetry.rgb == 'ON';
    return _TabScaffold(
      state: state,
      children: [
        JeSectionTitle('Lighting', subtitle: 'RGB state reported by firmware'),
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
                min: 0,
                max: 100,
                divisions: 10,
                enabled: enabled,
                animatedKind: JeAnimatedIconKind.led,
                connected: enabled && rgbOn,
                onChanged: (_) {},
                onChangeEnd: (value) =>
                    controller.send('BRIGHTNESS:${value.round()}'),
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
                  title: mode,
                  icon: switch (mode) {
                    'STEADY' => PhosphorIconsRegular.circleHalf,
                    'PULSE' => PhosphorIconsRegular.waveform,
                    _ => PhosphorIconsRegular.rainbow,
                  },
                  selected: state.telemetry.mode.toUpperCase() == mode,
                  enabled: enabled,
                  onTap: () => controller.send('MODE:$mode'),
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
