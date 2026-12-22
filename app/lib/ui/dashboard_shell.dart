import 'dart:math' as math;

import 'package:flutter/services.dart';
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
                                  switchInCurve: Curves.easeOutCubic,
                                  switchOutCurve: Curves.easeInCubic,
                                  transitionBuilder: (child, animation) {
                                    return FadeTransition(
                                      opacity: animation,
                                      child: SlideTransition(
                                        position: Tween<Offset>(
                                          begin: const Offset(0, 0.02),
                                          end: Offset.zero,
                                        ).animate(animation),
                                        child: child,
                                      ),
                                    );
                                  },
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

  /// Labels only, as the predecessor rendered them. Selection reads from a
  /// raised pill on an inset track instead of a near-invisible tint, which was
  /// the predecessor's weakest affordance. The track keeps a 48 dp tap height
  /// while the visible pill stays at the predecessor's 38 dp.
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
    final scheme = Theme.of(context).colorScheme;
    final accent = scheme.primary;
    final trackColor = dark ? const Color(0xFF0B0D11) : const Color(0xFFE7EAF0);
    final selectedColor = dark
        ? Color.alphaBlend(accent.withValues(alpha: .20), const Color(0xFF15181E))
        : Colors.white;
    final selectedBorder = dark
        ? accent.withValues(alpha: .55)
        : const Color(0xFFD2D7E0);
    final selectedText = dark ? Colors.white : const Color(0xFF16181D);
    final unselectedText = dark
        ? const Color(0xFF8B92A1)
        : const Color(0xFF5C6370);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return Padding(
      padding: EdgeInsets.symmetric(
        horizontal: JeSpacing.tabStripHorizontalInset * metrics.scale,
      ),
      child: SizedBox(
        height: JeSpacing.tabStripHeight * metrics.scale,
        child: Stack(
          children: [
            Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: trackColor,
                  borderRadius: BorderRadius.circular(13 * metrics.scale),
                ),
              ),
            ),
            Row(
              children: [
                for (var i = 0; i < tabs.length; i++)
                  Expanded(
                    child: Semantics(
                      container: true,
                      button: true,
                      selected: i == index,
                      inMutuallyExclusiveGroup: true,
                      label: tabs[i],
                      onTap: () => onSelected(i),
                      child: ExcludeSemantics(
                        child: GestureDetector(
                          key: ValueKey<String>('je-tab-${tabs[i]}'),
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            if (i != index) HapticFeedback.selectionClick();
                            onSelected(i);
                          },
                          child: Center(
                            child: AnimatedContainer(
                              duration: reduceMotion
                                  ? Duration.zero
                                  : const Duration(milliseconds: 190),
                              curve: Curves.easeOutCubic,
                              height: JeLayout.tabPillHeight * metrics.scale,
                              width: double.infinity,
                              margin: EdgeInsets.symmetric(
                                horizontal: 3 * metrics.scale,
                              ),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: i == index
                                    ? selectedColor
                                    : Colors.transparent,
                                borderRadius: BorderRadius.circular(
                                  10 * metrics.scale,
                                ),
                                border: Border.all(
                                  color: i == index
                                      ? selectedBorder
                                      : Colors.transparent,
                                ),
                                boxShadow: i == index
                                    ? [
                                        BoxShadow(
                                          color: dark
                                              ? accent.withValues(alpha: .28)
                                              : Colors.black.withValues(
                                                  alpha: .10,
                                                ),
                                          blurRadius: 10 * metrics.scale,
                                          offset: Offset(
                                            0,
                                            2 * metrics.scale,
                                          ),
                                        ),
                                      ]
                                    : null,
                              ),
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  tabs[i],
                                  maxLines: 1,
                                  style: TextStyle(
                                    color: i == index
                                        ? selectedText
                                        : unselectedText,
                                    fontWeight: FontWeight.w900,
                                    fontSize: metrics.font(9.5),
                                    letterSpacing: 0.8 * metrics.scale,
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
          ],
        ),
      ),
    );
  }
}
