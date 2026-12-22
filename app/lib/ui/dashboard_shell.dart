import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../design/je_metrics.dart';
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
                final metrics = JeMetrics.scaleFor(width);
                return JeMetricsScope(
                  child: Column(
                    children: [
                      SizedBox(
                        width: width,
                        height: math.min(
                          JeLayout.homeRegionHeight * metrics,
                          constraints.maxHeight * 0.62,
                        ),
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
                            borderRadius: BorderRadius.vertical(
                              top: Radius.circular(
                                JeLayout.contentSurfaceTopRadius * metrics,
                              ),
                            ),
                          ),
                          child: Column(
                            children: [
                              SizedBox(
                                height: JeSpacing.tabStripTopGap * metrics,
                              ),
                              _TabStrip(
                                index: _tabIndex,
                                onSelected: (index) =>
                                    setState(() => _tabIndex = index),
                              ),
                              Expanded(
                                child: AnimatedSwitcher(
                                  duration:
                                      MediaQuery.disableAnimationsOf(context)
                                      ? JeMotion.reducedMotionTransition
                                      : JeMotion.stateTransition,
                                  child: SingleChildScrollView(
                                    key: ValueKey<int>(_tabIndex),
                                    padding: EdgeInsets.fromLTRB(
                                      10 * metrics,
                                      4 * metrics,
                                      10 * metrics,
                                      24 * metrics,
                                    ),
                                    child: Center(
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(
                                          maxWidth:
                                              JeLayout.wideContentMaxWidth,
                                        ),
                                        child: _tabBody(
                                          controller,
                                          state,
                                          _tabIndex,
                                        ),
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
                  ),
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
    return Navigator.of(context)
        .push<void>(MaterialPageRoute<void>(builder: (_) => screen));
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

  /// Labels only, exactly as the predecessor rendered them: no icons, one
  /// solid selected pill and a quieter unselected pill.
  static const List<String> tabs = [
    'VOLTAGE',
    'CONTROL',
    'ADAPTIVE',
    'LED',
    'TEMP',
  ];

  @override
  Widget build(BuildContext context) {
    final metrics = JeMetrics.of(context);
    final dark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      height: JeSpacing.tabStripHeight * metrics.scale,
      child: Padding(
        padding: EdgeInsets.symmetric(
          horizontal: JeSpacing.tabStripHorizontalInset * metrics.scale,
        ),
        child: Row(
          children: [
            for (var i = 0; i < tabs.length; i++)
              Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: 2 * metrics.scale),
                  child: Semantics(
                    container: true,
                    button: true,
                    selected: i == index,
                    inMutuallyExclusiveGroup: true,
                    label: tabs[i],
                    onTap: () => onSelected(i),
                    child: ExcludeSemantics(
                      child: InkWell(
                        key: ValueKey<String>('je-tab-${tabs[i]}'),
                        borderRadius: BorderRadius.circular(12 * metrics.scale),
                        onTap: () => onSelected(i),
                        child: Center(
                          child: Container(
                            width: double.infinity,
                            height: JeLayout.tabPillHeight * metrics.scale,
                            alignment: Alignment.center,
                            padding: EdgeInsets.symmetric(
                              horizontal: 3 * metrics.scale,
                            ),
                            decoration: BoxDecoration(
                              color: i == index
                                  ? const Color(0xFF17181C)
                                  : (dark
                                        ? const Color(0xFF22242A)
                                        : const Color(0xFFE4E7EC)),
                              borderRadius: BorderRadius.circular(
                                12 * metrics.scale,
                              ),
                              border: Border.all(
                                color: i == index
                                    ? const Color(0xFF17181C)
                                    : (dark
                                          ? const Color(0xFF30323A)
                                          : const Color(0xFFD6DAE1)),
                              ),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                tabs[i],
                                maxLines: 1,
                                style: TextStyle(
                                  color: i == index
                                      ? Colors.white
                                      : (dark
                                            ? Colors.white70
                                            : const Color(0xFF16181D)),
                                  fontWeight: FontWeight.w900,
                                  fontSize: metrics.font(9),
                                  letterSpacing: 0.05 * metrics.scale,
                                ),
                              ),
                            ),
                          ),
                        ),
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
