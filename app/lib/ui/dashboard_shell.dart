import 'package:material_ui/material_ui.dart';

import '../design/je_tokens.dart';
import 'home/home_panel.dart';
import '../domain/models.dart';
import 'screens/screens.dart';
import 'state/app_controller.dart';
import 'tabs/dashboard_tabs.dart';

/// The established JE dashboard composition: status header over a rounded
/// content surface with the Voltage, Control, Adaptive, LED and Temperature tabs.
class DashboardShell extends StatefulWidget {
  const DashboardShell({super.key, required this.controller});

  final AppController controller;

  @override
  State<DashboardShell> createState() => _DashboardShellState();
}

class _DashboardShellState extends State<DashboardShell> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final controller = widget.controller;
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final palette = JePalette.of(controller.settings.appearance);
        final state = controller.state;
        return Scaffold(
          backgroundColor: palette.homeCanvas,
          body: SafeArea(
            bottom: false,
            child: LayoutBuilder(
              builder: (context, constraints) {
                final width = constraints.maxWidth;
                return Column(
                  children: [
                    SizedBox(
                      width: width,
                      height: (constraints.maxHeight * 0.48)
                          .clamp(240.0, JeLayout.homeRegionMaxHeight),
                      child: _HomeRegion(
                        state: state,
                        controller: controller,
                        onOpenConnection: () => _open(
                          context,
                          ConnectionScreen(controller: controller),
                        ),
                        onOpenSettings: () => _open(
                          context,
                          SettingsScreen(controller: controller),
                        ),
                      ),
                    ),
                    Expanded(
                      child: Container(
                        width: width,
                        decoration: BoxDecoration(
                          color: palette.contentSurface,
                          borderRadius: const BorderRadius.vertical(
                            top: Radius.circular(JeLayout.contentSurfaceTopRadius),
                          ),
                        ),
                        child: Column(
                          children: [
                            const SizedBox(height: JeSpacing.tabStripTopGap),
                            _TabStrip(
                              index: _tabIndex,
                              onSelected: (index) => setState(() => _tabIndex = index),
                            ),
                            Expanded(
                              child: AnimatedSwitcher(
                                duration: MediaQuery.disableAnimationsOf(context)
                                    ? JeMotion.reducedMotionTransition
                                    : JeMotion.stateTransition,
                                child: SingleChildScrollView(
                                  key: ValueKey<int>(_tabIndex),
                                  padding: const EdgeInsets.fromLTRB(10, 4, 10, 24),
                                  child: Center(
                                    child: ConstrainedBox(
                                      constraints: const BoxConstraints(
                                        maxWidth: JeLayout.wideContentMaxWidth,
                                      ),
                                      child: _tabBody(controller, state, _tabIndex),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }

  Widget _tabBody(AppController controller, DeviceState state, int index) {
    return switch (index) {
      0 => VoltageTab(controller: controller, state: state),
      1 => ControlTab(controller: controller, state: state),
      2 => AdaptiveTab(controller: controller, state: state),
      3 => LedTab(controller: controller, state: state),
      _ => TemperatureTab(controller: controller, state: state),
    };
  }

  Future<void> _open(BuildContext context, Widget screen) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => screen),
    );
  }
}

class _HomeRegion extends StatelessWidget {
  const _HomeRegion({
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
    return JeHomePanel(
      state: state,
      controller: controller,
      onOpenConnection: onOpenConnection,
      onOpenSettings: onOpenSettings,
    );
  }
}

class _TabStrip extends StatelessWidget {
  const _TabStrip({required this.index, required this.onSelected});

  final int index;
  final ValueChanged<int> onSelected;

  static const List<(String, IconData)> tabs = [
    ('VOLTAGE', Icons.bolt),
    ('CONTROL', Icons.tune),
    ('ADAPTIVE', Icons.auto_awesome),
    ('LED', Icons.lightbulb_outline),
    ('TEMP', Icons.thermostat),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: JeSpacing.tabStripHeight),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: JeSpacing.tabStripHorizontalInset),
        child: Row(
          children: [
            for (var i = 0; i < tabs.length; i++)
              Expanded(
                child: Semantics(
                  selected: i == index,
                  button: true,
                  label: tabs[i].$1,
                  child: InkWell(
                    key: ValueKey<String>('je-tab-${tabs[i].$1}'),
                    borderRadius: BorderRadius.circular(JeRadius.compactControl),
                    onTap: () => onSelected(i),
                    child: Container(
                      constraints: const BoxConstraints(
                        minHeight: JeLayout.minimumTouchTarget,
                      ),
                      margin: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
                      decoration: BoxDecoration(
                        color: i == index
                            ? theme.colorScheme.primary.withValues(alpha: 0.14)
                            : Colors.transparent,
                        borderRadius: BorderRadius.circular(JeRadius.compactControl),
                        border: Border.all(
                          color: i == index
                              ? theme.colorScheme.primary.withValues(alpha: 0.5)
                              : Colors.transparent,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            tabs[i].$2,
                            size: 16,
                            color: i == index
                                ? theme.colorScheme.primary
                                : theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(height: 1),
                          Text(
                            tabs[i].$1,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: JeTypography.tabLabel,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.2,
                              color: i == index
                                  ? theme.colorScheme.primary
                                  : theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}


/// 40dp icon button that keeps three header actions inside a 360dp canvas while
/// still meeting the accessible target through its surrounding padding.
