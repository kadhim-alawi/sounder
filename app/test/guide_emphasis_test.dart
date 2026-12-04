// Tests for the bold key actions in the Guide_Line (visual-identity V24,
// item 6 of the browser UI fixes). The bold is styling only: the plain text
// and the screen-reader label stay `guideLineText(step)`. Hint words are
// synthetic test data. No pumpAndSettle (REQ-LOOKTEST-9).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kiri_check/kiri_check.dart';
import 'package:sounder/compose/guide_emphasis.dart';
import 'package:sounder/compose/guide_step.dart';
import 'package:sounder/ui/guide_panel.dart';

/// The bold phrases item 6 names, per step.
const Map<int, List<String>> expectedBold = {
  1: ['Space', 'quickly for a dot', 'hold it for a dash'],
  2: ['I W S W P', 'Pause'],
  3: ['Expand', 'Down arrow'],
  4: ['1', 'click one'],
  5: [],
};

/// Every Guide_Step: a step 1 to 5, or a Guide_Hint whose word is 1 to 4
/// characters from `A` to `Z`, `0` to `9` and the Placeholder.
Arbitrary<GuideStep> guideStepArb() =>
    combine3(
      boolean(),
      integer(min: 1, max: 5),
      list<int>(integer(min: 0, max: 36), minLength: 1, maxLength: 4),
    ).map<GuideStep>(
      (t) => t.$1
          ? GuideStepNumber(t.$2)
          : GuideHint(
              t.$3
                  .map(
                    (c) => c == 36
                        ? '\u25A1'
                        : c < 26
                        ? String.fromCharCode(0x41 + c)
                        : String.fromCharCode(0x30 + c - 26),
                  )
                  .join(),
            ),
    );

/// The bold runs of the Guide_Line RichText in the pumped panel.
List<String> boldRuns(WidgetTester tester, String plain) {
  final rich = tester.widget<RichText>(
    find.descendant(of: find.text(plain), matching: find.byType(RichText)),
  );
  final bold = <String>[];
  rich.text.visitChildren((span) {
    if (span is TextSpan &&
        span.style?.fontWeight == FontWeight.w700 &&
        (span.text ?? '').isNotEmpty) {
      bold.add(span.text!);
    }
    return true;
  });
  return bold;
}

void main() {
  property(
    'REQ-LOOK-36, REQ-LOOKAMEND-7, REQ-LOOKTEST-15: for all '
    'Guide_Steps the parts join to exactly guideLineText, the bold parts '
    'are the step\'s key actions in order, and a hint word is never bold',
    () {
      forAll(
        guideStepArb(),
        (step) {
          final parts = guideLineParts(step);
          expect(parts.map((p) => p.text).join(), guideLineText(step));
          expect(parts.every((p) => p.text.isNotEmpty), isTrue);
          final bold = [
            for (final p in parts)
              if (p.bold) p.text,
          ];
          switch (step) {
            case GuideStepNumber(:final number):
              expect(bold, expectedBold[number]);
            case GuideHint(:final word):
              expect(bold, ['Undo']);
              // The run holding the word is plain.
              final prefix = 'Hmm, that was $word';
              expect(parts.first.bold, isFalse);
              expect(parts.first.text.startsWith(prefix), isTrue);
          }
        },
        maxExamples: 200,
        seed: 936001,
        onFalsify: (x) =>
            printOnFailure('Falsifying example: $x, seed: 936001'),
      );
    },
  );

  test('REQ-LOOK-36: a hint for the word UNDO still emphasises only the '
      'Undo of "Press Undo"', () {
    const step = GuideHint('UNDO');
    final parts = guideLineParts(step);
    expect(parts.where((p) => p.bold).map((p) => p.text), ['Undo']);
    expect(parts.first.text, 'Hmm, that was UNDO. Press ');
  });

  for (final step in <GuideStep>[
    for (var n = 1; n <= 5; n++) GuideStepNumber(n),
    const GuideHint('IW'),
  ]) {
    testWidgets(
      'REQ-LOOK-36, REQ-GUIDE-19, REQ-LOOKTEST-15: the Guide_Panel for '
      '$step shows the key actions in bold, keeps the plain text and reads '
      'the same text to a screen reader',
      (tester) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(
          MaterialApp(
            home: Material(
              child: SingleChildScrollView(
                child: GuidePanel(step: step, matched: 0, onClose: () {}),
              ),
            ),
          ),
        );
        final plain = guideLineText(step);
        expect(find.text(plain), findsOneWidget);
        expect(
          boldRuns(tester, plain),
          step is GuideHint
              ? ['Undo']
              : expectedBold[(step as GuideStepNumber).number],
        );
        expect(
          tester.getSemantics(find.text(plain)),
          isSemantics(label: plain, isLiveRegion: true),
        );
        // Bold is a weight only: same family and colour as the line.
        final rich = tester.widget<RichText>(
          find.descendant(
            of: find.text(plain),
            matching: find.byType(RichText),
          ),
        );
        rich.text.visitChildren((span) {
          if (span is TextSpan && span.text != null && span.style != null) {
            expect(span.style!.color, isNull);
            expect(span.style!.fontFamily, isNull);
          }
          return true;
        });
        semantics.dispose();
      },
    );
  }
}
