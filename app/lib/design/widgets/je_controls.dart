import 'package:material_ui/material_ui.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import '../je_tokens.dart';
import 'je_animated_icon.dart';

const Duration _rowTransition = Duration(milliseconds: 180);

/// Fill and border roles shared by every dashboard row so the control, select
/// and slider surfaces stay visually identical to the established JE dashboard.
({Color fill, Color border}) _rowDecoration(
  BuildContext context, {
  required bool accented,
  required Color accent,
  bool neutral = false,
}) {
  final scheme = Theme.of(context).colorScheme;
  final light = Theme.of(context).brightness == Brightness.light;
  final raised = scheme.surfaceContainerHighest;
  if (light) {
    return (fill: const Color(0xFFF5F6F8), border: const Color(0xFFDDE1E7));
  }
  if (neutral) {
    return (
      fill: raised.withValues(alpha: .26),
      border: scheme.outline.withValues(alpha: .68),
    );
  }
  return (
    fill: accented
        ? accent.withValues(alpha: .075)
        : raised.withValues(alpha: .34),
    border: accented
        ? accent.withValues(alpha: .28)
        : scheme.outline.withValues(alpha: .72),
  );
}

/// Accessible JE toggle. The pill stays 54x32 dp while the hit target grows to
/// 54x48 dp, and the checked state is shown by a glyph as well as color.
class JeToggle extends StatelessWidget {
  const JeToggle({
    super.key,
    required this.value,
    required this.enabled,
    required this.accent,
    required this.onChanged,
    this.semanticLabel,
    this.stateKnown = true,
    this.showCheck = true,
  });

  final bool value;
  final bool enabled;
  final Color accent;
  final ValueChanged<bool> onChanged;
  final String? semanticLabel;
  final bool stateKnown;
  final bool showCheck;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final displayed = stateKnown && value;
    final canActivate = enabled && stateKnown;
    void activate() {
      if (!canActivate) return;
      onChanged(!displayed);
    }

    final pill = SizedBox(
      width: JeLayout.submenuToggleWidth,
      height: JeLayout.minimumTouchTarget,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: canActivate ? activate : null,
        child: Center(
          child: AnimatedContainer(
            duration: _rowTransition,
            width: JeLayout.submenuToggleWidth,
            height: JeLayout.submenuToggleHeight,
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: displayed
                  ? accent.withValues(alpha: .24)
                  : scheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: displayed
                    ? accent.withValues(alpha: .52)
                    : scheme.onSurfaceVariant.withValues(alpha: .45),
                width: 1.2,
              ),
            ),
            child: AnimatedAlign(
              duration: _rowTransition,
              curve: Curves.easeOutCubic,
              alignment: displayed
                  ? Alignment.centerRight
                  : Alignment.centerLeft,
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: displayed
                      ? accent
                      : (enabled
                            ? scheme.onSurfaceVariant
                            : scheme.onSurfaceVariant.withValues(alpha: .32)),
                  shape: BoxShape.circle,
                  boxShadow: [
                    if (displayed)
                      BoxShadow(
                        color: accent.withValues(alpha: .20),
                        blurRadius: 7,
                        offset: const Offset(0, 2),
                      ),
                  ],
                ),
                child: displayed && showCheck
                    ? const Icon(
                        PhosphorIconsBold.check,
                        size: 15,
                        color: Colors.white,
                      )
                    : null,
              ),
            ),
          ),
        ),
      ),
    );

    final label = semanticLabel?.trim();
    if (label == null || label.isEmpty) {
      return ExcludeSemantics(child: pill);
    }
    return Semantics(
      container: true,
      label: label,
      toggled: stateKnown ? displayed : null,
      enabled: canActivate,
      onTap: canActivate ? activate : null,
      excludeSemantics: true,
      child: pill,
    );
  }
}

/// Legacy-composition switch row: icon tile, uppercase title, optional
/// subtitle, optional state word and a custom toggle. No Material `Switch`,
/// `SwitchListTile` or `ListTile` chrome is used.
class JeToggleRow extends StatelessWidget {
  const JeToggleRow({
    super.key,
    required this.title,
    required this.icon,
    required this.value,
    required this.enabled,
    required this.onChanged,
    this.subtitle = '',
    this.accent,
    this.stateKnown = true,
    this.showStateLabel = true,
    this.showCheck = true,
    this.neutral = false,
    this.animatedKind,
    this.connected = false,
    this.level = 1,
    this.voltageLevel = 5,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final bool value;
  final bool enabled;
  final ValueChanged<bool> onChanged;
  final Color? accent;
  final bool stateKnown;
  final bool showStateLabel;
  final bool showCheck;
  final bool neutral;
  final JeAnimatedIconKind? animatedKind;
  final bool connected;
  final double level;
  final int voltageLevel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = this.accent ?? scheme.primary;
    final displayed = stateKnown && value;
    final row = _rowDecoration(
      context,
      accented: displayed,
      accent: accent,
      neutral: neutral,
    );
    final kind = animatedKind;
    final canActivate = enabled && stateKnown;
    void activate() {
      if (!canActivate) return;
      onChanged(!displayed);
    }

    return Semantics(
      container: true,
      label: subtitle.trim().isEmpty ? title : '$title, $subtitle',
      toggled: stateKnown ? displayed : null,
      enabled: canActivate,
      onTap: canActivate ? activate : null,
      excludeSemantics: true,
      child: InkWell(
        onTap: canActivate ? activate : null,
        borderRadius: BorderRadius.circular(JeRadius.switchRow),
        child: AnimatedContainer(
          duration: _rowTransition,
          curve: Curves.easeOutCubic,
          constraints: const BoxConstraints(
            minHeight: JeLayout.submenuRowMinHeight,
          ),
          padding: const EdgeInsets.symmetric(
            horizontal: JeSpacing.switchRowHorizontalInset,
            vertical: JeSpacing.switchRowVerticalInset,
          ),
          decoration: BoxDecoration(
            color: row.fill,
            borderRadius: BorderRadius.circular(JeRadius.switchRow),
            border: Border.all(color: row.border),
          ),
          child: Row(
            children: [
              Container(
                width: JeLayout.dashboardSwitchRowIconSize,
                height: JeLayout.dashboardSwitchRowIconSize,
                decoration: BoxDecoration(
                  color: displayed
                      ? accent.withValues(alpha: .16)
                      : scheme.surfaceContainerHighest.withValues(alpha: .72),
                  borderRadius: BorderRadius.circular(JeRadius.input),
                  border: Border.all(
                    color: displayed
                        ? accent.withValues(alpha: .30)
                        : Colors.transparent,
                  ),
                  boxShadow: [
                    if (displayed)
                      BoxShadow(
                        color: accent.withValues(alpha: .22),
                        blurRadius: 12,
                        spreadRadius: -2,
                      ),
                  ],
                ),
                alignment: Alignment.center,
                child: kind == null
                    ? Icon(
                        icon,
                        size: 21,
                        color: displayed ? accent : scheme.onSurfaceVariant,
                      )
                    : JeAnimatedIcon(
                        kind: kind,
                        size: 22,
                        color: displayed ? accent : scheme.onSurfaceVariant,
                        connected: connected,
                        active: displayed,
                        level: level,
                        voltageLevel: voltageLevel,
                      ),
              ),
              const SizedBox(width: JeSpacing.switchRowIconLabelGap),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title.toUpperCase(),
                      style: TextStyle(
                        fontSize: JeTypography.switchLabel,
                        letterSpacing: .35,
                        fontWeight: FontWeight.w900,
                        color: scheme.onSurface,
                      ),
                    ),
                    if (subtitle.trim().isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(
                          top: JeSpacing.switchRowSubtitleTopGap,
                        ),
                        child: Text(
                          subtitle,
                          style: TextStyle(
                            fontSize: JeTypography.switchSubtitle,
                            fontWeight: FontWeight.w600,
                            color: scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              if (showStateLabel) ...[
                const SizedBox(width: JeSpacing.switchRowStateGap),
                Text(
                  displayed ? 'ON' : 'OFF',
                  style: TextStyle(
                    fontSize: JeTypography.metricLabel,
                    fontWeight: FontWeight.w900,
                    color: displayed ? accent : scheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(width: JeSpacing.switchRowStateGap),
              ],
              JeToggle(
                value: value,
                enabled: enabled,
                stateKnown: stateKnown,
                accent: accent,
                showCheck: showCheck,
                onChanged: onChanged,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Single-select row used by the Voltage rail list. Selection is expressed by
/// the shared toggle on the right so the row geometry matches [JeToggleRow].
class JeSelectRow extends StatelessWidget {
  const JeSelectRow({
    super.key,
    required this.badge,
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle = '',
    this.locked = false,
    this.enabled = true,
    this.accent,
  });

  final String badge;
  final String title;
  final String subtitle;
  final bool selected;
  final bool locked;
  final bool enabled;
  final VoidCallback onTap;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = this.accent ?? scheme.primary;
    final canTap = enabled && !locked;
    final row = _rowDecoration(
      context,
      accented: false,
      accent: accent,
      neutral: true,
    );

    return Semantics(
      container: true,
      label: subtitle.trim().isEmpty
          ? '$badge, $title'
          : '$badge, $title, $subtitle',
      button: true,
      selected: selected,
      enabled: canTap,
      onTap: canTap ? onTap : null,
      child: ExcludeSemantics(
        child: InkWell(
          onTap: canTap ? onTap : null,
          borderRadius: BorderRadius.circular(JeRadius.switchRow),
          child: AnimatedContainer(
            duration: _rowTransition,
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(
              minHeight: JeLayout.submenuRowMinHeight,
            ),
            padding: const EdgeInsets.symmetric(
              horizontal: JeSpacing.switchRowHorizontalInset,
              vertical: JeSpacing.switchRowVerticalInset,
            ),
            decoration: BoxDecoration(
              color: row.fill,
              borderRadius: BorderRadius.circular(JeRadius.switchRow),
              border: Border.all(color: row.border),
            ),
            child: Row(
              children: [
                Container(
                  width: JeLayout.dashboardSwitchRowIconSize,
                  height: JeLayout.dashboardSwitchRowIconSize,
                  decoration: BoxDecoration(
                    color: scheme.surfaceContainerHighest.withValues(
                      alpha: .72,
                    ),
                    borderRadius: BorderRadius.circular(JeRadius.input),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    badge,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                      color: selected ? accent : scheme.onSurface,
                    ),
                  ),
                ),
                const SizedBox(width: JeSpacing.switchRowIconLabelGap),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        title.toUpperCase(),
                        style: TextStyle(
                          fontSize: JeTypography.switchLabel,
                          letterSpacing: .35,
                          fontWeight: FontWeight.w900,
                          color: locked
                              ? scheme.onSurfaceVariant.withValues(alpha: .55)
                              : scheme.onSurface,
                        ),
                      ),
                      if (subtitle.trim().isNotEmpty)
                        Padding(
                          padding: const EdgeInsets.only(
                            top: JeSpacing.switchRowSubtitleTopGap,
                          ),
                          child: Text(
                            subtitle,
                            style: TextStyle(
                              fontSize: JeTypography.switchSubtitle,
                              fontWeight: FontWeight.w600,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: JeSpacing.switchRowStateGap),
                JeToggle(
                  semanticLabel: '$badge $title',
                  value: selected,
                  enabled: canTap,
                  accent: accent,
                  onChanged: (_) => onTap(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Slider panel with a labelled header row and a large value readout.
class JeSliderPanel extends StatelessWidget {
  const JeSliderPanel({
    super.key,
    required this.title,
    required this.value,
    required this.min,
    required this.max,
    required this.divisions,
    required this.enabled,
    required this.onChanged,
    required this.onChangeEnd,
    this.icon = PhosphorIconsRegular.gauge,
    this.animatedKind = JeAnimatedIconKind.speed,
    this.unit = '%',
    this.accent,
    this.connected = false,
    this.voltageLevel = 5,
    this.unavailableLabel = 'OFF',
  });

  final String title;
  final double value;
  final double min;
  final double max;
  final int divisions;
  final bool enabled;
  final ValueChanged<double> onChanged;
  final ValueChanged<double> onChangeEnd;
  final IconData icon;
  final JeAnimatedIconKind animatedKind;
  final String unit;
  final Color? accent;
  final bool connected;
  final int voltageLevel;
  final String unavailableLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = this.accent ?? scheme.primary;
    final clamped = value.clamp(min, max).toDouble();
    final level = max > min ? (clamped - min) / (max - min) : 0.0;

    return AnimatedContainer(
      duration: _rowTransition,
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: .25),
        borderRadius: BorderRadius.circular(JeRadius.switchRow),
        border: Border.all(color: scheme.outline.withValues(alpha: .70)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              JeAnimatedIcon(
                kind: animatedKind,
                size: 25,
                color: accent,
                connected: connected,
                active: enabled,
                level: level,
                voltageLevel: voltageLevel,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title.toUpperCase(),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: scheme.onSurface,
                    fontSize: JeTypography.switchLabel,
                    letterSpacing: .35,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              Semantics(
                label: enabled
                    ? '$title ${clamped.round()}$unit'
                    : '$title $unavailableLabel',
                child: ExcludeSemantics(
                  child: Text(
                    enabled ? '${clamped.round()}$unit' : unavailableLabel,
                    style: TextStyle(
                      color: enabled ? accent : scheme.onSurfaceVariant,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          if (enabled)
            Slider(
              min: min,
              max: max,
              divisions: divisions,
              value: clamped,
              activeColor: accent,
              inactiveColor: scheme.onSurface.withValues(alpha: .10),
              label: '${clamped.round()}$unit',
              onChanged: onChanged,
              onChangeEnd: onChangeEnd,
            )
          else
            ExcludeSemantics(
              child: SizedBox(
                height: 44,
                child: Center(
                  child: Container(
                    height: 4,
                    decoration: BoxDecoration(
                      color: scheme.onSurface.withValues(alpha: .07),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Single-choice card used for Adaptive profiles and LED effects.
class JeChoiceCard extends StatelessWidget {
  const JeChoiceCard({
    super.key,
    required this.title,
    required this.selected,
    required this.onTap,
    this.subtitle,
    this.icon = PhosphorIconsRegular.circle,
    this.enabled = true,
    this.locked = false,
    this.accent,
    this.preview,
  });

  final String title;
  final String? subtitle;
  final IconData icon;
  final bool selected;
  final bool enabled;
  final bool locked;
  final VoidCallback onTap;
  final Color? accent;

  /// Optional painted swatch that shows what the option does, used by the LED
  /// effects where a generic icon says nothing about the pattern.
  final Widget? preview;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = this.accent ?? scheme.primary;
    final canTap = enabled && !locked;

    return Semantics(
      container: true,
      label: title,
      button: true,
      selected: selected,
      enabled: canTap,
      onTap: canTap ? onTap : null,
      child: ExcludeSemantics(
        child: InkWell(
          onTap: canTap ? onTap : null,
          borderRadius: BorderRadius.circular(17),
          child: AnimatedContainer(
            duration: _rowTransition,
            curve: Curves.easeOutCubic,
            constraints: const BoxConstraints(
              minHeight: JeLayout.minimumTouchTarget,
            ),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            decoration: BoxDecoration(
              color: selected
                  ? accent.withValues(alpha: .07)
                  : scheme.surfaceContainerHighest.withValues(alpha: .24),
              borderRadius: BorderRadius.circular(17),
              border: Border.all(
                color: selected
                    ? accent.withValues(alpha: .30)
                    : scheme.outline.withValues(alpha: .68),
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: selected
                        ? accent.withValues(alpha: .13)
                        : scheme.surfaceContainerHighest.withValues(alpha: .62),
                    borderRadius: BorderRadius.circular(13),
                    border: Border.all(
                      color: selected
                          ? accent.withValues(alpha: .38)
                          : scheme.outline.withValues(alpha: .40),
                    ),
                  ),
                  alignment: Alignment.center,
                  child: preview == null
                      ? Icon(
                          icon,
                          size: 21,
                          color: locked
                              ? scheme.onSurfaceVariant.withValues(alpha: .35)
                              : (selected
                                    ? accent
                                    : scheme.onSurfaceVariant),
                        )
                      : Opacity(
                          opacity: locked ? .35 : 1,
                          child: preview,
                        ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title.toUpperCase(),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: locked
                              ? scheme.onSurfaceVariant.withValues(alpha: .45)
                              : scheme.onSurface,
                          fontSize: 12,
                          letterSpacing: .35,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      if (subtitle != null) ...[
                        const SizedBox(height: 2),
                        Text(
                          subtitle!,
                          style: TextStyle(
                            color: scheme.onSurfaceVariant,
                            fontSize: 10.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                AnimatedContainer(
                  duration: _rowTransition,
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: selected ? accent : Colors.transparent,
                    border: Border.all(
                      color: selected
                          ? accent
                          : scheme.onSurfaceVariant.withValues(alpha: .55),
                      width: selected ? 1 : 1.4,
                    ),
                    boxShadow: [
                      if (selected)
                        BoxShadow(
                          color: accent.withValues(alpha: .45),
                          blurRadius: 9,
                        ),
                    ],
                  ),
                  child: selected
                      ? const Icon(
                          PhosphorIconsBold.check,
                          size: 15,
                          color: Colors.white,
                        )
                      : null,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Inline notice used for lock reasons and status explanations. The icon plus
/// text keep the meaning available without relying on color.
class JeInfoBanner extends StatelessWidget {
  const JeInfoBanner({
    super.key,
    required this.message,
    this.icon = PhosphorIconsRegular.lock,
    this.accent,
  });

  final String message;
  final IconData icon;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final accent = this.accent ?? scheme.primary;
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(
        vertical: JeSpacing.cardVerticalMargin,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: scheme.surfaceContainerHighest.withValues(alpha: .26),
        borderRadius: BorderRadius.circular(JeRadius.switchRow),
        border: Border.all(color: scheme.outline.withValues(alpha: .68)),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: accent),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: scheme.onSurfaceVariant,
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Keyed tab transition. Reduced motion keeps a short fade and removes the
/// positional movement; outgoing tabs cannot receive input or semantics.
class JeTabTransition extends StatelessWidget {
  const JeTabTransition({super.key, required this.tabId, required this.child});

  final int tabId;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion
        ? JeMotion.reducedMotionTransition
        : JeMotion.stateTransition;

    return AnimatedSwitcher(
      duration: duration,
      reverseDuration: duration,
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      layoutBuilder: (currentChild, previousChildren) => Stack(
        alignment: Alignment.topCenter,
        children: [
          for (final previousChild in previousChildren)
            Positioned.fill(
              child: IgnorePointer(
                child: ExcludeSemantics(child: previousChild),
              ),
            ),
          ?currentChild,
        ],
      ),
      transitionBuilder: (child, animation) {
        final slide = Tween<Offset>(
          begin: const Offset(0, .015),
          end: Offset.zero,
        ).animate(animation);
        return FadeTransition(
          opacity: animation,
          alwaysIncludeSemantics: true,
          child: reduceMotion
              ? child
              : SlideTransition(position: slide, child: child),
        );
      },
      child: KeyedSubtree(key: ValueKey<int>(tabId), child: child),
    );
  }
}
