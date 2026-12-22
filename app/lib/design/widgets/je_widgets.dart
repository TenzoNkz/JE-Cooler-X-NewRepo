import 'package:material_ui/material_ui.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import '../../data/storage/settings_repository.dart';
import '../../domain/models.dart';
import '../je_metrics.dart';
import '../je_motion.dart';
import '../je_tokens.dart';

/// Rounded dashboard card used by every tab section.
class JeCard extends StatelessWidget {
  const JeCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(JeSpacing.cardPadding),
    this.margin = const EdgeInsets.symmetric(
      vertical: JeSpacing.cardVerticalMargin,
    ),
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry margin;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final card = Theme.of(context).cardColor;
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? [Color.alphaBlend(Colors.white.withValues(alpha: .035), card), card]
              : [Colors.white, Color.alphaBlend(Colors.black.withValues(alpha: .012), card)],
        ),
        borderRadius: BorderRadius.circular(JeRadius.card),
        border: Border.all(
          color: Theme.of(context).colorScheme.outlineVariant
              .withValues(alpha: .78),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: dark ? .34 : .07),
            blurRadius: 18,
            offset: const Offset(0, 8),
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
    final metrics = JeMetrics.of(context);
    return Padding(
      padding: EdgeInsets.only(
        left: JeSpacing.sectionTitleHorizontalInset * metrics.scale,
        right: JeSpacing.sectionTitleHorizontalInset * metrics.scale,
        top: JeSpacing.sectionTitleTopInset * metrics.scale,
        bottom: JeSpacing.sectionTitleBottomInset * metrics.scale,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Accent tick: anchors each section without adding a second colour
          // weight or a divider line.
          Padding(
            padding: EdgeInsets.only(top: metrics.dp(1)),
            child: Container(
              width: metrics.dp(3),
              height: metrics.dp(15),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    theme.colorScheme.primary,
                    theme.colorScheme.primary.withValues(alpha: .35),
                  ],
                ),
                borderRadius: BorderRadius.circular(metrics.dp(2)),
                boxShadow: [
                  BoxShadow(
                    color: theme.colorScheme.primary.withValues(alpha: .45),
                    blurRadius: metrics.dp(7),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(width: metrics.dp(8)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    // The display face carries the header voice; rows and
                    // readings stay on Roboto so numbers stay neutral.
                    fontFamily: JeTypography.display,
                    fontSize: metrics.font(JeTypography.sectionTitle + 0.5),
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.9 * metrics.scale,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
                if (subtitle != null) ...[
                  SizedBox(
                    height: JeSpacing.sectionSubtitleGap * metrics.scale,
                  ),
                  Text(
                    subtitle!,
                    style: TextStyle(
                      fontSize: metrics.font(JeTypography.sectionSubtitle),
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
      theme.brightness == Brightness.dark
          ? JeAppearance.defaultAppearance
          : JeAppearance.light,
    );
    return Semantics(
      toggled: value,
      enabled: enabled,
      label: subtitle == null ? label : '$label. $subtitle',
      child: InkWell(
        borderRadius: BorderRadius.circular(JeRadius.switchRow),
        onTap: enabled ? () => onChanged(!value) : null,
        child: Container(
          constraints: const BoxConstraints(
            minHeight: JeLayout.minimumTouchTarget,
          ),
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
                  color: value
                      ? palette.primary.withValues(alpha: 0.16)
                      : palette.raised,
                  borderRadius: BorderRadius.circular(JeRadius.compactControl),
                ),
                child: Icon(
                  icon,
                  size: 22,
                  color: value
                      ? palette.primary
                      : theme.colorScheme.onSurfaceVariant,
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
                    color: value
                        ? palette.primary
                        : theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
              const SizedBox(width: JeSpacing.switchRowStateGap),
              ExcludeSemantics(
                child: Switch(
                  value: value,
                  onChanged: enabled ? onChanged : null,
                ),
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
      theme.brightness == Brightness.dark
          ? JeAppearance.defaultAppearance
          : JeAppearance.light,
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
    // Firmware rail values already carry their unit ("12V"), so a separate
    // suffix would print a stray "V" beside the number. A placeholder value has
    // nothing to measure, so the unit is hidden rather than left floating.
    final normalized = value.trim().toUpperCase();
    final placeholder =
        normalized.isEmpty || normalized == '--' || normalized == 'UNKNOWN';
    final showUnit =
        unit != null &&
        !placeholder &&
        !normalized.endsWith(unit!.trim().toUpperCase());
    return Semantics(
      label:
          '$label ${unavailable ? 'unavailable' : value}${showUnit ? ' $unit' : ''}',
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
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: unavailable
                      ? theme.colorScheme.surfaceContainerHighest.withValues(
                          alpha: .55,
                        )
                      : Color.alphaBlend(
                          theme.colorScheme.primary.withValues(alpha: .16),
                          theme.colorScheme.surfaceContainerHighest,
                        ),
                  borderRadius: BorderRadius.circular(JeRadius.input),
                  border: Border.all(
                    color: unavailable
                        ? theme.colorScheme.outline.withValues(alpha: .45)
                        : theme.colorScheme.primary.withValues(alpha: .32),
                  ),
                ),
                child: Icon(
                  icon,
                  size: 20,
                  color: unavailable
                      ? theme.colorScheme.onSurfaceVariant.withValues(
                          alpha: .70,
                        )
                      : theme.colorScheme.primary,
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    label.toUpperCase(),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.9,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  // Keyed by the reading so a new firmware value plays a brief
                  // highlight instead of silently swapping digits, which is the
                  // only cue the user gets that the panel is live.
                  Text(
                        unavailable ? '--' : value,
                        style: TextStyle(
                          fontSize: JeTypography.metricValue,
                          height: 1.15,
                          fontWeight: FontWeight.w900,
                          color: unavailable
                              ? theme.colorScheme.onSurfaceVariant.withValues(
                                  alpha: .75,
                                )
                              : theme.colorScheme.onSurface,
                        ),
                      )
                      .jeFlash(
                        context,
                        color: theme.colorScheme.primary,
                        begin: unavailable ? 0 : .30,
                      ),
                ],
              ),
            ),
            if (showUnit)
              Text(
                unit!,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

/// Status icon frame ported from the predecessor's `JexStatusIconTile`.
///
/// The frame is a top-left gradient of the accent over a dark base surface, a
/// 1 px accent border and a soft near-black shadow. The accent is kept even when
/// the value is unavailable, so a row never loses its identity.
class JeStatusIconTile extends StatelessWidget {
  const JeStatusIconTile({
    super.key,
    required this.icon,
    required this.accent,
    this.warning = false,
    this.size = 42,
  });

  final IconData icon;
  final Color accent;
  final bool warning;
  final double size;

  @override
  Widget build(BuildContext context) {
    final metrics = JeMetrics.of(context);
    final light = Theme.of(context).brightness == Brightness.light;
    final frame = metrics.dp(size);
    final baseSurface = light
        ? const Color(0xFFF3F6FA)
        : const Color(0xFF161E2A);
    final background = Color.alphaBlend(
      accent.withValues(alpha: light ? .045 : .075),
      baseSurface,
    );
    final highlight = Color.alphaBlend(
      accent.withValues(alpha: light ? .018 : .032),
      baseSurface,
    );
    final borderColor = accent.withValues(
      alpha: warning ? .55 : (light ? .26 : .34),
    );

    return ExcludeSemantics(
      child: AnimatedContainer(
        width: frame,
        height: frame,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: <Color>[highlight, background],
          ),
          borderRadius: BorderRadius.circular(frame * .28),
          border: Border.all(color: borderColor, width: 1),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: const Color(0xFF07111D)
                  .withValues(alpha: light ? .055 : .24),
              blurRadius: frame * .13,
              offset: Offset(0, frame * .045),
            ),
          ],
        ),
        child: Center(
          child: Icon(icon, size: frame * .714, color: accent),
        ),
      ),
    );
  }
}

/// One telemetry row: 45 dp frame column, uppercase label, emphasized value.
///
/// Geometry, typography and the 210 ms accent tween follow the predecessor's
/// `_homeMetric` so the home panel reads as the same product.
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
    final metrics = JeMetrics.of(context);
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final muted = dark ? const Color(0xFFD4D7E0) : const Color(0xFF25282E);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? const Duration(milliseconds: 90)
        : const Duration(milliseconds: 210);

    return TweenAnimationBuilder<Color?>(
      tween: ColorTween(end: accent),
      duration: duration,
      curve: Curves.easeInOutCubic,
      builder: (context, animatedColor, _) {
        final tint = animatedColor ?? accent;
        // Minimum, not fixed: the predecessor locked 45 dp and disabled text
        // scaling. Growing with the user's font size keeps the row readable at
        // 200% without changing the default rhythm.
        return ConstrainedBox(
          constraints: BoxConstraints(minHeight: metrics.dp(45)),
          child: Row(
            children: [
              SizedBox(
                width: metrics.dp(45),
                height: metrics.dp(45),
                child: Center(
                  child: JeStatusIconTile(
                    icon: icon,
                    accent: tint,
                    warning: warning,
                  ),
                ),
              ),
              SizedBox(width: metrics.dp(6)),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // One line, shrunk to fit exactly like the predecessor's
                    // fixed 13 dp label band. The value below carries the data
                    // and does honour the user's text scale.
                    SizedBox(
                      height: metrics.font(10.5) * 1.2,
                      child: FittedBox(
                        alignment: Alignment.centerLeft,
                        fit: BoxFit.scaleDown,
                        child: Text(
                          label,
                          maxLines: 1,
                          style: TextStyle(
                            color: muted,
                            fontSize: metrics.font(10.5),
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.45 * metrics.scale,
                            height: 1.15,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: metrics.dp(2)),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: active ? tint : tint.withValues(alpha: .82),
                        fontSize: metrics.font(18.5),
                        fontWeight: FontWeight.w900,
                        height: .95,
                        letterSpacing: -.15 * metrics.scale,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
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
    final message =
        state.lastError ??
        state.lastCommandResult ??
        state.notification ??
        (state.sessionReady ? 'P1 session ready' : 'Not connected');
    final isError = state.lastError != null;
    final tint = isError
        ? theme.colorScheme.error
        : theme.colorScheme.onSurfaceVariant;
    return SizedBox(
      height: 26,
      child: Row(
        children: [
          Icon(
            isError
                ? PhosphorIconsRegular.warningCircle
                : PhosphorIconsRegular.circle,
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
