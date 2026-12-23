import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:jexfyz_cooler/jex_motion.dart';

void main() {
  group('spring tokens', () {
    test('exactly three tokens, with expressive the slowest', () {
      expect(JexSpringToken.values.map((t) => t.name), <String>[
        'spatial',
        'standard',
        'expressive',
      ]);
      final spatial = jexSpringSettle(JexSpringToken.spatial);
      final standard = jexSpringSettle(JexSpringToken.standard);
      final expressive = jexSpringSettle(JexSpringToken.expressive);
      expect(expressive, greaterThan(spatial));
      expect(expressive, greaterThan(standard));
    });

    test('settle times stay inside the sanctioned window', () {
      final spatial = jexSpringSettle(JexSpringToken.spatial);
      final standard = jexSpringSettle(JexSpringToken.standard);
      final expressive = jexSpringSettle(JexSpringToken.expressive);
      // A state change must finish inside 450 ms at the 1 % criterion.
      expect(spatial, inInclusiveRange(.24, .40));
      expect(standard, inInclusiveRange(.24, .40));
      expect(expressive, inInclusiveRange(.30, .45));
      expect(
        jexSpringSettleDuration(JexSpringToken.expressive).inMilliseconds,
        closeTo((expressive * 1000).round(), 1),
      );
    });

    test('spatial never overshoots and standard stays effectively flat', () {
      for (var i = 0; i <= 600; i++) {
        final value = jexSpring(i / 1000, JexSpringToken.spatial);
        expect(value, lessThanOrEqualTo(1.0000001));
      }
      final standardPeak = _peak(JexSpringToken.standard);
      expect(standardPeak, lessThan(1.005));
    });

    test('expressive overshoot sits in the designed 2..6 % band', () {
      final peak = _peak(JexSpringToken.expressive);
      expect(peak - 1, inInclusiveRange(.02, .06));
    });

    test('endpoints are exact and non-finite input is safe', () {
      for (final token in JexSpringToken.values) {
        expect(jexSpring(0, token), 0, reason: token.name);
        expect(jexSpring(-1, token), 0, reason: token.name);
        expect(jexSpring(double.nan, token), 0, reason: token.name);
        expect(jexSpring(10, token), closeTo(1, 1e-9), reason: token.name);
        expect(jexSpringVelocity(0, token), 0, reason: token.name);
        expect(jexSpringVelocity(double.nan, token), 0, reason: token.name);
      }
    });

    test('no token can be re-tuned into a permanent bounce', () {
      for (final token in JexSpringToken.values) {
        final settle = jexSpringSettle(token);
        for (var i = 0; i < 200; i++) {
          final value = jexSpring(settle + i * .01, token);
          expect(value, closeTo(1, .01), reason: '${token.name} at +${i * 10} ms');
        }
      }
    });
  });

  group('velocity carry', () {
    test('position and velocity are continuous at the retarget instant', () {
      for (final token in JexSpringToken.values) {
        const from = .35;
        const to = .8;
        const velocity = 2.5;
        expect(
          jexSpringCarry(
            seconds: 0,
            from: from,
            to: to,
            velocity: velocity,
            token: token,
          ),
          from,
          reason: token.name,
        );
        expect(
          jexSpringCarryVelocity(
            seconds: 0,
            from: from,
            to: to,
            velocity: velocity,
            token: token,
          ),
          velocity,
          reason: token.name,
        );
        final early = jexSpringCarry(
          seconds: .001,
          from: from,
          to: to,
          velocity: velocity,
          token: token,
        );
        expect(early, closeTo(from + velocity * .001, 2e-3), reason: token.name);
      }
    });

    test('carry honours the target in the limit', () {
      for (final token in JexSpringToken.values) {
        final settled = jexSpringCarry(
          seconds: 6,
          from: .2,
          to: .95,
          velocity: -4,
          token: token,
        );
        expect(settled, closeTo(.95, 1e-3), reason: token.name);
      }
    });

    test('a reversal never jumps past the value it came from', () {
      // Reading falls from 1.0 to 0.2 while still travelling upward.
      final early = jexSpringCarry(
        seconds: .004,
        from: 1,
        to: .2,
        velocity: 3,
        token: JexSpringToken.standard,
      );
      expect(early, greaterThan(.9));
      expect(early, lessThan(1.1));
      final later = jexSpringCarry(
        seconds: .5,
        from: 1,
        to: .2,
        velocity: 3,
        token: JexSpringToken.standard,
      );
      expect(later, closeTo(.2, .02));
    });
  });

  test('the response is analytic, so repeated reads agree exactly', () {
    for (final token in JexSpringToken.values) {
      final first = jexSpring(.137, token);
      final second = jexSpring(.137, token);
      expect(first, second, reason: token.name);
      expect(jexSpringVelocity(.137, token), jexSpringVelocity(.137, token));
    }
  });

  test('overshoot matches the analytic prediction for its damping ratio', () {
    final predicted = math.exp(-math.pi * .72 / math.sqrt(1 - .72 * .72));
    expect(_peak(JexSpringToken.expressive) - 1, closeTo(predicted, .01));
  });
}

double _peak(JexSpringToken token) {
  var peak = 0.0;
  for (var i = 0; i <= 2000; i++) {
    final value = jexSpring(i / 2000, token);
    if (value > peak) peak = value;
  }
  return peak;
}
