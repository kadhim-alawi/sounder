import 'package:flutter/widgets.dart';
import 'package:morse_core/morse_core.dart';

import '../compose/sentence_text.dart';
import 'sounder_colors.dart';
import 'sounder_type.dart';

/// Shows the Sentence text as exactly one `Text` in Fraunces 600 at
/// [fontSize] (36 by default) with line height [lineHeight], wrapping onto
/// further lines with no line limit and nothing truncated, clipped or
/// elided. An Unknown_Letter_Item shows as the Placeholder. Semantics:
/// label "Sentence" with the text as value, or label "Sentence is empty"
/// when there is no text.
/// REQ-KEY-9, REQ-KEY-10, REQ-KEY-11, REQ-A11Y-1, REQ-A11Y-3, REQ-A11Y-4,
/// REQ-A11Y-5, REQ-SPEAK-3, REQ-LOOK-16, REQ-LOOK-27, REQ-LOOKAMEND-5.
class SentenceDisplay extends StatelessWidget {
  /// Creates the Sentence display. REQ-KEY-9, REQ-LOOK-16.
  const SentenceDisplay({
    super.key,
    required this.sentence,
    this.fontSize = defaultFontSize,
    this.lineHeight = 1.0,
    this.wordSpacing = 0,
  });

  /// The default display font size in logical pixels (at least 32).
  /// REQ-KEY-9, REQ-LOOK-24.
  static const double defaultFontSize = 36;

  /// The Decoded_Items of the Sentence, oldest first. REQ-KEY-10.
  final List<DecodedItem> sentence;

  /// The font size in logical pixels. REQ-KEY-9, REQ-LOOK-16.
  final double fontSize;

  /// The line height as a multiple of [fontSize]; the Sentence_Card passes
  /// 1.9 to leave room for the Word_Code_Shapes. REQ-LOOK-16.
  final double lineHeight;

  /// Extra width in logical pixels added to every space: the
  /// Sentence_Word_Spacing inside the Sentence_Card, 0 elsewhere (the
  /// Fallback_View). V18. REQ-LOOK-30, REQ-LOOK-31.
  final double wordSpacing;

  /// The style of the Sentence `Text`: Fraunces 600 at [fontSize], Text
  /// colour, height [lineHeight], even leading. The Sentence_Card's
  /// `WordCodePainter` lays out with the same style. With a non-zero
  /// [wordSpacing] the style also sets `wordSpacing`; with 0 it is exactly
  /// the style without it. REQ-LOOK-16, REQ-LOOK-17, REQ-LOOK-30,
  /// REQ-LOOK-31.
  static TextStyle textStyle(
    double fontSize,
    double lineHeight, {
    double wordSpacing = 0,
  }) {
    final style = SounderType.display(
      fontSize,
      FontWeight.w600,
      SounderColors.text,
    ).copyWith(
      height: lineHeight,
      leadingDistribution: TextLeadingDistribution.even,
    );
    return wordSpacing == 0 ? style : style.copyWith(wordSpacing: wordSpacing);
  }

  @override
  Widget build(BuildContext context) {
    final text = sentenceText(sentence);
    return Semantics(
      container: true,
      label: text.isEmpty ? 'Sentence is empty' : 'Sentence',
      value: text.isEmpty ? null : text,
      excludeSemantics: true,
      child: SizedBox(
        width: double.infinity,
        child: Text(
          text,
          softWrap: true,
          style: textStyle(fontSize, lineHeight, wordSpacing: wordSpacing),
        ),
      ),
    );
  }
}
