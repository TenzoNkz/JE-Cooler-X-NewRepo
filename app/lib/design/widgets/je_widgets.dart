import 'package:material_ui/material_ui.dart';

import '../../data/storage/settings_repository.dart';
import '../../domain/models.dart';
import '../je_tokens.dart';

/// Rounded dashboard card used by every tab section.
class JeCard extends StatelessWidget {
  const JeCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(JeSpacing.cardPadding),
    this.margin = const EdgeInsets.symmetric(vertical: JeSpacing.cardVerticalMargin),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(JeRadius.card),
        border: Border.all(
          color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: .78),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
              alpha: Theme.of(context).brightness == Brightness.dark ? .24 : .07,
            ),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Padding(padding: padding, child: child),
    );
  }
}

/// Section title with the established compact inset and optional subtitle.
class JeSectionTitle extends StatelessWidget {
  const JeSectionTitle(this.title, {super.key, this.subtitle, this.trailing});

  final String title;
  final String? subtitle;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(
        left: JeSpacing.sectionTitleHorizontalInset,
        right: JeSpacing.sectionTitleHorizontalInset,
        top: JeSpacing.sectionTitleTopInset,
        bottom: JeSpacing.sectionTitleBottomInset,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: JeTypography.sectionTitle,
                    fontWeight: FontWeight.w800,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: JeSpacing.sectionSubtitleGap),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      fontSize: JeTypography.sectionSubtitle,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

/// Switch row with icon frame, label, optional subtitle and state text.
class JeSwitchRow extends StatelessWidget {
  const JeSwitchRow({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.onChanged,
    this.subtitle,
    this.stateLabel,
    this.enabled = true,
  });

  final IconData icon;
  final String label;
  final String? subtitle;
  final String? stateLabel;
  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = JePalette.of(
      theme.brightness == Brightness.dark ? JeAppearance.defaultAppearance : JeAppearance.light,
    );
    return Semantics(
      toggled: value,
      enabled: enabled,
      label: subtitle == null ? label : '$label. $subtitle',
      child: InkWell(
        borderRadius: BorderRadius.circular(JeRadius.switchRow),
        onTap: enabled ? () => onChanged(!value) : null,
        child: Container(
          constraints: const BoxConstraints(minHeight: JeLayout.minimumTouchTarget),
          padding: const EdgeInsets.symmetric(
            horizontal: JeSpacing.switchRowHorizontalInset,
            vertical: JeSpacing.switchRowVerticalInset,
          ),
          child: Row(
            children: [
              Container(
                width: JeLayout.dashboardSwitchRowIconSize,
                height: JeLayout.dashboardSwitchRowIconSize,
                decoration: BoxDecoration(
                  color: value ? palette.primary.withValues(alpha: 0.16) : palette.raised,
                  borderRadius: BorderRadius.circular(JeRadius.compactControl),
                ),
                child: Icon(
                  icon,
                  size: 22,
                  color: value ? palette.primary : theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: JeSpacing.switchRowIconLabelGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      label,
                      style: TextStyle(
                        fontSize: JeTypography.switchLabel,
                        fontWeight: FontWeight.w600,
                        color: enabled
                            ? theme.colorScheme.onSurface
                            : theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: JeSpacing.switchRowSubtitleTopGap),
                      Text(
                        subtitle!,
                        style: TextStyle(
                          fontSize: JeTypography.switchSubtitle,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (stateLabel != null) ...[
                const SizedBox(width: JeSpacing.switchRowStateGap),
                Text(
                  stateLabel!,
                  style: TextStyle(
                    fontSize: JeTypography.metricLabel,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.4,
                    color: value ? palette.primary : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(width: JeSpacing.switchRowStateGap),
              ExcludeSemantics(
                child: Switch(value: value, onChanged: enabled ? onChanged : null),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact status pill. Never encodes state by color alone: a text label is
/// always present for screen readers and color-blind users.
class JeStatusPill extends StatelessWidget {
  const JeStatusPill({
    super.key,
    required this.label,
    this.tone = JeStatusTone.neutral,
  });

  final String label;
  final JeStatusTone tone;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final palette = JePalette.of(
      theme.brightness == Brightness.dark ? JeAppearance.defaultAppearance : JeAppearance.light,
    );
    final color = switch (tone) {
      JeStatusTone.positive => palette.primary,
      JeStatusTone.warning => const Color(0xFFE0A44A),
      JeStatusTone.error => palette.error,
      JeStatusTone.neutral => theme.colorScheme.onSurfaceVariant,
    };
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(JeRadius.pill),
        border: Border.all(color: color.withValues(alpha: 0.45)),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: JeTypography.metricLabel,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.5,
          color: color,
        ),
      ),
    );
  }
}

enum JeStatusTone { neutral, positive, warning, error }

/// Metric tile used by the home region.
class JeMetricTile extends StatelessWidget {
  const JeMetricTile({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    this.unit,
    this.unavailable = false,
  });

  final IconData icon;
  final String label;
  final String value;
  final String? unit;
  final bool unavailable;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      label: '$label ${unavailable ? 'unavailable' : value}${unit == null ? '' : ' $unit'}',
      excludeSemantics: true,
      child: Container(
        constraints: const BoxConstraints(
          minHeight: JeLayout.homeMetricRowHeight,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            SizedBox(
              width: JeLayout.homeMetricIconColumnWidth,
              child: Container(
                width: JeLayout.homeMetricIconFrameSize,
                height: JeLayout.homeMetricIconFrameSize,
                decoration: BoxDecoration(
                  color: theme.colorScheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(JeRadius.compactControl),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: JeTypography.metricLabel,
                      letterSpacing: 0.4,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    unavailable ? '--' : value,
                    style: TextStyle(
                      fontSize: JeTypography.metricValue,
                      fontWeight: FontWeight.w800,
                      color: unavailable
                          ? theme.colorScheme.onSurfaceVariant
                          : theme.colorScheme.onSurface,
                    ),
                  ),
                ],
              ),
            ),
            if (unit != null)
              Text(
                unit!,
                style: TextStyle(
                  fontSize: JeTypography.metricLabel,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }
}


/// 42 dp rounded icon frame with an accent glow, matching the predecessor tile.
class JeStatusIconTile extends StatelessWidget {
  const JeStatusIconTile({
    super.key,
    required this.icon,
    required this.accent,
    required this.active,
    this.warning = false,
    this.size = 42,
  });

  final IconData icon;
  final Color accent;
  final bool active;
  final bool warning;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tint = active ? accent : theme.colorScheme.onSurfaceVariant;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: tint.withValues(alpha: active ? .13 : .06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: tint.withValues(alpha: active ? .42 : .18)),
          boxShadow: active
              ? [
                  BoxShadow(
                    color: tint.withValues(alpha: .28),
                    blurRadius: warning ? 16 : 10,
                    spreadRadius: warning ? 1.5 : 0,
                  ),
                ]
              : null,
        ),
        child: Icon(icon, size: size * 0.58, color: tint),
      ),
    );
  }
}

/// One 45 dp telemetry row: icon tile, uppercase label, emphasized value.
class JeMetricRow extends StatelessWidget {
  const JeMetricRow({
    super.key,
    required this.label,
    required this.value,
    required this.accent,
    required this.icon,
    required this.active,
    this.warning = false,
  });

  final String label;
  final String value;
  final Color accent;
  final IconData icon;
  final bool active;
  final bool warning;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final muted = dark ? const Color(0xFFD4D7E0) : const Color(0xFF25282E);
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final display = value;

    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: JeLayout.homeMetricRowHeight,
      ),
      child: Row(
        children: [
          SizedBox(
            width: JeLayout.homeMetricIconColumnWidth,
            child: Center(
              child: JeStatusIconTile(
                icon: icon,
                accent: accent,
                active: active,
                warning: warning,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(
                  height: 13,
                  child: FittedBox(
                    alignment: Alignment.centerLeft,
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: TextStyle(
                        color: muted,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 0.45,
                        height: 1,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 2),
                AnimatedDefaultTextStyle(
                  duration: reduceMotion
                      ? const Duration(milliseconds: 90)
                      : const Duration(milliseconds: 210),
                  style: TextStyle(
                    color: active ? accent : accent.withValues(alpha: .82),
                    fontSize: 18.5,
                    fontWeight: FontWeight.w900,
                    height: .95,
                    letterSpacing: -.15,
                  ),
                  child: Text(display, maxLines: 1, overflow: TextOverflow.ellipsis),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Compact status strip under the home telemetry, mirroring the predecessor.
class JeNotifyStrip extends StatelessWidget {
  const JeNotifyStrip({super.key, required this.state});

  final DeviceState state;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final message = state.lastError ??
        state.lastCommandResult ??
        state.notification ??
        (state.sessionReady ? 'P1 session ready' : 'Not connected');
    final isError = state.lastError != null;
    final tint = isError ? theme.colorScheme.error : theme.colorScheme.onSurfaceVariant;
    return SizedBox(
      height: 26,
      child: Row(
        children: [
          Icon(
            isError ? Icons.error_outline : Icons.circle,
            size: isError ? 13 : 7,
            color: tint,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              message,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: tint,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
