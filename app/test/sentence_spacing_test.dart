// Widget test for the word codes at the normal size with computed word
// spacing (visual-identity V18, task 13.4, Property 17 widget part). The
// Sentences are synthetic test data. No pumpAndSettle (REQ-LOOKTEST-9).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:morse_core/morse_core.dart';
import 'package:sounder/compose/morse_geometry.dart';
import 'package:sounder/compose/sentence_word_spacing.dart';
import 'package:sounder/speech/fallback_view.dart';
import 'package:sounder/ui/sentence_card.dart';
import 'package:sounder/ui/sentence_code_layout.dart';
import 'package:sounder/ui/sentence_display.dart';

/// [text] as Decoded_Items: a space is a Word_Space, anything else a
/// Letter_Item.
List<DecodedItem> _sentence(String text) => [
  for (final c in text.split(''))
    c == ' ' ? const DecodedItem.wordSpace() : DecodedItem.letter(c),
];

/// The card widths and Sentence font sizes of the two layouts: the right
/// column at 1024 px (Wide_Layout) and the content width at 320 px
/// (Narrow_Layout).
const List<(String, double, double)> _layouts = [
  ('Wide_Layout at 1024 px', 508, 52),
  ('Narrow_Layout at 320 px', 288, 36),
];

Future<void> _pump(
  WidgetTester tester,
  String text, {
  required double width,
  required double fontSize,
}) => tester.pumpWidget(
  MaterialApp(
    home: Material(
      child: Align(
        alignment: Alignment.topLeft,
        child: SizedBox(
          width: width,
          child: SentenceCard(sentence: _sentence(text), fontSize: fontSize),
        ),
      ),
    ),
  ),
);

Finder get _painterFinder => find.descendant(
  of: find.byType(SentenceCard),
  matching: find.byWidgetPredicate(
    (w) => w is CustomPaint && w.painter is WordCodePainter,
  ),
);

/// Checks every Code_Box of the pumped card: one per word in [count], each
/// at the Code_Unit, inside the width, and same-line neighbours at least
/// Code_Gap apart. Returns the card's word spacing.
double _expectCodes(
  WidgetTester tester, {
  required String reason,
  required double fontSize,
  required int count,
}) {
  final paint = tester.widget<CustomPaint>(_painterFinder);
  final painter = paint.painter! as WordCodePainter;
  final width = tester.getSize(_painterFinder).width;
  final textPainter = painter.textPainter()..layout(maxWidth: width);
  addTearDown(textPainter.dispose);
  final rects = wordCodeRects(textPainter, painter.words, fontSize, width);
  expect(rects, hasLength(count), reason: reason);
  final unit = codeUnitFor(fontSize);
  for (final r in rects) {
    expect(
      r.rect.width,
      closeTo(wordWidth(r.word.letterCodes!) * 0.12 * fontSize, 1e-9),
      reason: reason,
    );
    expect(r.unit, closeTo(unit, 1e-9), reason: reason);
    expect(r.rect.left, greaterThanOrEqualTo(-1e-9), reason: reason);
    expect(r.rect.right, lessThanOrEqualTo(width + 1e-9), reason: reason);
  }
  for (var i = 0; i + 1 < rects.length; i++) {
    final a = rects[i].rect;
    final b = rects[i + 1].rect;
    if ((a.top - b.top).abs() > 1e-6) continue;
    expect(
      b.left - a.right,
      greaterThanOrEqualTo(minCodeGap - spacingTolerance),
      reason: '$reason: codes ${i + 1} and ${i + 2}',
    );
  }
  final display = tester.widget<SentenceDisplay>(find.byType(SentenceDisplay));
  expect(display.wordSpacing, painter.wordSpacing, reason: reason);
  expect(painter.style.wordSpacing ?? 0, painter.wordSpacing, reason: reason);
  return painter.wordSpacing;
}

void main() {
  for (final (name, width, fontSize) in _layouts) {
    testWidgets(
      'REQ-LOOK-17, REQ-LOOK-29, REQ-LOOK-30, REQ-LOOKTEST-14: in the $name '
      'the codes of I W S W P are each at 0.12 × $fontSize per unit, inside '
      'the card and at least 12 px apart on a line',
      (tester) async {
        await _pump(tester, 'I W S W P', width: width, fontSize: fontSize);
        expect(tester.takeException(), isNull);
        _expectCodes(
          tester,
          reason: 'I W S W P, $name',
          fontSize: fontSize,
          count: 5,
        );
      },
    );

    testWidgets(
      'REQ-LOOK-30, REQ-LOOKTEST-14: in the $name the long codes of '
      'JQ YJ QY need extra word spacing, and with it every code is at its '
      'normal size and at least 12 px from its neighbour',
      (tester) async {
        await _pump(tester, 'JQ YJ QY', width: width, fontSize: fontSize);
        expect(tester.takeException(), isNull);
        final spacing = _expectCodes(
          tester,
          reason: 'JQ YJ QY, $name',
          fontSize: fontSize,
          count: 3,
        );
        expect(spacing, greaterThan(0));
      },
    );
  }

  testWidgets('REQ-LOOK-30: a Sentence whose codes already have room gets '
      'word spacing 0', (tester) async {
    await _pump(tester, 'E T', width: 508, fontSize: 52);
    final painter =
        tester.widget<CustomPaint>(_painterFinder).painter! as WordCodePainter;
    expect(painter.wordSpacing, 0);
    expect(
      tester.widget<SentenceDisplay>(find.byType(SentenceDisplay)).wordSpacing,
      0,
    );
  });

  testWidgets('REQ-LOOK-31, REQ-LOOK-24: the Fallback_View shows the Sentence '
      'through SentenceDisplay with word spacing 0', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: FallbackView(sentence: _sentence('JQ YJ QY'), onClose: () {}),
      ),
    );
    final display = tester.widget<SentenceDisplay>(
      find.byType(SentenceDisplay),
    );
    expect(display.wordSpacing, 0);
    final text = tester.widget<Text>(
      find.descendant(
        of: find.byType(SentenceDisplay),
        matching: find.byType(Text),
      ),
    );
    expect(text.style!.wordSpacing, isNull);
  });
}
