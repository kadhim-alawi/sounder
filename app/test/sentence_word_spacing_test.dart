// Property test for the pure Sentence_Word_Spacing (visual-identity V18,
// task 12.2, Property 18). A test model of start-aligned greedy line
// breaking stands in for the TextPainter: each word has a glyph width, each
// gap one space whose width grows by the word spacing. The layouts are
// synthetic test data. Fixed seed, 300 cases (REQ-LOOKTEST-9).
import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiri_check/kiri_check.dart';
import 'package:sounder/compose/sentence_word_spacing.dart';

/// One generated Sentence layout.
final class SpacingCase {
  SpacingCase(this.glyphs, this.codes, this.space, this.lineWidth);

  /// Glyph width of each word, 5 to 120 px.
  final List<double> glyphs;

  /// Code width of each word, 0 (no codes) up to the line width.
  final List<double> codes;

  /// Width of one space at word spacing 0, 5 to 40 px.
  final double space;

  /// Line width, 120 to 900 px.
  final double lineWidth;

  @override
  String toString() =>
      'SpacingCase(glyphs: $glyphs, codes: $codes, space: $space, '
      'lineWidth: $lineWidth)';
}

Arbitrary<SpacingCase> spacingCaseArb() =>
    combine3(
      list(
        combine2(integer(min: 50, max: 1200), integer(min: -30, max: 1000)),
        maxLength: 12,
      ),
      integer(min: 50, max: 400),
      integer(min: 120, max: 900),
    ).map((t) {
      final lineWidth = t.$3.toDouble();
      return SpacingCase(
        [for (final w in t.$1) w.$1 / 10],
        // Negative draws mean "no codes" (code width 0), about 3 % of words.
        [for (final w in t.$1) w.$2 <= 0 ? 0.0 : lineWidth * w.$2 / 1000],
        t.$2 / 10,
        lineWidth,
      );
    });

/// The model's slots at word spacing [s]: words placed start-aligned with
/// greedy line breaking at [c.lineWidth], or all on line 0 when [oneLine].
/// Words with no code become no slot.
List<WordSlot> modelSlots(SpacingCase c, double s, {bool oneLine = false}) {
  final slots = <WordSlot>[];
  var x = 0.0;
  var line = 0;
  for (var i = 0; i < c.glyphs.length; i++) {
    final w = c.glyphs[i];
    if (i > 0) {
      final start = x + c.space + s;
      if (!oneLine && start + w > c.lineWidth) {
        line++;
        x = 0;
      } else {
        x = start;
      }
    }
    if (c.codes[i] > 0) {
      slots.add(
        WordSlot(
          index: i,
          line: line,
          left: x,
          right: x + w,
          bottom: 40.0 * (line + 1),
          codeWidth: c.codes[i],
        ),
      );
    }
    x += w;
  }
  return slots;
}

void main() {
  property('REQ-LOOK-29, REQ-LOOK-30, REQ-LOOKTEST-14: for all layouts the '
      'Sentence_Word_Spacing is at least 0 and at most the bound, keeps '
      'every code at its width inside the line, puts same-line neighbours at '
      'least 12 px apart, is 0 when no spacing is needed, and makes at most 3 '
      'layouts', () {
    forAll(
      spacingCaseArb(),
      (c) {
        var calls = 0;
        var boundCalls = 0;
        final oneLine = modelSlots(c, 0, oneLine: true);
        final bound = spacingBound(oneLine);
        final s = sentenceWordSpacing(
          slotsAt: (spacing) {
            calls++;
            return placeSlots(modelSlots(c, spacing), c.lineWidth);
          },
          bound: () {
            boundCalls++;
            return bound;
          },
        );

        expect(s, greaterThanOrEqualTo(0));
        expect(s, lessThanOrEqualTo(math.max(0, bound) + 1e-9));
        expect(calls, lessThanOrEqualTo(maxSpacingPasses));
        expect(boundCalls, lessThanOrEqualTo(1));
        if (boundCalls == 1) expect(calls, maxSpacingPasses);

        final slots = modelSlots(c, s);
        final placed = placeSlots(slots, c.lineWidth);
        for (var i = 0; i < placed.length; i++) {
          final p = placed[i];
          expect(p.right - p.left, closeTo(slots[i].codeWidth, 1e-9));
          expect(p.left, greaterThanOrEqualTo(-1e-9));
          expect(p.right, lessThanOrEqualTo(c.lineWidth + 1e-9));
        }
        for (var i = 0; i + 1 < placed.length; i++) {
          if (placed[i].line != placed[i + 1].line) continue;
          expect(
            placed[i + 1].left - placed[i].right,
            greaterThanOrEqualTo(minCodeGap - spacingTolerance - 1e-9),
            reason: 'slots ${placed[i]} and ${placed[i + 1]} at spacing $s',
          );
        }

        final atZero = spacingDeficit(
          placeSlots(modelSlots(c, 0), c.lineWidth),
        );
        if (atZero == 0) expect(s, 0);
      },
      maxExamples: 300,
      seed: 918001,
      onFalsify: (x) => printOnFailure('Falsifying example: $x, seed: 918001'),
    );
  });

  group('REQ-LOOK-29: placeCode', () {
    test('REQ-LOOK-29: in the middle the code is centred on its word', () {
      final (l, r) = placeCode(200, 60, 500);
      expect(l, 170);
      expect(r, 230);
    });

    test('REQ-LOOK-29: at the left edge the code is shifted right just '
        'enough to start at 0', () {
      final (l, r) = placeCode(10, 60, 500);
      expect(l, 0);
      expect(r, 60);
    });

    test('REQ-LOOK-29: at the right edge the code is shifted left just '
        'enough to end at the line width', () {
      final (l, r) = placeCode(495, 60, 500);
      expect(l, 440);
      expect(r, 500);
    });
  });

  test('REQ-LOOK-30: spacingDeficit ignores pairs on different lines and '
      'small rounding', () {
    const a = CodeSlot(index: 0, line: 0, left: 0, right: 50);
    const b = CodeSlot(index: 1, line: 0, left: 55, right: 90);
    const c = CodeSlot(index: 2, line: 1, left: 0, right: 30);
    expect(spacingDeficit([a, b]), closeTo(7, 1e-9));
    expect(spacingDeficit([b, c]), 0);
    const d = CodeSlot(index: 1, line: 0, left: 62 - 1e-7, right: 90);
    expect(spacingDeficit([a, d]), 0);
  });

  test('REQ-LOOK-29: codeUnitFor is 0.12 × the font size', () {
    expect(codeUnitFor(52), closeTo(6.24, 1e-9));
    expect(codeUnitFor(36), closeTo(4.32, 1e-9));
  });
}
