import 'package:material_ui/material_ui.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import '../../data/storage/settings_repository.dart';
import '../../design/je_tokens.dart';
import '../../design/widgets/je_controls.dart';
import '../../design/widgets/je_widgets.dart';
import '../../domain/models.dart';
import '../home/display_menu.dart';
import '../state/app_controller.dart';
import 'connection_sheet.dart';
import 'floating_monitor_screen.dart';
import 'usage_screen.dart';

/// Settings hub matching the predecessor's grouped settings pages.
class JeSettingsHub extends StatelessWidget {
  const JeSettingsHub({super.key, required this.controller});

  final AppController controller;

  void _open(BuildContext context, Widget page) {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => page));
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final settings = controller.settings;
        return ListView(
          padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
          children: [
            JeSectionTitle(
              'Appearance',
              subtitle: _appearanceLabel(settings.appearance),
            ),
            JeCard(
              padding: EdgeInsets.zero,
              child: _SettingsTile(
                icon: PhosphorIconsRegular.paintBrush,
                key: const Key('settings-tile-appearance'),
                title: 'Appearance',
                subtitle: _appearanceLabel(settings.appearance),
                onTap: () => _open(
                  context,
                  AppearanceSettingsPage(controller: controller),
                ),
              ),
            ),
            JeSectionTitle(
              'Language',
              subtitle: _languageLabel(settings.language),
            ),
            JeCard(
              padding: EdgeInsets.zero,
              child: _SettingsTile(
                icon: PhosphorIconsRegular.translate,
                key: const Key('settings-tile-language'),
                title: 'Language',
                subtitle: _languageLabel(settings.language),
                onTap: () => _open(
                  context,
                  LanguageSettingsPage(controller: controller),
                ),
              ),
            ),
            JeSectionTitle('Notifications'),
            JeCard(
              padding: EdgeInsets.zero,
              child: _SettingsTile(
                icon: PhosphorIconsRegular.bell,
                key: const Key('settings-tile-notifications'),
                title: 'Notifications',
                subtitle: _notificationSummary(settings),
                onTap: () => _open(
                  context,
                  NotificationsSettingsPage(controller: controller),
                ),
              ),
            ),
            JeSectionTitle('Bluetooth'),
            JeCard(
              padding: EdgeInsets.zero,
              child: _SettingsTile(
                icon: PhosphorIconsRegular.bluetooth,
                key: const Key('settings-tile-bluetooth'),
                title: 'Bluetooth',
                subtitle: settings.autoConnect
                    ? 'Auto Connect is on (passive)'
                    : 'Auto Connect is off',
                onTap: () => _open(
                  context,
                  BluetoothSettingsPage(controller: controller),
                ),
              ),
            ),
            JeSectionTitle('Dashboard and monitor'),
            JeCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _SettingsTile(
                    key: const Key('settings-tile-display-menu'),
                    icon: PhosphorIconsRegular.listDashes,
                    title: 'Display menu',
                    subtitle: settings.hiddenHomeRows.isEmpty
                        ? 'All home rows visible'
                        : '${settings.hiddenHomeRows.length} home rows hidden',
                    onTap: () => showDisplayMenu(context, controller),
                  ),
                  _SettingsTile(
                    icon: PhosphorIconsRegular.deviceMobile,
                    key: const Key('settings-tile-floating-monitor'),
                    title: 'Floating monitor',
                    subtitle: controller.overlayActive
                        ? 'Overlay active'
                        : 'Overlay off',
                    onTap: () => _open(
                      context,
                      FloatingMonitorScreen(controller: controller),
                    ),
                  ),
                  _SettingsTile(
                    icon: PhosphorIconsRegular.chartLineUp,
                    key: const Key('settings-tile-usage'),
                    title: 'Usage history',
                    subtitle: 'Local 30-day retention',
                    onTap: () =>
                        _open(context, UsageScreen(controller: controller)),
                  ),
                ],
              ),
            ),
            JeSectionTitle('About'),
            JeCard(
              padding: EdgeInsets.zero,
              child: _SettingsTile(
                icon: PhosphorIconsRegular.info,
                key: const Key('settings-tile-about'),
                title: 'About JE Cooler X',
                subtitle: 'Version, identity status and licences',
                onTap: () =>
                    _open(context, AboutSettingsPage(controller: controller)),
              ),
            ),
          ],
        );
      },
    );
  }

  static String _appearanceLabel(JeAppearance appearance) =>
      switch (appearance) {
        JeAppearance.defaultAppearance => 'Default',
        JeAppearance.light => 'Light',
        JeAppearance.dark => 'Dark',
      };

  static String _languageLabel(JeLanguage language) =>
      language == JeLanguage.english ? 'English' : 'Indonesia';

  static String _notificationSummary(JeSettings settings) {
    final enabled = <String>[
      if (settings.notifySafety) 'safety',
      if (settings.notifyFirmware) 'firmware',
      if (settings.notifyBluetooth) 'Bluetooth',
    ];
    return enabled.isEmpty ? 'All categories off' : enabled.join(', ');
  }
}

class _SettingsTile extends StatelessWidget {
  const _SettingsTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      button: true,
      label: '$title. $subtitle',
      excludeSemantics: true,
      child: InkWell(
        borderRadius: BorderRadius.circular(JeRadius.card),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: JeLayout.minimumTouchTarget + 8,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Icon(icon, size: 22, color: theme.colorScheme.primary),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 10.5,
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                PhosphorIconsRegular.caretRight,
                size: 20,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Appearance preset picker for the three established themes.
class AppearanceSettingsPage extends StatelessWidget {
  const AppearanceSettingsPage({super.key, required this.controller});

  final AppController controller;

  static const Map<JeAppearance, (String, String)> _options = {
    JeAppearance.defaultAppearance: (
      'Default',
      'Established dark graphite canvas',
    ),
    JeAppearance.light: ('Light', 'Bright canvas with the same geometry'),
    JeAppearance.dark: ('Dark', 'Deepest canvas for night use'),
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Appearance')),
      body: AnimatedBuilder(
        animation: controller,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(12),
          children: [
            JeSectionTitle(
              'Theme',
              subtitle: 'Applies to the dashboard and every panel',
            ),
            for (final entry in _options.entries)
              JeCard(
                padding: EdgeInsets.zero,
                child: JeSelectRow(
                  badge: entry.value.$1.substring(0, 1),
                  title: entry.value.$1,
                  subtitle: entry.value.$2,
                  selected: controller.settings.appearance == entry.key,
                  onTap: () => controller.updateSettings(
                    controller.settings.copyWith(appearance: entry.key),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Language picker. The dashboard stays readable in both presets.
class LanguageSettingsPage extends StatelessWidget {
  const LanguageSettingsPage({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Language')),
      body: AnimatedBuilder(
        animation: controller,
        builder: (context, _) => ListView(
          padding: const EdgeInsets.all(12),
          children: [
            JeSectionTitle('App language'),
            for (final language in JeLanguage.values)
              JeCard(
                padding: EdgeInsets.zero,
                child: JeSelectRow(
                  badge: language == JeLanguage.english ? 'EN' : 'ID',
                  title: language == JeLanguage.english
                      ? 'English'
                      : 'Indonesia',
                  selected: controller.settings.language == language,
                  onTap: () => controller.updateSettings(
                    controller.settings.copyWith(language: language),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Notification category toggles and the platform permission request.
class NotificationsSettingsPage extends StatelessWidget {
  const NotificationsSettingsPage({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: AnimatedBuilder(
        animation: controller,
        builder: (context, _) {
          final settings = controller.settings;
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              JeSectionTitle(
                'Categories',
                subtitle: 'Alerts follow these switches',
              ),
              JeCard(
                padding: EdgeInsets.zero,
                child: Column(
                  children: [
                    JeSwitchRow(
                      icon: PhosphorIconsRegular.shieldWarning,
                      label: 'Safety',
                      subtitle: 'Hot-side and thermal notices',
                      value: settings.notifySafety,
                      onChanged: (value) => controller.updateSettings(
                        settings.copyWith(notifySafety: value),
                      ),
                    ),
                    JeSwitchRow(
                      icon: PhosphorIconsRegular.cpu,
                      label: 'Firmware',
                      subtitle: 'Firmware-origin status messages',
                      value: settings.notifyFirmware,
                      onChanged: (value) => controller.updateSettings(
                        settings.copyWith(notifyFirmware: value),
                      ),
                    ),
                    JeSwitchRow(
                      icon: PhosphorIconsRegular.bluetooth,
                      label: 'Bluetooth',
                      subtitle: 'Link and connection errors',
                      value: settings.notifyBluetooth,
                      onChanged: (value) => controller.updateSettings(
                        settings.copyWith(notifyBluetooth: value),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              JeInfoBanner(
                message:
                    'The App never requests the notification permission on its own. '
                    'Use the button below when you want alerts.',
                icon: PhosphorIconsRegular.bellRinging,
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: controller.requestNotificationPermission,
                icon: const Icon(PhosphorIconsRegular.bellRinging),
                label: const Text('Request notification permission'),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Bluetooth preferences: passive Auto Connect and the remembered cooler.
class BluetoothSettingsPage extends StatefulWidget {
  const BluetoothSettingsPage({super.key, required this.controller});

  final AppController controller;

  @override
  State<BluetoothSettingsPage> createState() => _BluetoothSettingsPageState();
}

class _BluetoothSettingsPageState extends State<BluetoothSettingsPage> {
  String? _knownCooler;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final id = await widget.controller.knownCoolerId();
    if (mounted) setState(() => _knownCooler = id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Bluetooth')),
      body: AnimatedBuilder(
        animation: widget.controller,
        builder: (context, _) {
          final settings = widget.controller.settings;
          return ListView(
            padding: const EdgeInsets.all(12),
            children: [
              JeSectionTitle('Connection behaviour'),
              JeCard(
                padding: EdgeInsets.zero,
                child: JeSwitchRow(
                  icon: PhosphorIconsRegular.plugsConnected,
                  label: 'Auto Connect',
                  subtitle:
                      'Passive only: no prompt and no Bluetooth activation',
                  value: settings.autoConnect,
                  onChanged: (value) => widget.controller.updateSettings(
                    settings.copyWith(autoConnect: value),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              JeSectionTitle(
                'Known cooler',
                subtitle: 'Stored locally on this device',
              ),
              JeCard(
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _knownCooler ?? 'No cooler remembered yet',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    TextButton(
                      onPressed: _knownCooler == null
                          ? null
                          : () async {
                              await widget.controller.forgetKnownCooler();
                              await _load();
                            },
                      child: const Text('Forget'),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: () =>
                    showConnectionSheet(context, widget.controller),
                icon: const Icon(PhosphorIconsRegular.bluetooth),
                label: const Text('Open connection panel'),
              ),
              const SizedBox(height: 8),
              const JeInfoBanner(
                message: 'Bonding, encrypted BLE and SYNC_READY do not authenticate the official App.',
              ),
            ],
          );
        },
      ),
    );
  }
}

/// About page: product identity, honest authorization status and licences.
class AboutSettingsPage extends StatelessWidget {
  const AboutSettingsPage({super.key, required this.controller});

  final AppController controller;

  static const String appVersion = '1.3.0';
  static const String versionName = 'Telegram @horizontalzzz';
  static const String buildLabel = 'Flutter first-party build';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          JeCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'JE Cooler X',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w900),
                ),
                const SizedBox(height: 2),
                Text(
                  'Developed by Horizon',
                  style: TextStyle(
                    fontSize: 10.5,
                    letterSpacing: 1.1,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 10),
                _AboutRow(label: 'VERSION', value: appVersion),
                _AboutRow(label: 'VERSION NAME', value: versionName),
                _AboutRow(label: 'BUILD', value: buildLabel),
                _AboutRow(label: 'PACKAGE', value: 'com.horizontalzzz.jexfyz'),
                _AboutRow(
                  label: 'OFFICIAL APP IDENTITY',
                  value: DeviceAuthorizationStatus.status,
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          const JeInfoBanner(
            message:
                'Encrypted BLE and SYNC_READY do not prove official App identity. '
                'Trusted owner enrollment and Firmware-side signature verification are not deployed.',
          ),
          const SizedBox(height: 8),
          JeSectionTitle('Data', subtitle: 'Local only'),
          const JeCard(
            child: Text(
              'Usage history, settings and the known cooler stay on this device. '
              'The App has no account, backend, analytics or telemetry upload.',
              style: TextStyle(fontSize: 11.5, height: 1.45),
            ),
          ),
          const SizedBox(height: 8),
          OutlinedButton.icon(
            onPressed: () => showLicensePage(
              context: context,
              applicationName: 'JE Cooler X',
              applicationVersion: appVersion,
            ),
            icon: const Icon(PhosphorIconsRegular.fileText),
            label: const Text('Open source licences'),
          ),
        ],
      ),
    );
  }
}

class _AboutRow extends StatelessWidget {
  const _AboutRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 140,
            child: Text(
              label,
              style: TextStyle(
                fontSize: 9,
                letterSpacing: 0.7,
                fontWeight: FontWeight.w800,
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
