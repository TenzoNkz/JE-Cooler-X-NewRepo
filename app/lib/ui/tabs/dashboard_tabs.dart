import 'package:material_ui/material_ui.dart';

import '../../design/je_tokens.dart';
import '../../design/widgets/je_widgets.dart';
import '../../domain/models.dart';
import '../state/app_controller.dart';

/// Shared scaffold for the five dashboard tabs: a lock notice when the P1
/// session is not ready, then the tab content.
class _TabScaffold extends StatelessWidget {
  const _TabScaffold({required this.state, required this.children});

  final DeviceState state;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!state.sessionReady)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(JeRadius.input),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
              child: Row(
                children: [
                  Icon(Icons.lock_outline, size: 16, color: theme.colorScheme.onSurfaceVariant),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Controls unlock when the P1 session reaches READY.',
                      style: TextStyle(
                        fontSize: 11,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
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
    return _TabScaffold(
      state: state,
      children: [
        JeSectionTitle('Voltage', subtitle: 'Firmware-reported rail and lock'),
        JeCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: JeMetricTile(
                      icon: Icons.bolt,
                      label: 'MEASURED',
                      value: state.telemetry.voltage,
                      unit: 'V',
                      unavailable: !state.sessionReady,
                    ),
                  ),
                  Expanded(
                    child: JeMetricTile(
                      icon: Icons.lock_outline,
                      label: 'LOCK',
                      value: state.telemetry.voltageLock,
                      unavailable: !state.sessionReady,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final lock in _locks)
                    ChoiceChip(
                      label: Text(lock),
                      selected: state.telemetry.voltageLock.toUpperCase() == lock,
                      onSelected: enabled ? (_) => controller.send('VOLTAGE_LOCK:$lock') : null,
                    ),
                ],
              ),
            ],
          ),
        ),
        JeSectionTitle('Outputs', subtitle: 'Fan and Peltier gating is firmware-enforced'),
        JeCard(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              JeSwitchRow(
                icon: Icons.wind_power,
                label: 'Fan',
                subtitle: 'Cooling airflow',
                stateLabel: state.telemetry.fan,
                value: state.telemetry.fan == 'ON',
                enabled: enabled,
                onChanged: (value) => controller.send(value ? 'FAN:ON' : 'FAN:OFF'),
              ),
              Divider(height: 1, color: Theme.of(context).colorScheme.outlineVariant),
              JeSwitchRow(
                icon: Icons.ac_unit,
                label: 'Peltier',
                subtitle: 'Thermoelectric cooling',
                stateLabel: state.telemetry.peltier,
                value: state.telemetry.peltier == 'ON',
                enabled: enabled,
                onChanged: (value) => controller.send(value ? 'PELTIER:ON' : 'PELTIER:OFF'),
              ),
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
    return _TabScaffold(
      state: state,
      children: [
        JeSectionTitle('Fan speed', subtitle: '0–100%'),
        JeCard(
          child: Row(
            children: [
              Expanded(
                child: Slider(
                  value: fanSpeed.toDouble().clamp(0, 100),
                  max: 100,
                  divisions: 10,
                  label: '$fanSpeed%',
                  onChanged: enabled ? (_) {} : null,
                  onChangeEnd: enabled
                      ? (value) => controller.send('FANSPEED:${value.round()}')
                      : null,
                ),
              ),
              SizedBox(
                width: 48,
                child: Text(
                  '$fanSpeed%',
                  textAlign: TextAlign.end,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
        JeSectionTitle('Adaptive', subtitle: 'Profile-based automatic control'),
        JeCard(
          padding: EdgeInsets.zero,
          child: JeSwitchRow(
            icon: Icons.auto_awesome,
            label: 'Adaptive mode',
            subtitle: 'Firmware decides the profile',
            stateLabel: state.telemetry.adaptive,
            value: state.telemetry.adaptive == 'ON',
            enabled: enabled,
            onChanged: (value) => controller.send(value ? 'ADAPTIVE:ON' : 'ADAPTIVE:OFF'),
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
    return _TabScaffold(
      state: state,
      children: [
        JeSectionTitle('Adaptive profile', subtitle: 'Applied only while Adaptive is on'),
        JeCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final profile in _profiles)
                    ChoiceChip(
                      label: Text(profile),
                      selected: state.telemetry.mode.toUpperCase() == profile,
                      onSelected: enabled
                          ? (_) => controller.send('ADAPTIVE_PROFILE:$profile')
                          : null,
                    ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                state.telemetry.adaptive == 'ON'
                    ? 'Adaptive is active. Manual fan changes stay subordinate to the profile.'
                    : 'Adaptive is off. Manual control is available in the Control tab.',
                style: TextStyle(
                  fontSize: 11,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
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

class LedTab extends StatelessWidget {
  const LedTab({super.key, required this.controller, required this.state});

  final AppController controller;
  final DeviceState state;

  static const List<String> _modes = ['STEADY', 'PULSE', 'SPECTRUM'];

  @override
  Widget build(BuildContext context) {
    final enabled = state.sessionReady;
    final brightness = int.tryParse(state.telemetry.brightness) ?? 0;
    return _TabScaffold(
      state: state,
      children: [
        JeSectionTitle('Lighting', subtitle: 'RGB state reported by firmware'),
        JeCard(
          padding: EdgeInsets.zero,
          child: JeSwitchRow(
            icon: Icons.lightbulb_outline,
            label: 'RGB lighting',
            subtitle: 'Local indicator only',
            stateLabel: state.telemetry.rgb,
            value: state.telemetry.rgb == 'ON',
            enabled: enabled,
            onChanged: (value) => controller.send(value ? 'RGB:ON' : 'RGB:OFF'),
          ),
        ),
        JeSectionTitle('Brightness'),
        JeCard(
          child: Row(
            children: [
              Expanded(
                child: Slider(
                  value: brightness.toDouble().clamp(0, 100),
                  max: 100,
                  divisions: 10,
                  label: '$brightness%',
                  onChanged: enabled ? (_) {} : null,
                  onChangeEnd: enabled
                      ? (value) => controller.send('BRIGHTNESS:${value.round()}')
                      : null,
                ),
              ),
              SizedBox(
                width: 48,
                child: Text(
                  '$brightness%',
                  textAlign: TextAlign.end,
                  style: const TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
        JeSectionTitle('Effect'),
        JeCard(
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final mode in _modes)
                ChoiceChip(
                  label: Text(mode),
                  selected: state.telemetry.mode.toUpperCase() == mode,
                  onSelected: enabled ? (_) => controller.send('MODE:$mode') : null,
                ),
            ],
          ),
        ),
        _CommandResult(state: state),
      ],
    );
  }
}

class TemperatureTab extends StatelessWidget {
  const TemperatureTab({super.key, required this.controller, required this.state});

  final AppController controller;
  final DeviceState state;

  @override
  Widget build(BuildContext context) {
    return _TabScaffold(
      state: state,
      children: [
        JeSectionTitle('Temperature', subtitle: 'Firmware sensors; absent values stay unavailable'),
        JeCard(
          child: Column(
            children: [
              JeMetricTile(
                icon: Icons.local_fire_department_outlined,
                label: 'HOT SIDE',
                value: state.telemetry.hotSideC,
                unit: '°C',
                unavailable: !state.sessionReady,
              ),
              JeMetricTile(
                icon: Icons.battery_std,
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
