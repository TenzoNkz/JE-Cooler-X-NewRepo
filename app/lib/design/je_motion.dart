import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

/// Shared motion vocabulary.
///
/// Every entrance and highlight goes through here so two rules cannot be
/// forgotten at a call site: motion is skipped entirely when the platform asks
/// for reduced motion, and the whole surface speaks with the same durations.
extension JeMotion on Widget {
  /// Fade and a short rise, delayed so a list settles in sequence.
  Widget jeEnter(BuildContext context, {int index = 0, int stepMs = 40}) {
    if (MediaQuery.disableAnimationsOf(context)) return this;
    return animate()
        .fadeIn(delay: (40 + index * stepMs).ms, duration: 240.ms)
        .slideY(begin: .05, curve: Curves.easeOutCubic);
  }

  /// A brief accent wash for a value that just changed.
  Widget jeFlash(BuildContext context, {required Color color, double begin = .30}) {
    if (MediaQuery.disableAnimationsOf(context)) return this;
    return animate()
        .fadeIn(duration: 200.ms, curve: Curves.easeOut)
        .tint(color: color, begin: begin, end: 0, duration: 420.ms);
  }

  /// Fade and rise for a banner whose meaning just changed.
  Widget jeSwapIn(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return this;
    return animate()
        .fadeIn(duration: 260.ms, curve: Curves.easeOut)
        .slideY(begin: .12, curve: Curves.easeOutCubic);
  }
}
