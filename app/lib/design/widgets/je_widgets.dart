import 'package:material_ui/material_ui.dart';

import '../../data/storage/settings_repository.dart';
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
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Theme.of(context).cardColor,
            Color.alphaBlend(
              Theme.of(context).colorScheme.primary.withValues(alpha: 0.05),
              Theme.of(context).cardColor,
            ),
          ],
        ),
        borderRadius: BorderRadius.circular(JeRadius.card),
        border: Border.all(color: Theme.of(context).colorScheme.outlineVariant),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.10),
            blurRadius: 18,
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
        height: JeLayout.homeMetricRowHeight,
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
