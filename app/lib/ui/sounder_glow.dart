import 'dart:math' as math;

import 'package:flutter/painting.dart';

import 'sounder_colors.dart';

/// A glow around a box: an [alpha] of [color] (Ghost-light unless given)
/// and a [blurRadius] in logical pixels. REQ-LOOK-4, REQ-LOOK-38.
final class GlowSpec {
  /// Creates a glow of [alpha] (0 to 1, of [color]) and [blurRadius].
  const GlowSpec(
    this.alpha,
    this.blurRadius, {
    this.color = SounderColors.ghostLight,
  });

  /// Opacity of the shadow, from 0 to 1. REQ-LOOK-4.
  final double alpha;

  /// `BoxShadow.blurRadius` in logical pixels. REQ-LOOK-4.
  final double blurRadius;

  /// The glow colour: Ghost-light, or Pumpkin for the enabled Expand.
  /// REQ-LOOK-4, REQ-LOOK-38.
  final Color color;

  /// The shadow to put in a `BoxDecoration`. REQ-LOOK-4.
  BoxShadow get shadow => BoxShadow(
    color: color.withValues(alpha: alpha),
    blurRadius: blurRadius,
  );

  /// Approximate Ghost-light coverage at [distance] logical pixels outside the
  /// glowing box: `alpha × (1 − Φ(distance / σ))` with
  /// `σ = 0.57735 × blurRadius + 0.5` (Flutter's blur-radius-to-sigma
  /// conversion). A straight-edge approximation. REQ-LOOK-4.
  double tintAt(double distance) {
    final sigma = 0.57735 * blurRadius + 0.5;
    return alpha * (1 - _normalCdf(distance / sigma));
  }
}

/// Standard normal CDF Φ(z) = (1 + erf(z / √2)) / 2.
double _normalCdf(double z) => 0.5 * (1 + _erf(z / math.sqrt2));

/// Error function, Abramowitz and Stegun 7.1.26 (absolute error below
/// 1.5e-7).
double _erf(double x) {
  final sign = x < 0 ? -1.0 : 1.0;
  final ax = x.abs();
  const p = 0.3275911;
  const a1 = 0.254829592;
  const a2 = -0.284496736;
  const a3 = 1.421413741;
  const a4 = -1.453152027;
  const a5 = 1.061405429;
  final t = 1 / (1 + p * ax);
  final poly = ((((a5 * t + a4) * t + a3) * t + a2) * t + a1) * t;
  return sign * (1 - poly * math.exp(-ax * ax));
}

/// The glows Sounder draws. Every spec has `0 < alpha <= 0.5`,
/// `blurRadius <= 40` and `tintAt(clearance) <= 0.05`. REQ-LOOK-4.
abstract final class SounderGlow {
  /// Minimum distance in logical pixels between a glowing box and any text
  /// that is not on an opaque surface. V14, REQ-LOOK-4.
  static const double clearance = 32;

  /// The released On-screen key. REQ-LOOK-4, REQ-LOOK-10.
  static const GlowSpec keyReleased = GlowSpec(0.30, 24);

  /// The pressed On-screen key. REQ-LOOK-4, REQ-LOOK-11.
  static const GlowSpec keyPressed = GlowSpec(0.50, 40);

  /// The Speak button. REQ-LOOK-4, REQ-LOOK-12.
  static const GlowSpec speak = GlowSpec(0.30, 20);

  /// The first Candidate. REQ-LOOK-4, REQ-LOOK-22.
  static const GlowSpec candidate = GlowSpec(0.25, 16);

  /// The Guide ghost. REQ-LOOK-4, REQ-LOOK-18.
  static const GlowSpec ghost = GlowSpec(0.25, 16);

  /// The soft orange glow of the enabled Expand button (V25). Not in [all],
  /// which lists the Ghost-light glows; `expand_style_test.dart` checks it
  /// against the same limits. REQ-LOOK-4, REQ-LOOK-38.
  static const GlowSpec expand = GlowSpec(
    0.30,
    16,
    color: SounderColors.pumpkin,
  );

  /// Every Ghost-light spec above, for tests. REQ-LOOK-4.
  static const List<GlowSpec> all = [
    keyReleased,
    keyPressed,
    speak,
    candidate,
    ghost,
  ];
}
