// Closed-form spring motion for the JE X FYZ interface.
//
// The response is analytic, not simulated, so the same elapsed time always gives
// the same value: goldens, phase sheets and unit tests stay deterministic and a
// widget rebuild can never accumulate drift. Authority:
// docs/design/ICON_MOTION_PREMIUM_SPEC.md.
import 'dart:math' as math;

import 'package:flutter/animation.dart';

/// One spring personality. Only the three static tokens below are sanctioned.
class JexSpringToken {
  const JexSpringToken({
    required this.name,
    required this.damping,
    required this.stiffness,
  });

  final String name;

  /// Damping ratio. 1 is critically damped, below 1 overshoots.
  final double damping;

  /// Angular stiffness in rad^2/s^2; the natural frequency is its square root.
  final double stiffness;

  /// Snap and settle with zero overshoot. Sizes and draw-on trims.
  static const JexSpringToken spatial = JexSpringToken(
    name: 'spatial',
    damping: 1,
    stiffness: 420,
  );

  /// Crisp and almost flat. Tints, opacity and edges.
  static const JexSpringToken standard = JexSpringToken(
    name: 'standard',
    damping: .9,
    stiffness: 420,
  );

  /// Weighty with a visible arrival. Fills, needles, one-shot acknowledgements.
  static const JexSpringToken expressive = JexSpringToken(
    name: 'expressive',
    damping: .72,
    stiffness: 300,
  );

  static const List<JexSpringToken> values = <JexSpringToken>[
    spatial,
    standard,
    expressive,
  ];

  double get _omega => math.sqrt(stiffness);

  @override
  String toString() => 'JexSpringToken($name)';
}

/// Position of a spring released at 0 and targeted at 1, after [seconds].
///
/// Clamped at the endpoints: 0 at or before zero, 1 once fully settled.
double jexSpring(double seconds, JexSpringToken token) {
  if (!seconds.isFinite || seconds <= 0) return 0;
  final omega = token._omega;
  final zeta = token.damping.clamp(0.0, 4.0).toDouble();
  final decay = math.exp(-zeta * omega * seconds);
  final double value;
  if (zeta >= 1) {
    if (zeta == 1) {
      value = 1 - decay * (1 + omega * seconds);
    } else {
      final c = omega * math.sqrt(zeta * zeta - 1);
      value = 1 - decay * (_cosh(c * seconds) + (zeta * omega / c) * _sinh(c * seconds));
    }
  } else {
    final damped = omega * math.sqrt(1 - zeta * zeta);
    value =
        1 -
        decay *
            (math.cos(damped * seconds) +
                (zeta * omega / damped) * math.sin(damped * seconds));
  }
  // Undamped tokens allow a deliberate overshoot, so 1 is not a ceiling.
  return value.isFinite ? value : 1;
}

/// Velocity of [jexSpring] in units per second, after [seconds].
double jexSpringVelocity(double seconds, JexSpringToken token) {
  if (!seconds.isFinite || seconds <= 0) return 0;
  final omega = token._omega;
  final zeta = token.damping.clamp(0.0, 4.0).toDouble();
  final decay = math.exp(-zeta * omega * seconds);
  if (zeta >= 1) {
    if (zeta == 1) return omega * omega * seconds * decay;
    final c = omega * math.sqrt(zeta * zeta - 1);
    return (omega * omega / c) * decay * _sinh(c * seconds);
  }
  final damped = omega * math.sqrt(1 - zeta * zeta);
  return (omega * omega / damped) * decay * math.sin(damped * seconds);
}

/// Time in seconds until the spring stays within [tolerance] of its target.
double jexSpringSettle(JexSpringToken token, {double tolerance = .01}) {
  final omega = token._omega;
  final zeta = token.damping.clamp(0.0, 4.0).toDouble();
  if (!(tolerance > 0) || tolerance >= 1) return 0;
  if (zeta < 1) {
    final damped = omega * math.sqrt(1 - zeta * zeta);
    final envelope = math.sqrt(1 + math.pow(zeta * omega / damped, 2).toDouble());
    return math.log(envelope / tolerance) / (zeta * omega);
  }
  double deficit(double seconds) => 1 - jexSpring(seconds, token);
  var low = 0.0;
  var high = 40 / omega;
  for (var i = 0; i < 60; i++) {
    final mid = (low + high) / 2;
    if (deficit(mid) > tolerance) {
      low = mid;
    } else {
      high = mid;
    }
  }
  return high;
}

/// Settle time as a [Duration], for scheduling a transition.
Duration jexSpringSettleDuration(JexSpringToken token, {double tolerance = .01}) =>
    Duration(
      milliseconds: (jexSpringSettle(token, tolerance: tolerance) * 1000).ceil(),
    );

/// Retargeting response that keeps both position and velocity continuous.
///
/// A sensor can reverse mid-flight. Restarting a spring from rest snaps; this
/// carries the current value and the current velocity into the new target.
double jexSpringCarry({
  required double seconds,
  required double from,
  required double to,
  required double velocity,
  required JexSpringToken token,
}) {
  if (!seconds.isFinite || seconds <= 0) return from;
  final carried = velocity * _jexSpringImpulse(seconds, token);
  return from + (to - from) * jexSpring(seconds, token) + carried;
}

/// Position produced by a unit initial velocity, with the target held at [from].
double _jexSpringImpulse(double seconds, JexSpringToken token) {
  final omega = token._omega;
  final zeta = token.damping.clamp(0.0, 4.0).toDouble();
  final decay = math.exp(-zeta * omega * seconds);
  if (zeta >= 1) {
    if (zeta == 1) return seconds * decay;
    final c = omega * math.sqrt(zeta * zeta - 1);
    return decay * _sinh(c * seconds) / c;
  }
  final damped = omega * math.sqrt(1 - zeta * zeta);
  return decay * math.sin(damped * seconds) / damped;
}

/// Velocity of [jexSpringCarry] in units per second.
double jexSpringCarryVelocity({
  required double seconds,
  required double to,
  required double from,
  required double velocity,
  required JexSpringToken token,
}) {
  if (!seconds.isFinite || seconds <= 0) return velocity;
  return (to - from) * jexSpringVelocity(seconds, token) +
      velocity * _jexSpringImpulseVelocity(seconds, token);
}

double _jexSpringImpulseVelocity(double seconds, JexSpringToken token) {
  final omega = token._omega;
  final zeta = token.damping.clamp(0.0, 4.0).toDouble();
  if (zeta >= 1) {
    final decay = math.exp(-zeta * omega * seconds);
    if (zeta == 1) return decay * (1 - omega * seconds);
    final c = omega * math.sqrt(zeta * zeta - 1);
    return decay * (_cosh(c * seconds) - (zeta * omega / c) * _sinh(c * seconds));
  }
  final damped = omega * math.sqrt(1 - zeta * zeta);
  final decay = math.exp(-zeta * omega * seconds);
  return decay *
      (math.cos(damped * seconds) - (zeta * omega / damped) * math.sin(damped * seconds));
}

// dart:math exposes exp but not the hyperbolics.
double _cosh(double value) => (math.exp(value) + math.exp(-value)) / 2;

double _sinh(double value) => (math.exp(value) - math.exp(-value)) / 2;

/// A [Curve] that carries a spring, for implicit animations that cannot take a
/// spring simulation directly.
class JexSpringCurve extends Curve {
  const JexSpringCurve([this.token = JexSpringToken.standard]);

  final JexSpringToken token;

  @override
  double transformInternal(double t) {
    final seconds = t.clamp(0.0, 1.0) * jexSpringSettle(token);
    return jexSpring(seconds, token);
  }
}
