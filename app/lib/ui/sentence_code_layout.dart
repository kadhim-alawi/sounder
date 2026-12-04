import 'dart:ui' show BoxHeightStyle, Rect;

import 'package:flutter/painting.dart';

import '../compose/morse_geometry.dart';
import '../compose/sentence_word_codes.dart';
import '../compose/sentence_word_spacing.dart';

/// One word's Code_Box to draw: the word, its symbol spans, the box (at the
/// Code_Unit, inside the line) and the Code_Unit. REQ-LOOK-17, REQ-LOOK-29.
final class WordCodeRect {
  /// Creates a Code_Box. REQ-LOOK-29.
  const WordCodeRect({
    required this.word,
    required this.spans,
    required this.rect,
    required this.unit,
  });

  /// The word the box belongs to. REQ-LOOK-17.
  final WordCode word;

  /// `layoutWord(word.letterCodes)`. REQ-LOOK-17.
  final List<SymbolSpan> spans;

  /// `wordWidth × unit` wide and `unit` high, inside `[0, width]`.
  /// REQ-LOOK-29.
  final Rect rect;

  /// The Code_Unit, `0.12 × fontSize`. REQ-LOOK-29.
  final double unit;
}

/// The codeable words of a laid-out [painter] as `WordSlot`s: words with
/// codes, a non-zero Code_Box no wider than [lineWidth], and one glyph box
/// (not broken across lines). The line index is the first line whose
/// running bottom lies below the box centre. V12, V18. REQ-LOOK-17,
/// REQ-LOOK-29.
List<WordSlot> wordSlots(
  TextPainter painter,
  List<WordCode> words,
  double fontSize,
  double lineWidth,
) {
  final unit = codeUnitFor(fontSize);
  final bottoms = <double>[];
  var running = 0.0;
  for (final line in painter.computeLineMetrics()) {
    running += line.height;
    bottoms.add(running);
  }
  final slots = <WordSlot>[];
  for (final (i, word) in words.indexed) {
    final codes = word.letterCodes;
    if (codes == null) continue; // V12: placeholder word
    final codeWidth = wordWidth(codes) * unit;
    if (codeWidth == 0 || codeWidth > lineWidth) continue; // V18
    final boxes = painter.getBoxesForSelection(
      TextSelection(baseOffset: word.start, extentOffset: word.end),
      boxHeightStyle: BoxHeightStyle.tight,
    );
    if (boxes.length != 1) continue; // V12: word broken across lines
    final box = boxes.single.toRect();
    var line = bottoms.indexWhere((bottom) => box.center.dy < bottom);
    if (line < 0) line = bottoms.isEmpty ? 0 : bottoms.length - 1;
    slots.add(
      WordSlot(
        index: i,
        line: line,
        left: box.left,
        right: box.right,
        bottom: box.bottom,
        codeWidth: codeWidth,
      ),
    );
  }
  return slots;
}

/// The Code_Boxes to draw for a [painter] already laid out at [width]: one
/// per slot, at the Code_Unit, centred under its glyph box and shifted only
/// as [placeCode] allows, inside the line's lower leading. REQ-LOOK-17,
/// REQ-LOOK-29.
List<WordCodeRect> wordCodeRects(
  TextPainter painter,
  List<WordCode> words,
  double fontSize,
  double width,
) {
  final unit = codeUnitFor(fontSize);
  return [
    for (final s in wordSlots(painter, words, fontSize, width))
      () {
        final (left, _) = placeCode(s.centre, s.codeWidth, width);
        final word = words[s.index];
        return WordCodeRect(
          word: word,
          spans: layoutWord(word.letterCodes!),
          unit: unit,
          rect: Rect.fromLTWH(left, s.bottom + unit, s.codeWidth, unit),
        );
      }(),
  ];
}

/// The Sentence_Word_Spacing for [text] laid out at [width] with the style
/// `styleAt(s)` (the Sentence style with `wordSpacing: s`), [textScaler],
/// [textDirection] and [textHeightBehavior], as the `SentenceDisplay`
/// `Text` lays it out. 0 for an empty text or a non-positive width. Makes
/// at most `maxSpacingPasses` layouts at [width] and one at infinite width;
/// every `TextPainter` is disposed. V18. REQ-LOOK-30.
double sentenceWordSpacingFor({
  required String text,
  required TextStyle Function(double spacing) styleAt,
  required TextScaler textScaler,
  required TextDirection textDirection,
  TextHeightBehavior? textHeightBehavior,
  required List<WordCode> words,
  required double fontSize,
  required double width,
}) {
  if (text.isEmpty || width <= 0 || !width.isFinite) return 0;
  TextPainter painterAt(double s) => TextPainter(
    text: TextSpan(text: text, style: styleAt(s)),
    textDirection: textDirection,
    textScaler: textScaler,
    textHeightBehavior: textHeightBehavior,
  );
  return sentenceWordSpacing(
    slotsAt: (s) {
      final p = painterAt(s)..layout(maxWidth: width);
      try {
        return placeSlots(wordSlots(p, words, fontSize, width), width);
      } finally {
        p.dispose();
      }
    },
    bound: () {
      final p = painterAt(0)..layout();
      try {
        return spacingBound(wordSlots(p, words, fontSize, width));
      } finally {
        p.dispose();
      }
    },
  );
}
