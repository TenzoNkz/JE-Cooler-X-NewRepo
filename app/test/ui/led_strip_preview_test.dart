import 'package:flutter_test/flutter_test.dart';
import 'package:je_cooler_x/design/je_motion.dart';
import 'package:je_cooler_x/design/widgets/je_led_strip_preview.dart';
import 'package:material_ui/material_ui.dart';

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  bool reduceMotion = false,
}) {
  return tester.pumpWidget(
    MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduceMotion),
        child: Scaffold(body: Center(child: child)),
      ),
    ),
  );
}

void main() {
  group('JeLedStripPreview', () {
    testWidgets('draws a dark strip when the firmware reports it off', (
      tester,
    ) async {
      await _pump(
        tester,
        const JeLedStripPreview(modeId: 4, active: false),
      );
      await tester.pumpAndSettle();
      expect(find.byType(CustomPaint), findsWidgets);
      // Nothing to animate while the strip is dark, so no timer is left behind.
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('animates a chasing effect only while it is lit', (
      tester,
    ) async {
      await _pump(tester, const JeLedStripPreview(modeId: 5, active: true));
      await tester.pump(const Duration(milliseconds: 40));
      expect(tester.binding.hasScheduledFrame, isTrue);

      await _pump(tester, const JeLedStripPreview(modeId: 5, active: false));
      await tester.pumpAndSettle();
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('holds a steady frame for static and rainbow', (tester) async {
      for (final mode in <int>[1, 7]) {
        await _pump(tester, JeLedStripPreview(modeId: mode, active: true));
        await tester.pumpAndSettle();
        expect(
          tester.binding.hasScheduledFrame,
          isFalse,
          reason: 'static and rainbow hold one frame',
        );
      }
    });

    testWidgets('honours reduced motion', (tester) async {
      await _pump(
        tester,
        const JeLedStripPreview(modeId: 4, active: true),
        reduceMotion: true,
      );
      await tester.pumpAndSettle();
      expect(tester.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('states the effect for screen readers', (tester) async {
      await _pump(
        tester,
        const JeLedStripPreview(
          modeId: 2,
          active: true,
          semanticLabel: 'LED strip preview, Breath, lit',
        ),
      );
      expect(
        find.bySemanticsLabel('LED strip preview, Breath, lit'),
        findsOneWidget,
      );
    });
  });

  group('JeMotion', () {
    testWidgets('entrances are skipped when the platform asks for less motion', (
      tester,
    ) async {
      late Widget reduced;
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(disableAnimations: true),
            child: Builder(
              builder: (context) {
                reduced = const SizedBox(
                  key: ValueKey<String>('row'),
                ).jeEnter(context, index: 2);
                return reduced;
              },
            ),
          ),
        ),
      );
      expect(reduced, isA<SizedBox>());
    });

    testWidgets('entrances animate when motion is allowed', (tester) async {
      late Widget animated;
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder: (context) {
              animated = const SizedBox(
                key: ValueKey<String>('row'),
              ).jeEnter(context, index: 2);
              return animated;
            },
          ),
        ),
      );
      expect(animated, isNot(isA<SizedBox>()));
      await tester.pumpAndSettle();
    });
  });
}
