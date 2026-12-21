import 'package:material_ui/material_ui.dart';

import 'data/ble/je_ble_repository.dart';
import 'data/platform/notification_service.dart';
import 'data/platform/platform_bridge.dart';
import 'data/storage/settings_repository.dart';
import 'data/storage/usage_stats_repository.dart';
import 'design/je_theme.dart';
import 'ui/dashboard_shell.dart';
import 'ui/state/app_controller.dart';

/// JE Cooler X application shell.
class JeCoolerApp extends StatefulWidget {
  const JeCoolerApp({super.key, required this.controller});

  final AppController controller;

  @override
  State<JeCoolerApp> createState() => _JeCoolerAppState();
}

class _JeCoolerAppState extends State<JeCoolerApp> {
  @override
  void initState() {
    super.initState();
    widget.controller.initialize();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        return MaterialApp(
          title: 'JE X FYZ',
          debugShowCheckedModeBanner: false,
          theme: buildJeTheme(widget.controller.settings.appearance),
          home: DashboardShell(controller: widget.controller),
        );
      },
    );
  }
}

/// Builds the default controller graph for the running App.
AppController buildDefaultController({
  required JeBleRepository repository,
  SettingsRepository? settings,
  UsageStatsRepository? usage,
  PlatformBridge? bridge,
  NotificationService? notifications,
}) {
  return AppController(
    repository: repository,
    settings: settings ?? SettingsRepository(),
    usage: usage ?? UsageStatsRepository(),
    bridge: bridge ?? const PlatformBridge(),
    notifications: notifications,
  );
}
