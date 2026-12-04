/// Property-based tests for the Morse symbol geometry in
/// `lib/compose/morse_geometry.dart`, one `property(...)` per correctness
/// property in the visual-identity design. Each uses a single `forAll` with
/// `maxExamples: 200` and the fixed seed `(900 + N) * 1000 + 3` for
/// Property N (REQ-LOOKTEST-4).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiri_check/kiri_check.dart';
import 'package:sounder/compose/morse_geometry.dart';

import 'support/item_arbitraries.dart';

/// Records the counterexample and seed so a failure can be reproduced. The
/// generated codes are synthetic, not user input (REQ-LOOKTEST-4).
void Function(Object?) report(int seed) =>
    (x) => printOnFailure('Falsifying example: $x, seed: $seed');

void main() {
  // Feature: visual-identity, Property 5: Letter geometry
  property('REQ-LOOK-9, REQ-LOOKAMEND-6, REQ-LOOKTEST-4: '
      'layoutLetter gives one span per symbol in order, 1 unit apart, '
      'spanning letterWidth', () {
    forAll(
      combine2(symbolString(maxLength: 20), integer(min: 0, max: 100)),
      (input) {
        final (code, startX) = input;
        final spans = layoutLetter(code, startX: startX);
        final width = letterWidth(code);

        expect(spans, hasLength(code.length));
        for (var i = 0; i < code.length; i++) {
          expect(spans[i].isDash, code[i] == '-', reason: 'span $i kind');
          expect(spans[i].width, code[i] == '-' ? 3 : 1);
        }
        for (var i = 1; i < spans.length; i++) {
          expect(
            spans[i].x - (spans[i - 1].x + spans[i - 1].width),
            symbolGap,
            reason: 'gap before span $i',
          );
        }
        expect(symbolGap, 1);

        if (code.isEmpty) {
          expect(width, 0);
        } else {
          expect(spans.first.x, startX);
          expect(spans.last.x + spans.last.width, startX + width);
        }
        // The default start is 0 and only shifts the spans.
        final atZero = layoutLetter(code);
        expect(
          atZero,
          spans.map((s) => SymbolSpan(x: s.x - startX, isDash: s.isDash)),
        );
      },
      maxExamples: 200,
      seed: 905003,
      onFalsify: report(905003),
    );
  });

  // Feature: visual-identity, Property 6: Word geometry
  property('REQ-LOOK-17, REQ-LOOKTEST-4: '
      'layoutWord keeps symbol order, puts letters 3 units apart, '
      'and spans wordWidth', () {
    final nonEmptyCode = list<String>(
      constantFrom<String>(const <String>['.', '-']),
      minLength: 1,
      maxLength: 8,
    ).map((symbols) => symbols.join());
    forAll(
      list<String>(nonEmptyCode, minLength: 0, maxLength: 8),
      (codes) {
        final spans = layoutWord(codes);
        final width = wordWidth(codes);
        final symbols = codes.join();

        // Symbols keep their order and kind.
        expect(spans, hasLength(symbols.length));
        for (var i = 0; i < symbols.length; i++) {
          expect(spans[i].isDash, symbols[i] == '-', reason: 'span $i kind');
        }

        // Each letter is laid out as layoutLetter, starting exactly
        // letterGap units after the end of the previous letter.
        expect(letterGap, 3);
        var offset = 0;
        var start = 0;
        for (var k = 0; k < codes.length; k++) {
          final n = codes[k].length;
          final letter = spans.sublist(offset, offset + n);
          expect(
            letter,
            layoutLetter(codes[k], startX: start),
            reason: 'letter $k',
          );
          if (k > 0) {
            final prev = spans[offset - 1];
            expect(
              letter.first.x - (prev.x + prev.width),
              letterGap,
              reason: 'gap before letter $k',
            );
          }
          offset += n;
          start += letterWidth(codes[k]) + letterGap;
        }

        // The extent equals wordWidth.
        if (codes.isEmpty) {
          expect(width, 0);
        } else {
          expect(spans.first.x, 0);
          expect(spans.last.x + spans.last.width, width);
        }
      },
      maxExamples: 200,
      seed: 906003,
      onFalsify: report(906003),
    );
  });

  // Feature: visual-identity, Property 7: Row wrapping
  property('REQ-LOOK-9, REQ-LOOKTEST-4: '
      'wrapRows keeps the symbols in order, with no empty row and no row '
      'wider than maxUnits', () {
    forAll(
      combine2(symbolString(maxLength: 40), integer(min: 3, max: 30)),
      (input) {
        final (code, maxUnits) = input;
        final rows = wrapRows(code, maxUnits);

        // Concatenated rows give the code's symbols in order.
        final symbols = rows
            .expand((row) => row)
            .map((span) => span.isDash ? '-' : '.')
            .join();
        expect(symbols, code);

        for (var r = 0; r < rows.length; r++) {
          final row = rows[r];
          expect(row, isNotEmpty, reason: 'row $r is empty');
          final extent = row.last.x + row.last.width;
          expect(
            extent,
            lessThanOrEqualTo(maxUnits),
            reason: 'row $r extent with maxUnits $maxUnits',
          );
        }
      },
      maxExamples: 200,
      seed: 907003,
      onFalsify: report(907003),
    );
  });
}
