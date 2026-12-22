import 'package:material_ui/material_ui.dart';
import 'package:phosphor_icons/phosphor_icons.dart';

import '../../data/storage/settings_repository.dart';
import '../../domain/models.dart';
import '../je_tokens.dart';

/// Severity of a home notification. The severity selects the accent colour and
/// glyph only; the label and message always state the condition in text.
enum JeNotifySeverity { error, warning, info, ready }

/// Fixed-height home notification card carried over from the predecessor.
///
/// The card renders values supplied by the dashboard and never reads device or
/// session state itself, so it stays a pure presentation widget.
class JeNotifyCard extends StatelessWidget {
  const JeNotifyCard({
    super.key,
    required this.severity,
    required this.label,
    required this.message,
    this.height = 44,
  });

  final JeNotifySeverity severity;
  final String label;
  final String message;
  final double height;

  /// Derives the card content from the live session state.
  factory JeNotifyCard.fromState(DeviceState state, {double height = 44}) {
    if (state.lastError != null) {
      return JeNotifyCard(
        severity: JeNotifySeverity.error,
        label: 'LINK ERROR',
        message: state.lastError!,
        height: height,
      );
    }
    final hot = double.tryParse(state.telemetry.hotSideC);
    if (state.sessionReady && hot != null && hot >= 45) {
      return JeNotifyCard(
        severity: JeNotifySeverity.warning,
        label: 'HOT SIDE WARNING',
        message: 'Hot side ${state.telemetry.hotSideC}°C is above the 45°C notice band.',
        height: height,
      );
    }
    if (state.sessionReady) {
      return JeNotifyCard(
        severity: JeNotifySeverity.ready,
        label: 'P1 SESSION READY',
        message: state.notification ??
            'Telemetry is firmware-origin. Official App identity is not implemented.',
        height: height,
      );
    }
    return JeNotifyCard(
      severity: JeNotifySeverity.info,
      label: 'NOT CONNECTED',
      message: switch (state.linkState) {
        LinkState.scanning => 'Scanning for a JE Cooler.',
        LinkState.connecting || LinkState.discovering => 'Connecting to the JE Cooler.',
        LinkState.syncing => 'Syncing the P1 session.',
        _ => 'Open the connection panel to link a JE Cooler.',
      },
      height: height,
    );
  }

  Color _accent(JePalette palette) => switch (severity) {
        JeNotifySeverity.error => const Color(0xFFFF5164),
        JeNotifySeverity.warning => const Color(0xFFFFB72B),
        JeNotifySeverity.info => palette.muted,
        JeNotifySeverity.ready => const Color(0xFF4DE7B7),
      };

  IconData get _icon => switch (severity) {
        JeNotifySeverity.error => PhosphorIconsBold.xCircle,
        JeNotifySeverity.warning => PhosphorIconsBold.warning,
        JeNotifySeverity.info => PhosphorIconsRegular.info,
        JeNotifySeverity.ready => PhosphorIconsRegular.shieldCheck,
      };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final palette = JePalette.of(
      dark ? JeAppearance.defaultAppearance : JeAppearance.light,
    );
    final accent = _accent(palette);
    final foreground = dark ? const Color(0xFFF4F6FA) : const Color(0xFF16181D);

    return Semantics(
      container: true,
      label: '$label. $message',
      excludeSemantics: true,
      child: Container(
        width: double.infinity,
        constraints: BoxConstraints(minHeight: height),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: severity == JeNotifySeverity.error ? 0.12 : 0.08),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: accent.withValues(alpha: 0.28),
          ),
        ),
        child: Row(
          children: [
            SizedBox(
              width: 45,
              child: Center(
                child: Icon(_icon, size: 22, color: accent),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: foreground,
                      fontSize: 9.5,
                      fontWeight: FontWeight.w900,
                      letterSpacing: 0.8,
                    ),
                  ),
                  Text(
                    message,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: foreground.withValues(alpha: 0.72),
                      fontSize: 10,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
          ],
        ),
      ),
    );
  }
}
