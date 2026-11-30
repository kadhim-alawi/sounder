/// Property-based tests for the first-run-guide Step_Function in
/// `lib/compose/guide_step.dart`, one `property(...)` per correctness
/// property in the design. Each uses a single `forAll` with
/// `maxExamples: 200` and the fixed seed `(800 + N) * 1000 + 3` for
/// Property N (REQ-GUIDETEST-1, REQ-GUIDETEST-5).
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiri_check/kiri_check.dart';
import 'package:sounder/compose/guide_step.dart';

import 'support/guide_arbitraries.dart';

/// Records the counterexample and seed so a failure can be reproduced. The
/// generated Sentences are synthetic, not user text (REQ-GUIDETEST-1).
void Function(Object?) report(int seed) =>
    (x) => printOnFailure('Falsifying example: $x, seed: $seed');

void main() {
  // Feature: first-run-guide, Property 1: The step never decreases while only correct letters are added
  property('REQ-GUIDETEST-1, REQ-GUIDE-8: '
      'the step never decreases while only correct letters are added', () {
    forAll(
      guideRunArb(),
      (run) {
        var previous = 0;
        for (final input in run) {
          final step = input.step;
          // Only matching prefixes are generated, so a hint is a failure.
          expect(step, isA<GuideStepNumber>(), reason: '$input');
          final number = (step as GuideStepNumber).number;
          expect(number, greaterThanOrEqualTo(previous), reason: '$input');
          previous = number;
        }
      },
      maxExamples: 200,
      seed: 801003,
      onFalsify: report(801003),
    );
  });

  // Feature: first-run-guide, Property 2: A wrong word always yields the hint with its decoded text
  property('REQ-GUIDETEST-1, REQ-GUIDE-8: '
      'a wrong word always yields the hint with its decoded text', () {
    forAll(
      guideHintCaseArb(),
      (c) {
        expect(c.input.success, isFalse);
        expect(c.input.step, GuideHint(c.expectedWord), reason: '$c');
      },
      maxExamples: 200,
      seed: 802003,
      onFalsify: report(802003),
    );
  });

  // Feature: first-run-guide, Property 3: The step is a pure function of state
  property('REQ-GUIDETEST-1, REQ-GUIDE-9, REQ-GUIDE-14: '
      'the step is a pure function of state', () {
    forAll(
      guideStateCaseArb(),
      (c) {
        final input = c.build();
        final other = c.build();
        // The separately built input is equal but shares no list instance.
        expect(identical(input.sentence, other.sentence), isFalse);
        expect(other.sentence, input.sentence);
        final first = input.step;
        expect(input.step, first, reason: '$c');
        expect(other.step, first, reason: '$c');
      },
      maxExamples: 200,
      seed: 803003,
      onFalsify: report(803003),
    );
  });
}
