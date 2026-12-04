import 'package:flutter/painting.dart';

import 'sounder_colors.dart';
import 'sounder_type.dart';

/// The largest font size, at most [size], at which the text built by
/// [spanAt] is no wider than [maxWidth] logical pixels with [textScaler]
/// applied, laid out with no width limit so only its own line breaks
/// apply (V19, V26). Each try is measured with a `TextPainter`, so the
/// `opsz` variation of the tried size is included: the first retry shrinks
/// by the measured overflow, later ones by 5 %, at most 8 tries. The
/// result is never below 1. Every painter is disposed.
/// REQ-LOOK-28, REQ-LOOK-32, REQ-LOOK-37.
double fittedSpanSize({
  required InlineSpan Function(double size) spanAt,
  required double size,
  required double maxWidth,
  required TextScaler textScaler,
}) {
  if (maxWidth <= 0) return 1;
  var current = size;
  for (var i = 0; i < 8; i++) {
    final painter = TextPainter(
      text: spanAt(current),
      textDirection: TextDirection.ltr,
      textScaler: textScaler,
    )..layout();
    final width = painter.width;
    painter.dispose();
    if (width <= maxWidth) return current;
    final next = i == 0 ? current * maxWidth / width * 0.98 : current * 0.95;
    current = next < 1 ? 1 : next;
  }
  return current;
}

/// [fittedSpanSize] for a one-line Inter label [text] in [weight].
/// REQ-LOOK-28, REQ-LOOK-32.
double fittedLabelSize({
  required String text,
  required double size,
  required FontWeight weight,
  required double maxWidth,
  required TextScaler textScaler,
}) => fittedSpanSize(
  spanAt: (s) => TextSpan(
    text: text,
    style: SounderType.body(s, weight, SounderColors.text),
  ),
  size: size,
  maxWidth: maxWidth,
  textScaler: textScaler,
);
