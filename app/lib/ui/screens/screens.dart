import 'package:material_ui/material_ui.dart';

import '../state/app_controller.dart';
import 'connection_sheet.dart';
import 'settings_pages.dart';

/// Full-screen connection panel. The same content is available as a modal
/// sheet from the dashboard, so both surfaces stay in step.
class ConnectionScreen extends StatelessWidget {
  const ConnectionScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Connection')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
        child: JeConnectionBody(controller: controller),
      ),
    );
  }
}

/// Settings entry point. Each section opens its own page.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key, required this.controller});

  final AppController controller;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: JeSettingsHub(controller: controller),
    );
  }
}
