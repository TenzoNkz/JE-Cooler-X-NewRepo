import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:jexfyz_cooler/jex_animated_icon.dart';
import 'package:jexfyz_cooler/jex_design_tokens.dart';
import 'package:jexfyz_cooler/jex_icon_spec.dart';
import 'package:jexfyz_cooler/jex_motion.dart';

void main() {
  group('warning emphasis', () {
    test('beats twice then holds instead of flashing forever', () {
      const samples = 400;
      var dips = 0;
      double previous = JexIconSpec.warningBeat(0);
      var falling = false;
      for (var i = 1; i <= samples; i++) {
        final value = JexIconSpec.warningBeat(i / samples);
        if (value < previous) {
          falling = true;
        } else if (value > previous && falling) {
          dips++;
          falling = false;
        }
        previous = value;
      }
      // Two dips are the two beats; the second half of the cycle holds steady.
      expect(dips, 2);
    });

    test('starts and ends each cycle at full emphasis', () {
      expect(JexIconSpec.warningBeat(0), closeTo(1, 1e-9));
      expect(JexIconSpec.warningBeat(.5), closeTo(1, 1e-9));
    });

    test('holds steady for the whole second half', () {
      for (var i = 250; i <= 400; i++) {
        expect(JexIconSpec.warningBeat(i / 400), 1);
      }
    });

    test('is continuous across the beat-to-hold boundary', () {
      expect(JexIconSpec.warningBeat(.5 - 1e-9), closeTo(1, 1e-6));
    });

    test('never leaves its declared band', () {
      for (var i = 0; i <= 200; i++) {
        expect(JexIconSpec.warningBeat(i / 200), inInclusiveRange(.5, 1));
      }
    });

    test('loops without a jump at the cycle seam', () {
      expect(JexIconSpec.warningBeat(0), closeTo(JexIconSpec.warningBeat(1), 1e-9));
    });
  });

  group('one-shot acknowledgement', () {
    test('starts readable and settles to full strength', () {
      expect(JexIconSpec.battery.ackAlpha(0), JexIconSpec.ackFloorAlpha);
      expect(JexIconSpec.battery.ackAlpha(1), 1);
      expect(JexIconSpec.battery.ackScale(0), JexIconSpec.ackFloorScale);
      expect(JexIconSpec.battery.ackScale(1), 1);
    });

    test('is monotonic and bounded', () {
      var previous = -1.0;
      for (var i = 0; i <= 100; i++) {
        final alpha = JexIconSpec.battery.ackAlpha(i / 100);
        expect(alpha, greaterThanOrEqualTo(previous));
        expect(alpha, inInclusiveRange(.7, 1));
        previous = alpha;
      }
    });

    test('sanitises out-of-range and non-finite input', () {
      expect(JexIconSpec.battery.ackAlpha(2), 1);
      expect(JexIconSpec.battery.ackAlpha(-1), JexIconSpec.ackFloorAlpha);
      expect(JexIconSpec.battery.ackAlpha(double.nan), 1);
      expect(JexIconSpec.battery.ackScale(double.infinity), 1);
    });
  });

  group('state-change choreography', () {
    testWidgets('a link glyph acknowledges a connection change once', (
      tester,
    ) async {
      Widget surface({required bool connected}) => Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: JexAnimatedIcon(
            kind: JexAnimatedIconKind.bluetooth,
            color: const Color(0xFF4D8CFF),
            size: 30,
            connected: connected,
            continuousLoop: true,
          ),
        ),
      );

      await tester.pumpWidget(surface(connected: false));
      expect(tester.binding.transientCallbackCount, 0);

      await tester.pumpWidget(surface(connected: true));
      expect(
        tester.binding.transientCallbackCount,
        greaterThan(0),
        reason: 'a connection change must acknowledge itself',
      );

      // The acknowledgement is one shot: it ends and leaves no ticker behind. The
      // connection change also re-evaluates the warning level, which settles sooner.
      await tester.pump(jexSpringSettleDuration(JexSpringToken.expressive));
      await tester.pump(const Duration(milliseconds: 120));
      await tester.pump();
      expect(tester.binding.transientCallbackCount, 0);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a looping glyph pays no acknowledgement cost', (tester) async {
      Widget surface({required bool connected}) => Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: JexAnimatedIcon(
            kind: JexAnimatedIconKind.fan,
            color: const Color(0xFF4D8CFF),
            size: 30,
            connected: connected,
            active: false,
          ),
        ),
      );

      await tester.pumpWidget(surface(connected: true));
      await tester.pumpWidget(surface(connected: false));
      expect(tester.binding.transientCallbackCount, 0);
    });

    testWidgets('reduced motion resolves the acknowledgement immediately', (
      tester,
    ) async {
      Widget surface({required bool connected}) => Directionality(
        textDirection: TextDirection.ltr,
        child: MediaQuery(
          data: const MediaQueryData(disableAnimations: true),
          child: Center(
            child: JexAnimatedIcon(
              kind: JexAnimatedIconKind.bluetooth,
              color: const Color(0xFF4D8CFF),
              size: 30,
              connected: connected,
              continuousLoop: true,
            ),
          ),
        ),
      );

      await tester.pumpWidget(surface(connected: false));
      await tester.pumpWidget(surface(connected: true));
      expect(tester.binding.transientCallbackCount, 0);
    });
  });

  group('shared dashboard timing', () {
    test('the shared transition is a spring, not an ease', () {
      const curve = JexSpringCurve();
      // A spring front-loads: it is past the halfway point before half the time.
      expect(curve.transform(.5), greaterThan(.5));
      expect(curve.transform(0), 0);
      expect(curve.transform(1), closeTo(1, .02));
    });

    test('the shared duration is the spring settle itself', () {
      expect(
        JexMotionTokens.dashboardStateTransition,
        jexSpringSettleDuration(JexSpringToken.standard),
      );
      expect(
        JexMotionTokens.dashboardReducedMotionTransition,
        const Duration(milliseconds: 90),
      );
    });
  });
}
