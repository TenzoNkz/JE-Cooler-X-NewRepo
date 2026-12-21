import 'package:material_ui/material_ui.dart';

import '../../data/storage/settings_repository.dart';
import '../../design/widgets/je_widgets.dart';
import '../../domain/models.dart';
import '../state/app_controller.dart';
import 'floating_monitor_screen.dart';
import 'usage_screen.dart';

/// Device discovery and connection. Scanning only ever starts from an explicit
/// owner action; Auto Connect stays passive.
class ConnectionScreen extends StatefulWidget {
  const ConnectionScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<ConnectionScreen> createState() => _ConnectionScreenState();
}

class _ConnectionScreenState extends State<ConnectionScreen> {
  List<BleDeviceInfo> _devices = const <BleDeviceInfo>[];
  bool _scanning = false;
  String? _error;

  Future<void> _scan() async {
    setState(() {
      _scanning = true;
      _error = null;
    });
    try {
      final devices = await widget.controller.scan();
      if (mounted) setState(() => _devices = devices);
    } catch (error) {
      if (mounted) setState(() => _error = error.toString());
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final state = widget.controller.state;
        return Scaffold(
          appBar: AppBar(title: const Text('Connection')),
          body: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              JeCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            state.deviceName,
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            state.remoteId ?? 'No device selected',
                            style: TextStyle(
                              fontSize: 11,
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    JeStatusPill(
                      label: switch (state.linkState) {
                        LinkState.ready => 'READY',
                        LinkState.error => 'ERROR',
                        LinkState.disconnected => 'OFFLINE',
                        _ => 'BUSY',
                      },
                      tone: switch (state.linkState) {
                        LinkState.ready => JeStatusTone.positive,
                        LinkState.error => JeStatusTone.error,
                        LinkState.disconnected => JeStatusTone.neutral,
                        _ => JeStatusTone.warning,
                      },
                    ),
                  ],
                ),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _error!,
                    style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context).colorScheme.error,
                    ),
                  ),
                ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _scanning ? null : _scan,
                      icon: const Icon(Icons.bluetooth_searching),
                      label: Text(_scanning ? 'Scanning…' : 'Scan for JE Cooler'),
                    ),
                  ),
                  const SizedBox(width: 8),
                  OutlinedButton(
                    onPressed: state.linkState == LinkState.disconnected
                        ? null
                        : () => widget.controller.disconnect(),
                    child: const Text('Disconnect'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_devices.isEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    'No devices yet. Start a scan to look for a JE Cooler advertising the P1 service.',
                    style: TextStyle(
                      fontSize: 11,
                      color: Theme.of(context).colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              for (final device in _devices)
                JeCard(
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              device.name,
                              style: const TextStyle(fontWeight: FontWeight.w700),
                            ),
                            Text(
                              '${device.address} · ${device.rssi} dBm',
                              style: TextStyle(
                                fontSize: 11,
                                color: Theme.of(context).colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                      FilledButton(
                        onPressed: () => widget.controller.connect(device),
                        child: const Text('Connect'),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 12),
              Text(
                'Identity: ${state.identityAuthorization}',
                style: TextStyle(
                  fontSize: 10.5,
                  color: Theme.of(context).colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final settings = controller.settings;
        return Scaffold(
          appBar: AppBar(title: const Text('Settings')),
          body: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              JeSectionTitle('Appearance'),
              JeCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final appearance in JeAppearance.values)
                          ChoiceChip(
                            label: Text(switch (appearance) {
                              JeAppearance.defaultAppearance => 'Default',
                              JeAppearance.light => 'Light',
                              JeAppearance.dark => 'Dark',
                            }),
                            selected: settings.appearance == appearance,
                            onSelected: (_) => controller.updateSettings(
                              settings.copyWith(appearance: appearance),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              JeSectionTitle('Language'),
              JeCard(
                child: Wrap(
                  spacing: 8,
                  children: [
                    for (final language in JeLanguage.values)
                      ChoiceChip(
                        label: Text(language == JeLanguage.english ? 'English' : 'Indonesia'),
                        selected: settings.language == language,
                        onSelected: (_) => controller.updateSettings(
                          settings.copyWith(language: language),
                        ),
                      ),
                  ],
                ),
              ),
              JeSectionTitle('Notifications'),
              JeCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    JeSwitchRow(
                      icon: Icons.health_and_safety_outlined,
                      label: 'Safety alerts',
                      value: settings.notifySafety,
                      onChanged: (value) => controller.updateSettings(
                        settings.copyWith(notifySafety: value),
                      ),
                    ),
                    JeSwitchRow(
                      icon: Icons.memory,
                      label: 'Firmware alerts',
                      value: settings.notifyFirmware,
                      onChanged: (value) => controller.updateSettings(
                        settings.copyWith(notifyFirmware: value),
                      ),
                    ),
                    JeSwitchRow(
                      icon: Icons.bluetooth,
                      label: 'Bluetooth alerts',
                      value: settings.notifyBluetooth,
                      onChanged: (value) => controller.updateSettings(
                        settings.copyWith(notifyBluetooth: value),
                      ),
                    ),
                  ],
                ),
              ),
              JeSectionTitle(
                'Connection',
                subtitle: 'Auto Connect never scans or prompts without your action',
              ),
              JeCard(
                padding: EdgeInsets.zero,
                child: JeSwitchRow(
                  icon: Icons.link,
                  label: 'Auto Connect',
                  subtitle: 'Reconnect passively to the known cooler',
                  value: settings.autoConnect,
                  onChanged: (value) => controller.updateSettings(
                    settings.copyWith(autoConnect: value),
                  ),
                ),
              ),
              JeSectionTitle(
                'Tools',
                subtitle: 'Every tool starts only when you tap it',
              ),
              JeCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (_) => UsageScreen(controller: controller),
                        ),
                      ),
                      icon: const Icon(Icons.insights_outlined),
                      label: const Text('Usage history'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => Navigator.of(context).push<void>(
                        MaterialPageRoute<void>(
                          builder: (_) => FloatingMonitorScreen(controller: controller),
                        ),
                      ),
                      icon: const Icon(Icons.layers_outlined),
                      label: const Text('Floating monitor'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () async {
                        final value = await controller.sendPhoneBatteryTemperature();
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(value == null
                                ? 'Phone battery temperature is unavailable.'
                                : 'Sent PHONE:BT=$value'),
                          ),
                        );
                      },
                      icon: const Icon(Icons.thermostat),
                      label: const Text('Send phone battery temperature'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton.icon(
                      onPressed: () => controller.requestNotificationPermission(),
                      icon: const Icon(Icons.notifications_active_outlined),
                      label: const Text('Allow notifications'),
                    ),
                  ],
                ),
              ),
              JeSectionTitle('Local data'),
              JeCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OutlinedButton(
                      onPressed: () async {
                        await controller.clearUsageHistory();
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Usage history cleared')),
                          );
                        }
                      },
                      child: const Text('Clear 30-day usage history'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: () => controller.forgetKnownCooler(),
                      child: const Text('Forget known cooler'),
                    ),
                  ],
                ),
              ),
              JeSectionTitle('Identity'),
              JeCard(
                child: Text(
                  controller.state.identityAuthorization,
                  style: TextStyle(
                    fontSize: 11,
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
