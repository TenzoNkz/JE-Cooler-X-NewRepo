import 'package:material_ui/material_ui.dart';

import '../design/je_tokens.dart';
import '../design/widgets/je_status_orb.dart';
import '../design/widgets/je_widgets.dart';
import '../domain/models.dart';
import 'screens/floating_monitor_screen.dart';
import 'screens/screens.dart';
import 'screens/usage_screen.dart';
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
                        onOpenConnection: () => _open(
                          context,
                          ConnectionScreen(controller: controller),
                        ),
                        onOpenSettings: () => _open(
                          context,
                          SettingsScreen(controller: controller),
                        ),
                        onOpenUsage: () => _open(
                          context,
                          UsageScreen(controller: controller),
                        ),
                        onOpenMonitor: () => _open(
                          context,
                          FloatingMonitorScreen(controller: controller),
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
    required this.onOpenConnection,
    required this.onOpenSettings,
    required this.onOpenUsage,
    required this.onOpenMonitor,
  });

  final DeviceState state;
  final VoidCallback onOpenConnection;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenUsage;
  final VoidCallback onOpenMonitor;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final (linkLabel, tone) = switch (state.linkState) {
      LinkState.ready => ('READY', JeStatusTone.positive),
      LinkState.syncing => ('SYNCING', JeStatusTone.warning),
      LinkState.discovering => ('DISCOVERING', JeStatusTone.warning),
      LinkState.connecting => ('CONNECTING', JeStatusTone.warning),
      LinkState.scanning => ('SCANNING', JeStatusTone.warning),
      LinkState.error => ('ERROR', JeStatusTone.error),
      LinkState.disconnected => ('OFFLINE', JeStatusTone.neutral),
    };
    final telemetry = state.telemetry;
    final live = state.sessionReady;
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 8, 14, 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              JeStatusOrb(
                active: state.sessionReady,
                busy: state.linkState == LinkState.connecting ||
                    state.linkState == LinkState.discovering ||
                    state.linkState == LinkState.syncing ||
                    state.linkState == LinkState.scanning,
                failed: state.linkState == LinkState.error,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'JE COOLER X',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.2,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Semantics(
                          button: true,
                          label: 'Connection status $linkLabel. Open device connection.',
                          child: InkWell(
                            borderRadius: BorderRadius.circular(JeRadius.pill),
                            onTap: onOpenConnection,
                            child: JeStatusPill(label: linkLabel, tone: tone),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            state.deviceName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 11,
                              color: theme.colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              _CompactIconButton(
                tooltip: 'Usage history',
                icon: Icons.insights_outlined,
                onPressed: onOpenUsage,
              ),
              _CompactIconButton(
                tooltip: 'Floating monitor',
                icon: Icons.layers_outlined,
                onPressed: onOpenMonitor,
              ),
              _CompactIconButton(
                tooltip: 'Settings',
                icon: Icons.settings_outlined,
                onPressed: onOpenSettings,
              ),
            ],
          ),
          const SizedBox(height: 4),
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(JeRadius.card),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: LayoutBuilder(
                builder: (context, metrics) {
                  final tiles = <Widget>[
                    JeMetricTile(
                      icon: Icons.bolt,
                      label: 'VOLTAGE',
                      value: telemetry.voltage,
                      unit: 'V',
                      unavailable: !live,
                    ),
                    JeMetricTile(
                      icon: Icons.local_fire_department_outlined,
                      label: 'HOT SIDE',
                      value: telemetry.hotSideC,
                      unit: '°C',
                      unavailable: !live,
                    ),
                    JeMetricTile(
                      icon: Icons.battery_std,
                      label: 'BATTERY',
                      value: telemetry.batteryC,
                      unit: '°C',
                      unavailable: !live,
                    ),
                    JeMetricTile(
                      icon: Icons.memory,
                      label: 'FIRMWARE',
                      value: telemetry.firmwareVersion,
                      unavailable: !live,
                    ),
                  ];
                  // Keep the header readable on short screens instead of clipping.
                  final visible = metrics.maxHeight >= 4 * JeLayout.homeMetricRowHeight
                      ? tiles
                      : tiles.take(3).toList();
                  return Column(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: visible,
                  );
                },
              ),
            ),
          ),
          if (state.lastError != null) ...[
            const SizedBox(height: 6),
            Text(
              state.lastError!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 10.5, color: theme.colorScheme.error),
            ),
          ],
        ],
      ),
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
    return SizedBox(
      height: JeSpacing.tabStripHeight,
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
class _CompactIconButton extends StatelessWidget {
  const _CompactIconButton({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: tooltip,
      onPressed: onPressed,
      icon: Icon(icon, size: 20),
      visualDensity: VisualDensity.compact,
      padding: const EdgeInsets.all(6),
      constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
    );
  }
}
