import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';
import 'package:morse_core/morse_core.dart';

import '../compose/morse_geometry.dart';
import '../compose/sentence_text.dart';
import '../compose/sentence_word_codes.dart';
import 'sentence_code_layout.dart';
import 'sentence_display.dart';
import 'sounder_colors.dart';
import 'sounder_type.dart';

/// The Panel card holding the Sentence: the Empty_Hint, one
/// `SentenceDisplay` at [fontSize] with line height 1.9, and the
/// decorative Word_Code_Shapes under each word. The Empty_Hint keeps its
/// space when the Sentence has text, and both the hint and the shapes are
/// excluded from semantics, so `SentenceDisplay` owns the only Sentence
/// semantics node.
///
/// The card computes the Sentence_Word_Spacing for its width
/// (`sentenceWordSpacingFor`) and gives the same `wordSpacing` to the
/// `SentenceDisplay` `Text` and to the `WordCodePainter`, so both lay out
/// the same lines and word boxes, and neighbouring codes on a line are at
/// least 12 px apart (V18). REQ-LOOK-16, REQ-LOOK-17, REQ-LOOK-25,
/// REQ-LOOK-29, REQ-LOOK-30 (visual-identity V12, V13).
class SentenceCard extends StatelessWidget {
  /// Creates the Sentence_Card. REQ-LOOK-16.
  const SentenceCard({
    super.key,
    required this.sentence,
    required this.fontSize,
  });

  /// The text shown while the Sentence is empty, ending in U+2026.
  /// REQ-LOOK-16.
  static const String emptyHint = 'Your words will appear here\u2026';

  /// Line height of the Sentence inside the card, leaving room under each
  /// line for the Word_Code_Shapes. REQ-LOOK-16.
  static const double lineHeight = 1.9;

  /// The Empty_Hint font size in logical pixels. REQ-LOOK-16.
  static const double emptyHintFontSize = 34;

  /// The Decoded_Items of the Sentence, oldest first. REQ-LOOK-16.
  final List<DecodedItem> sentence;

  /// The Sentence font size from the Screen_Metrics. REQ-LOOK-16.
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final empty = sentence.isEmpty;
    // The painter uses exactly the style the `Text` in SentenceDisplay
    // resolves to (DefaultTextStyle merged with its own style), with the
    // same word spacing, so line breaks match. REQ-LOOK-17, REQ-LOOK-30.
    final defaults = DefaultTextStyle.of(context);
    final bold = MediaQuery.boldTextOf(context);
    final textScaler = MediaQuery.textScalerOf(context);
    final textDirection = Directionality.of(context);
    TextStyle styleAt(double spacing) {
      var style = defaults.style.merge(
        SentenceDisplay.textStyle(fontSize, lineHeight, wordSpacing: spacing),
      );
      if (bold) {
        style = style.merge(const TextStyle(fontWeight: FontWeight.bold));
      }
      return style;
    }

    return DecoratedBox(
      decoration: BoxDecoration(
        color: SounderColors.panel,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: LayoutBuilder(
          builder: (context, constraints) {
            final spacing = sentenceWordSpacingFor(
              text: sentenceText(sentence),
              styleAt: styleAt,
              textScaler: textScaler,
              textDirection: textDirection,
              textHeightBehavior: defaults.textHeightBehavior,
              words: sentenceWordCodes(sentence, CodeTable().codes),
              fontSize: fontSize,
              width: constraints.maxWidth,
            );
            return Stack(
              children: [
                Visibility(
                  visible: empty,
                  maintainSize: true,
                  maintainState: true,
                  maintainAnimation: true,
                  child: ExcludeSemantics(
                    child: Text(
                      emptyHint,
                      softWrap: true,
                      style: SounderType.display(
                        emptyHintFontSize,
                        FontWeight.w500,
                        SounderColors.mutedText,
                      ),
                    ),
                  ),
                ),
                SentenceDisplay(
                  sentence: sentence,
                  fontSize: fontSize,
                  lineHeight: lineHeight,
                  wordSpacing: spacing,
                ),
                Positioned.fill(
                  child: ExcludeSemantics(
                    child: CustomPaint(
                      painter: WordCodePainter(
                        sentence: sentence,
                        fontSize: fontSize,
                        style: styleAt(spacing),
                        wordSpacing: spacing,
                        textScaler: textScaler,
                        textDirection: textDirection,
                        textHeightBehavior: defaults.textHeightBehavior,
                        color: SounderColors.text,
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Draws the Word_Code_Shapes: each word's letter codes (from
/// `sentenceWordCodes(sentence, CodeTable().codes)`, read at run time)
/// centred under the word's glyph box. It lays out a `TextPainter` with the
/// same text, [style] (including the Sentence_Word_Spacing), [textScaler],
/// [textDirection] and width as the `SentenceDisplay` `Text`, so the line
/// breaks are identical. Words with an Unknown_Letter_Item, broken across
/// lines or with a code wider than the line get no shapes. REQ-LOOK-17,
/// REQ-LOOK-29 (visual-identity V12, V18).
///
/// [shouldRepaint] is true only when the sentence, font size, text scaler,
/// colour or word spacing differ, so nothing repaints while no input
/// arrives. REQ-LOOK-25.
class WordCodePainter extends CustomPainter {
  /// Creates the painter. REQ-LOOK-17.
  WordCodePainter({
    required this.sentence,
    required this.fontSize,
    required this.style,
    required this.textScaler,
    required this.textDirection,
    required this.color,
    this.textHeightBehavior,
    this.wordSpacing = 0,
  });

  /// The Decoded_Items of the Sentence. REQ-LOOK-17.
  final List<DecodedItem> sentence;

  /// The Sentence font size in logical pixels. REQ-LOOK-17.
  final double fontSize;

  /// The resolved style of the `SentenceDisplay` `Text`. REQ-LOOK-17.
  final TextStyle style;

  /// The text scaler from `MediaQuery.textScalerOf`. REQ-LOOK-17.
  final TextScaler textScaler;

  /// The ambient text direction of the `Text`. REQ-LOOK-17.
  final TextDirection textDirection;

  /// The text height behaviour of the ambient `DefaultTextStyle`.
  final TextHeightBehavior? textHeightBehavior;

  /// Fill colour of the shapes, from `SounderColors`. REQ-LOOK-17.
  final Color color;

  /// The Sentence_Word_Spacing already applied in [style]; compared in
  /// [shouldRepaint]. V18. REQ-LOOK-30.
  final double wordSpacing;

  /// The Word_Codes this painter draws, from the Code_Table at run time.
  /// REQ-LOOK-17.
  List<WordCode> get words => sentenceWordCodes(sentence, CodeTable().codes);

  /// A `TextPainter` matching the `SentenceDisplay` `Text`, not yet laid
  /// out. The caller disposes it. REQ-LOOK-17.
  TextPainter textPainter() => TextPainter(
    text: TextSpan(text: sentenceText(sentence), style: style),
    textDirection: textDirection,
    textScaler: textScaler,
    textHeightBehavior: textHeightBehavior,
  );

  @override
  void paint(Canvas canvas, Size size) {
    if (sentence.isEmpty) return;
    final painter = textPainter();
    try {
      paintWordCodes(canvas, size, painter, words, fontSize, color);
    } finally {
      painter.dispose();
    }
  }

  /// True only when the sentence, font size, text scaler, colour or word
  /// spacing differ. REQ-LOOK-25.
  @override
  bool shouldRepaint(WordCodePainter oldDelegate) =>
      oldDelegate.fontSize != fontSize ||
      oldDelegate.wordSpacing != wordSpacing ||
      oldDelegate.textScaler != textScaler ||
      oldDelegate.color != color ||
      !listEquals(oldDelegate.sentence, sentence);
}

/// Lays out [painter] at the width of [size] and draws each word's codes
/// from `wordCodeRects`: every code at the Code_Unit `0.12 × fontSize`,
/// centred under its glyph box and shifted only to stay inside the width,
/// inside the line's lower leading. The room between codes comes from the
/// Sentence_Word_Spacing in the painter's style (V18); the old shrinking
/// unit and the `0.25 × fontSize` space estimate are removed. Skips words
/// with null codes, words broken across lines and codes wider than the
/// width. REQ-LOOK-17, REQ-LOOK-29, REQ-LOOK-30 (visual-identity V12, V18).
void paintWordCodes(
  Canvas canvas,
  Size size,
  TextPainter painter,
  List<WordCode> words,
  double fontSize,
  Color color,
) {
  painter.layout(maxWidth: size.width);
  final paint = Paint()
    ..color = color
    ..style = PaintingStyle.fill
    ..isAntiAlias = true;
  for (final r in wordCodeRects(painter, words, fontSize, size.width)) {
    _paintSpans(canvas, r.spans, r.rect.topLeft, r.unit, paint);
  }
}

/// Draws [spans] with their left edge at [origin]: a dot as a circle of
/// diameter [unit], a dash as a pill `3 × unit` by [unit]. REQ-LOOK-17.
void _paintSpans(
  Canvas canvas,
  List<SymbolSpan> spans,
  Offset origin,
  double unit,
  Paint paint,
) {
  final radius = Radius.circular(unit / 2);
  for (final span in spans) {
    final x = origin.dx + span.x * unit;
    final y = origin.dy;
    if (span.isDash) {
      canvas.drawRRect(
        RRect.fromLTRBR(x, y, x + 3 * unit, y + unit, radius),
        paint,
      );
    } else {
      canvas.drawCircle(Offset(x + unit / 2, y + unit / 2), unit / 2, paint);
    }
  }
}
