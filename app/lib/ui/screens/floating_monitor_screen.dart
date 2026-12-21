import 'package:material_ui/material_ui.dart';

import '../../design/widgets/je_widgets.dart';
import '../state/app_controller.dart';

/// Owner-controlled floating monitor.
///
/// The overlay is read-only and only ever starts from this screen; there is no
/// automatic overlay and no background permission prompt.
class FloatingMonitorScreen extends StatefulWidget {
  const FloatingMonitorScreen({super.key, required this.controller});

  final AppController controller;

  @override
  State<FloatingMonitorScreen> createState() => _FloatingMonitorScreenState();
}

class _FloatingMonitorScreenState extends State<FloatingMonitorScreen> {
  String? _status;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return AnimatedBuilder(
      animation: widget.controller,
      builder: (context, _) {
        final controller = widget.controller;
        final active = controller.overlayActive;
        return Scaffold(
          appBar: AppBar(title: const Text('Floating monitor')),
          body: ListView(
            padding: const EdgeInsets.all(12),
            children: [
              JeSectionTitle(
                'Overlay preview',
                subtitle: controller.overlaySummary(controller.state),
              ),
              JeCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF111213).withValues(alpha: 0.9),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        controller.overlaySummary(controller.state),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 12,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    FilledButton.icon(
                      onPressed: () async {
                        final enabled = await controller.enableOverlay();
                        if (!mounted) return;
                        setState(() {
                          _status = enabled
                              ? 'Floating monitor enabled.'
                              : 'Allow display over other apps, then try again.';
                        });
                      },
                      icon: Icon(active ? Icons.check_circle_outline : Icons.layers_outlined),
                      label: Text(active ? 'Monitor running' : 'Enable floating monitor'),
                    ),
                    const SizedBox(height: 8),
                    OutlinedButton(
                      onPressed: active ? () => controller.disableOverlay() : null,
                      child: const Text('Stop monitor'),
                    ),
                    if (_status != null) ...[
                      const SizedBox(height: 10),
                      Text(
                        _status!,
                        style: TextStyle(
                          fontSize: 11,
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              JeSectionTitle('How it behaves'),
              JeCard(
                child: Text(
                  'The overlay shows one compact telemetry line, ignores touch and '
                  'disappears as soon as you stop it. It needs the display-over-other-apps '
                  'permission and a live P1 session to show firmware values.',
                  style: TextStyle(
                    fontSize: 11,
                    height: 1.4,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
