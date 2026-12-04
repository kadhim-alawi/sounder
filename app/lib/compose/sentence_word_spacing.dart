/// The Sentence_Word_Spacing: the extra width added to every space of the
/// Sentence so that the Word_Code_Shapes of neighbouring words on one line
/// are at least [minCodeGap] apart (visual-identity V18). Pure Dart: no
/// Flutter, no `dart:ui`, no I/O. REQ-LOOK-29, REQ-LOOK-30.
library;

import 'dart:math' as math;

/// Code_Gap: the smallest horizontal distance in logical pixels between
/// neighbouring Code_Boxes on one line. REQ-LOOK-30.
const double minCodeGap = 12;

/// Deficits at or below this count as met (floating-point rounding).
/// REQ-LOOK-30.
const double spacingTolerance = 1e-6;

/// Most layouts at the card width before falling back to [spacingBound].
/// REQ-LOOK-30.
const int maxSpacingPasses = 3;

/// The Code_Unit for a Sentence [fontSize]: `0.12 × fontSize`.
/// REQ-LOOK-29.
double codeUnitFor(double fontSize) => 0.12 * fontSize;

/// One codeable word as laid out: the line it is on, its glyph box extent
/// and the width of its Code_Box. Only words with codes whose Code_Box fits
/// the line, and that are not broken across lines, become slots.
/// Validation: `codeWidth <= lineWidth`; along a list `index` strictly
/// increases and `line` never decreases. REQ-LOOK-29, REQ-LOOK-30.
final class WordSlot {
  /// Creates a slot. REQ-LOOK-30.
  const WordSlot({
    required this.index,
    required this.line,
    required this.left,
    required this.right,
    required this.bottom,
    required this.codeWidth,
  });

  /// Position among the Sentence's words. REQ-LOOK-30.
  final int index;

  /// 0-based line of the paragraph. REQ-LOOK-30.
  final int line;

  /// Glyph box left, in logical pixels. REQ-LOOK-30.
  final double left;

  /// Glyph box right, in logical pixels. REQ-LOOK-30.
  final double right;

  /// Glyph box bottom, in logical pixels; only places the Code_Box
  /// vertically. REQ-LOOK-29.
  final double bottom;

  /// `wordWidth(codes) × codeUnit`, in logical pixels. REQ-LOOK-29.
  final double codeWidth;

  /// Horizontal centre of the glyph box. REQ-LOOK-29.
  double get centre => (left + right) / 2;

  /// Omits nothing private: slots hold geometry only, no text.
  @override
  String toString() =>
      'WordSlot($index, line $line, $left..$right, code $codeWidth)';
}

/// A placed Code_Box on one line: `[left, right]` in logical pixels.
/// REQ-LOOK-29.
final class CodeSlot {
  /// Creates a placed Code_Box. REQ-LOOK-29.
  const CodeSlot({
    required this.index,
    required this.line,
    required this.left,
    required this.right,
  });

  /// Position among the Sentence's words. REQ-LOOK-29.
  final int index;

  /// 0-based line of the paragraph. REQ-LOOK-29.
  final int line;

  /// Left edge in logical pixels. REQ-LOOK-29.
  final double left;

  /// Right edge in logical pixels. REQ-LOOK-29.
  final double right;

  @override
  String toString() => 'CodeSlot($index, line $line, $left..$right)';
}

/// A Code_Box of [codeWidth] centred on [centre], shifted the least
/// distance needed to lie inside `[0, lineWidth]`. Requires
/// `codeWidth <= lineWidth`. Postcondition: the width is kept and the box
/// lies inside the line. REQ-LOOK-29.
(double, double) placeCode(double centre, double codeWidth, double lineWidth) {
  var left = centre - codeWidth / 2;
  if (left < 0) left = 0;
  if (left + codeWidth > lineWidth) left = lineWidth - codeWidth;
  return (left, left + codeWidth);
}

/// [words] with their Code_Boxes placed by [placeCode]. REQ-LOOK-29.
List<CodeSlot> placeSlots(List<WordSlot> words, double lineWidth) => [
  for (final w in words)
    () {
      final (l, r) = placeCode(w.centre, w.codeWidth, lineWidth);
      return CodeSlot(index: w.index, line: w.line, left: l, right: r);
    }(),
];

/// The extra word spacing the current layout still needs: the largest
/// shortfall below [minCodeGap] between consecutive slots on the same
/// line, or 0 when every such pair is at least
/// `minCodeGap − spacingTolerance` apart. Never negative. REQ-LOOK-30.
double spacingDeficit(List<CodeSlot> slots) {
  var need = 0.0;
  for (var i = 0; i + 1 < slots.length; i++) {
    final a = slots[i];
    final b = slots[i + 1];
    if (a.line != b.line) continue;
    need = math.max(need, minCodeGap - (b.left - a.right));
  }
  return need <= spacingTolerance ? 0 : need;
}

/// A word spacing that meets [minCodeGap] for every possible line breaking,
/// computed from the one-line layout at word spacing 0 ([oneLine], every
/// slot on line 0): for each consecutive pair, half of each code width,
/// plus the gap, minus the distance of the glyph centres, plus the most
/// [placeCode] can shift each box (its overhang). REQ-LOOK-30.
double spacingBound(List<WordSlot> oneLine) {
  double overhang(WordSlot w) =>
      math.max(0, w.codeWidth / 2 - (w.right - w.left) / 2);
  var bound = 0.0;
  for (var i = 0; i + 1 < oneLine.length; i++) {
    final a = oneLine[i];
    final b = oneLine[i + 1];
    bound = math.max(
      bound,
      a.codeWidth / 2 +
          b.codeWidth / 2 +
          minCodeGap -
          (b.centre - a.centre) +
          overhang(a) +
          overhang(b),
    );
  }
  return bound;
}

/// The Sentence_Word_Spacing. [slotsAt] lays the Sentence out at the card
/// width with word spacing `s` and returns its placed slots; [bound]
/// returns [spacingBound] of the one-line layout and is called at most
/// once, only after [maxSpacingPasses] passes without a zero deficit.
///
/// Postconditions: the result `s` is (1) at least 0, (2) at most the bound,
/// (3) such that consecutive same-line slots at `s` are at least
/// `minCodeGap − spacingTolerance` apart, and (4) 0 when the layout at 0
/// has no deficit. Loop invariant: `0 <= spacing <= bound`, and `spacing`
/// never decreases. Termination: at most [maxSpacingPasses] calls of
/// [slotsAt] and one of [bound]. REQ-LOOK-30.
double sentenceWordSpacing({
  required List<CodeSlot> Function(double spacing) slotsAt,
  required double Function() bound,
}) {
  var spacing = 0.0;
  for (var pass = 0; pass < maxSpacingPasses; pass++) {
    final need = spacingDeficit(slotsAt(spacing));
    if (need == 0) return spacing;
    spacing += need;
  }
  return math.max(spacing, bound());
}
