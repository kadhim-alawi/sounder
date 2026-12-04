/// Example tests for the first-run-guide Step_Function, Guide_Line texts and
/// code glyph helpers in `lib/compose/` (REQ-GUIDE-8, REQ-GUIDE-10,
/// REQ-LETTERS-4).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiri_check/kiri_check.dart';
import 'package:morse_core/morse_core.dart';
import 'package:sounder/compose/code_glyphs.dart';
import 'package:sounder/compose/guide_step.dart';
import 'package:sounder/ui/ghost_mark.dart';

/// Builds a Sentence from [text]: a space is a Word_Space, `?` is an
/// Unknown_Letter_Item, any other character is a Letter_Item.
List<DecodedItem> _sentence(String text) => [
  for (final c in text.split(''))
    if (c == ' ')
      const DecodedItem.wordSpace()
    else if (c == '?')
      const DecodedItem.unknownLetter('........')
    else
      DecodedItem.letter(c),
];

GuideStep _step(String text, {int candidates = 0, bool success = false}) =>
    guideStep(
      sentence: _sentence(text),
      candidateCount: candidates,
      success: success,
    );

void main() {
  group('REQ-GUIDE-10: Guide_Line texts', () {
    test('REQ-GUIDE-10: steps 1 to 5 give the exact texts', () {
      expect(
        guideLineText(const GuideStepNumber(1)),
        "Boo! Don't worry, I'm friendly. Tap Space (or the glowing key) quickly "
        'for a dot, and hold it for a dash.',
      );
      expect(
        guideLineText(const GuideStepNumber(2)),
        'Spell the first letters of "I want some water please": I W S W P. '
        'Pause after each letter until it settles.',
      );
      expect(
        guideLineText(const GuideStepNumber(3)),
        'All five letters! Now press Expand (or the Down arrow).',
      );
      expect(
        guideLineText(const GuideStepNumber(4)),
        'Your sentences have arrived! Press 1 (or click one) to say it out loud.',
      );
      expect(
        guideLineText(const GuideStepNumber(5)),
        'You did it! Sounder spoke a whole sentence from 5 letters.',
      );
    });

    test('REQ-GUIDE-10: a hint names the word', () {
      expect(
        guideLineText(const GuideHint('IW')),
        'Hmm, that was IW. Press Undo and try again.',
      );
      expect(
        guideLineText(const GuideHint('\u25A1')),
        'Hmm, that was \u25A1. Press Undo and try again.',
      );
    });
  });

  group('REQ-GUIDE-8: guide-words table rows', () {
    test('REQ-GUIDE-8: an empty Sentence is step 1', () {
      expect(_step(''), const GuideStepNumber(1));
    });

    test('REQ-GUIDE-8: "I " is step 2', () {
      expect(_step('I '), const GuideStepNumber(2));
    });

    test('REQ-GUIDE-8: "IW" with no word gap is one wrong word', () {
      expect(guideWords(_sentence('IW')), ['IW']);
      expect(matchedCount(guideWords(_sentence('IW'))), 0);
      expect(_step('IW'), const GuideHint('IW'));
    });

    test('REQ-GUIDE-8: an Unknown_Letter_Item word gives the Placeholder '
        'hint', () {
      expect(guideWords(_sentence('I ?')), ['I', '\u25A1']);
      expect(matchedCount(guideWords(_sentence('I ?'))), 1);
      expect(_step('I ?'), const GuideHint('\u25A1'));
    });

    test('REQ-GUIDE-8: the Guide_Target is step 3, then 4 with '
        'Candidates', () {
      expect(matchedCount(guideWords(_sentence('I W S W P '))), 5);
      expect(_step('I W S W P '), const GuideStepNumber(3));
      expect(_step('I W S W P ', candidates: 2), const GuideStepNumber(4));
    });

    test('REQ-GUIDE-8: a sixth word is a mismatch', () {
      expect(matchedCount(guideWords(_sentence('I W S W P A'))), 5);
      expect(_step('I W S W P A'), const GuideHint('A'));
    });

    test('REQ-GUIDE-8: Guide_Success gives step 5', () {
      expect(
        _step('I W S W P ', candidates: 4, success: true),
        const GuideStepNumber(5),
      );
      expect(_step('', success: true), const GuideStepNumber(5));
    });
  });

  test('REQ-LETTERS-4, REQ-GUIDE-11: code glyphs and code words', () {
    expect(codeGlyphs('.--'), '\u00B7 \u2013 \u2013');
    expect(codeWords('.--'), 'dot dash dash');
  });

  // Feature: visual-identity, Property 15: Step label
  // **Validates: Requirements 7.1**
  property('REQ-LOOK-18, REQ-LOOKTEST-6: guideStepLabel is 1 to 5, the '
      'step number for steps and 2 for every hint', () {
    forAll(
      _guideStepArb(),
      (step) {
        final label = guideStepLabel(step);
        expect(label, inInclusiveRange(1, 5));
        switch (step) {
          case GuideStepNumber(:final number):
            expect(label, number);
          case GuideHint():
            expect(label, 2);
        }
      },
      maxExamples: 200,
      seed: 915003,
      onFalsify: (x) => printOnFailure('Falsifying example: $x, seed: 915003'),
    );
  });

  // Feature: visual-identity, Property 11: Ghost face (function part)
  // **Validates: Requirements 7.3**
  property('REQ-LOOK-20, REQ-LOOKTEST-6: ghostMoodFor is happy exactly for '
      'steps 4 and 5', () {
    forAll(
      _guideStepArb(),
      (step) {
        final happy = switch (step) {
          GuideStepNumber(:final number) => number == 4 || number == 5,
          GuideHint() => false,
        };
        expect(ghostMoodFor(step), happy ? GhostMood.happy : GhostMood.neutral);
      },
      maxExamples: 200,
      seed: 915011,
      onFalsify: (x) => printOnFailure('Falsifying example: $x, seed: 915011'),
    );
  });
}

/// Every Guide_Step value: a step number from 1 to 5, or a Guide_Hint whose
/// word is 1 to 3 letters `A` to `Z` or Placeholders. The words are
/// synthetic, and `GuideHint.toString` omits them. REQ-LOOKTEST-6.
Arbitrary<GuideStep> _guideStepArb() =>
    combine3(
      boolean(),
      integer(min: 1, max: 5),
      list<int>(integer(min: 0, max: 26), minLength: 1, maxLength: 3),
    ).map<GuideStep>(
      (t) => t.$1
          ? GuideStepNumber(t.$2)
          : GuideHint(
              t.$3
                  .map(
                    (c) => c == 26 ? '\u25A1' : String.fromCharCode(0x41 + c),
                  )
                  .join(),
            ),
    );
