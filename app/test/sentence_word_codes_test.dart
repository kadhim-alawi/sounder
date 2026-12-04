/// Property-based test for the Sentence word codes in
/// `lib/compose/sentence_word_codes.dart`, Property 9 of the
/// visual-identity design. It uses a single `forAll` with
/// `maxExamples: 200` and the fixed seed `(900 + 9) * 1000 + 3`, following
/// `morse_geometry_test.dart` (REQ-LOOKTEST-5).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiri_check/kiri_check.dart';
import 'package:morse_core/morse_core.dart';
import 'package:sounder/compose/guide_step.dart';
import 'package:sounder/compose/sentence_text.dart';
import 'package:sounder/compose/sentence_word_codes.dart';

import 'support/item_arbitraries.dart';

/// Records the counterexample and seed so a failure can be reproduced. The
/// generated Sentences are synthetic, not user input (REQ-LOOKTEST-5).
void Function(Object?) report(int seed) =>
    (x) => printOnFailure('Falsifying example: $x, seed: $seed');

void main() {
  final codes = const CodeTable().codes;

  // Feature: visual-identity, Property 9: Sentence shapes come from the
  // code table
  property('REQ-LOOK-17, REQ-LOOKTEST-5: sentenceWordCodes ranges equal the '
      'guideWords words and carry the Code_Table code of each letter, or '
      'null for a word with a Placeholder', () {
    forAll(
      itemList(maxLength: 40),
      (items) {
        final words = sentenceWordCodes(items, codes);
        final expectedWords = guideWords(items);
        final text = sentenceText(items);

        expect(words, hasLength(expectedWords.length));
        var previousEnd = 0;
        for (var w = 0; w < words.length; w++) {
          final word = words[w];
          // In order, not overlapping, non-empty, inside the text.
          expect(
            word.start,
            greaterThanOrEqualTo(previousEnd),
            reason: 'word $w start',
          );
          expect(word.end, greaterThan(word.start), reason: 'word $w end');
          expect(
            word.end,
            lessThanOrEqualTo(text.length),
            reason: 'word $w end in text',
          );
          previousEnd = word.end;

          expect(
            text.substring(word.start, word.end),
            expectedWords[w],
            reason: 'word $w text',
          );

          final wordItems = items.sublist(word.start, word.end);
          final hasPlaceholder = wordItems.any(
            (item) => item.kind == DecodedItemKind.unknownLetter,
          );
          if (hasPlaceholder) {
            expect(word.letterCodes, isNull, reason: 'word $w codes');
          } else {
            expect(
              word.letterCodes,
              wordItems.map((item) => codes[item.character!]!).toList(),
              reason: 'word $w codes',
            );
          }
        }
      },
      maxExamples: 200,
      seed: 909003,
      onFalsify: report(909003),
    );
  });

  test(
    'REQ-LOOK-17, REQ-LOOKTEST-5: the design example gives I and W codes',
    () {
      final words = sentenceWordCodes(const [
        DecodedItem.letter('I'),
        DecodedItem.wordSpace(),
        DecodedItem.letter('W'),
      ], codes);

      expect(words, hasLength(2));
      expect((words[0].start, words[0].end), (0, 1));
      expect(words[0].letterCodes, ['..']);
      expect((words[1].start, words[1].end), (2, 3));
      expect(words[1].letterCodes, ['.--']);
    },
  );
}
