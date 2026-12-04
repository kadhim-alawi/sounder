/// Widget tests for the Sentence_Card (visual-identity Property 9, widget
/// part: Sentence shapes come from the code table).
///
/// The Sentences below are synthetic test data, not user input.
///
/// **Validates: Requirements REQ-LOOK-16, REQ-LOOK-17, REQ-LOOKTEST-8**
library;

import 'dart:ui' show BoxHeightStyle;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:morse_core/morse_core.dart';
import 'package:sounder/compose/sentence_word_codes.dart';
import 'package:sounder/ui/sentence_card.dart';
import 'package:sounder/ui/sentence_display.dart';

/// Builds a Sentence from [text]: a space is a Word_Space, `?` an
/// Unknown_Letter_Item (shown as the Placeholder), any other character a
/// Letter_Item.
List<DecodedItem> _sentence(String text) => [
  for (final c in text.split(''))
    if (c == ' ')
      const DecodedItem.wordSpace()
    else if (c == '?')
      const DecodedItem.unknownLetter('......')
    else
      DecodedItem.letter(c),
];

/// Sentences covering one word, several words, a Placeholder word, and long
/// Spell-mode words that wrap at the narrow card width.
const List<String> _texts = [
  'I',
  'I W S W P',
  'HELLO WORLD',
  'I ?W S',
  'PLEASE BRING ME SOME WATER AND A BLANKET NOW',
  'ABCDEFGHIJKLMNOPQRSTUVWXYZ ABCDEFGHIJKLM',
];

Future<void> _pump(
  WidgetTester tester,
  List<DecodedItem> sentence, {
  double width = 600,
  double fontSize = 52,
  double textScale = 1,
}) => tester.pumpWidget(
  MaterialApp(
    home: MediaQuery(
      data: MediaQueryData(textScaler: TextScaler.linear(textScale)),
      child: Material(
        child: Align(
          alignment: Alignment.topLeft,
          child: SizedBox(
            width: width,
            child: SentenceCard(sentence: sentence, fontSize: fontSize),
          ),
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

WordCodePainter _painter(WidgetTester tester) =>
    tester.widget<CustomPaint>(_painterFinder).painter! as WordCodePainter;

RenderParagraph _paragraph(WidgetTester tester) =>
    tester.renderObject<RenderParagraph>(
      find.descendant(
        of: find.byType(SentenceDisplay),
        matching: find.byType(RichText),
      ),
    );

void main() {
  final codes = const CodeTable().codes;

  // Feature: visual-identity, Property 9: Sentence shapes come from the
  // code table (widget part)
  testWidgets(
    'REQ-LOOK-17, REQ-LOOKTEST-8: the painter draws the Code_Table code of '
    'each letter of each word, and null for a word with a Placeholder',
    (tester) async {
      for (final text in _texts) {
        final sentence = _sentence(text);
        await _pump(tester, sentence);
        final painter = _painter(tester);

        expect(painter.sentence, sentence, reason: text);
        final words = painter.words;
        final expectedWords = text.split(' ');
        expect(words, hasLength(expectedWords.length), reason: text);
        for (var w = 0; w < words.length; w++) {
          final word = expectedWords[w];
          expect(words[w].end - words[w].start, word.length, reason: text);
          expect(
            words[w].letterCodes,
            word.contains('?')
                ? isNull
                : [for (final c in word.split('')) codes[c]!],
            reason: '$text, word $w',
          );
        }
        final fromTable = sentenceWordCodes(sentence, codes);
        expect(words, hasLength(fromTable.length), reason: text);
        for (var w = 0; w < words.length; w++) {
          expect(words[w].start, fromTable[w].start, reason: text);
          expect(words[w].end, fromTable[w].end, reason: text);
          expect(words[w].letterCodes, fromTable[w].letterCodes, reason: text);
        }
      }
    },
  );

  testWidgets('REQ-LOOK-17, REQ-LOOKTEST-8: the painter word boxes equal the '
      'RenderParagraph boxes of the SentenceDisplay Text, at two widths and '
      'two text scales', (tester) async {
    for (final width in const [320.0, 900.0]) {
      for (final scale in const [1.0, 1.5]) {
        for (final text in _texts) {
          final reason = '"$text", width $width, scale $scale';
          final sentence = _sentence(text);
          await _pump(
            tester,
            sentence,
            width: width,
            fontSize: 36,
            textScale: scale,
          );

          final paragraph = _paragraph(tester);
          final paintBox = tester.renderObject<RenderBox>(_painterFinder);
          // The painter's canvas starts where the paragraph starts and is
          // exactly as wide, so the same layout width is used.
          expect(
            paintBox.localToGlobal(Offset.zero),
            paragraph.localToGlobal(Offset.zero),
            reason: reason,
          );
          expect(paintBox.size.width, paragraph.size.width, reason: reason);

          final painter = _painter(tester);
          expect(painter.textScaler, TextScaler.linear(scale), reason: reason);
          final textPainter = painter.textPainter()
            ..layout(maxWidth: paintBox.size.width);
          addTearDown(textPainter.dispose);
          // Same height means the same number of lines.
          expect(textPainter.height, paragraph.textSize.height, reason: reason);
          for (final word in painter.words) {
            final selection = TextSelection(
              baseOffset: word.start,
              extentOffset: word.end,
            );
            final expected = paragraph.getBoxesForSelection(
              selection,
              boxHeightStyle: BoxHeightStyle.tight,
            );
            final actual = textPainter.getBoxesForSelection(
              selection,
              boxHeightStyle: BoxHeightStyle.tight,
            );
            expect(actual, hasLength(expected.length), reason: reason);
            for (var b = 0; b < actual.length; b++) {
              final a = actual[b].toRect();
              final e = expected[b].toRect();
              expect(a.left, closeTo(e.left, 0.01), reason: reason);
              expect(a.top, closeTo(e.top, 0.01), reason: reason);
              expect(a.right, closeTo(e.right, 0.01), reason: reason);
              expect(a.bottom, closeTo(e.bottom, 0.01), reason: reason);
            }
          }
        }
      }
    }
  });

  testWidgets(
    'REQ-LOOK-16: the Empty_Hint shows while the Sentence is empty and '
    'keeps its space when text appears',
    (tester) async {
      await _pump(tester, const []);
      final hint = find.text(SentenceCard.emptyHint);
      expect(hint, findsOneWidget);
      expect(
        tester
            .widget<Visibility>(
              find.ancestor(of: hint, matching: find.byType(Visibility)),
            )
            .visible,
        isTrue,
      );
      final emptyHintSize = tester.getSize(hint);
      final emptyCardSize = tester.getSize(find.byType(SentenceCard));

      await _pump(tester, _sentence('I'));
      expect(hint, findsOneWidget);
      final visibility = tester.widget<Visibility>(
        find.ancestor(of: hint, matching: find.byType(Visibility)),
      );
      expect(visibility.visible, isFalse);
      expect(visibility.maintainSize, isTrue);
      expect(tester.getSize(hint), emptyHintSize);
      expect(tester.getSize(find.byType(SentenceCard)), emptyCardSize);
    },
  );

  testWidgets(
    'REQ-LOOK-16, REQ-LOOK-17, REQ-LOOKTEST-8: the Empty_Hint and the '
    'Word_Code_Shapes are excluded from semantics; only the Sentence node '
    'remains',
    (tester) async {
      final semantics = tester.ensureSemantics();

      await _pump(tester, const []);
      expect(find.bySemanticsLabel(RegExp('Your words')), findsNothing);
      expect(
        tester.getSemantics(find.byType(SentenceDisplay)),
        isSemantics(label: 'Sentence is empty'),
      );

      await _pump(tester, _sentence('I W'));
      expect(find.bySemanticsLabel(RegExp('Your words')), findsNothing);
      expect(
        find.ancestor(
          of: _painterFinder,
          matching: find.byType(ExcludeSemantics),
        ),
        findsWidgets,
      );
      final node = tester.getSemantics(find.byType(SentenceDisplay));
      expect(node, isSemantics(label: 'Sentence', value: 'I W'));
      expect(node.childrenCount, 0);

      semantics.dispose();
    },
  );
}
