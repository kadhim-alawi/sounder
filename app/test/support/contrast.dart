/// WCAG 2.x contrast helpers shared by the palette tests (REQ-A11Y-3,
/// REQ-LOOK-2, REQ-LOOK-3, REQ-LOOK-4, REQ-LOOKTEST-1).
library;

import 'dart:math' as math;
import 'dart:ui' show Color;

/// WCAG 2.x linearisation of one 8-bit sRGB channel.
double _linear(int channel) {
  final c = channel / 255;
  return c <= 0.04045 ? c / 12.92 : math.pow((c + 0.055) / 1.055, 2.4).toDouble();
}

/// WCAG 2.x relative luminance, computed from the colour's 8-bit channels.
double relativeLuminance(Color color) {
  final argb = color.toARGB32();
  final r = (argb >> 16) & 0xFF;
  final g = (argb >> 8) & 0xFF;
  final b = argb & 0xFF;
  return 0.2126 * _linear(r) + 0.7152 * _linear(g) + 0.0722 * _linear(b);
}

/// WCAG 2.x contrast ratio, lighter luminance on top.
double contrastRatio(Color a, Color b) {
  final la = relativeLuminance(a);
  final lb = relativeLuminance(b);
  final lighter = math.max(la, lb);
  final darker = math.min(la, lb);
  return (lighter + 0.05) / (darker + 0.05);
}

/// [base] with [glow] blended over it at [alpha] (0 to 1), per 8-bit sRGB
/// channel, rounded to the nearest integer. Models the tint a glow leaves
/// on the surface near a glowing box (V14, REQ-LOOK-4).
Color tint(Color base, Color glow, double alpha) {
  final b = base.toARGB32();
  final g = glow.toARGB32();
  int mix(int shift) {
    final from = (b >> shift) & 0xFF;
    final to = (g >> shift) & 0xFF;
    return (from + (to - from) * alpha).round().clamp(0, 255);
  }

  return Color.fromARGB(0xFF, mix(16), mix(8), mix(0));
}
