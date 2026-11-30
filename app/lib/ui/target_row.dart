import 'package:flutter/widgets.dart';
import 'package:morse_core/morse_core.dart';

import '../compose/code_glyphs.dart';
import '../compose/guide_step.dart';
import 'sounder_colors.dart';

/// The Target_Row: one cell per [guideTarget] letter, in a `Wrap` so the
/// cells move onto a new line at narrow widths. Each cell shows the letter
/// at 32 px, its code from the Code_Table as G7 glyphs at 24 px, and a
/// status line: the Tick `✓` for a matched letter, `next` for the
/// Current_Marker, or nothing. The next cell also has a 3 px outline (other
/// cells 1 px), so done, next and pending differ by text and outline width,
/// not by colour. Each cell has a semantic label holding the letter, its
/// code as words and whether it is done or next.
/// REQ-GUIDE-11, REQ-GUIDE-16, REQ-GUIDE-18, REQ-A11Y-3.
class TargetRow extends StatelessWidget {
  /// Creates the Target_Row for a Matched_Count of [matched], 0 to 5.
  /// REQ-GUIDE-11.
  const TargetRow({super.key, required this.matched});

  /// The Tick shown on a matched letter (U+2713). REQ-GUIDE-11.
  static const String tick = '\u2713';

  /// The Current_Marker text on the next letter to key. REQ-GUIDE-11.
  static const String nextText = 'next';

  /// The Target_Row letter font size in logical pixels (at least 32).
  /// REQ-GUIDE-16.
  static const double letterFontSize = 32;

  /// The code and status font size in logical pixels (at least 24).
  /// REQ-GUIDE-16.
  static const double codeFontSize = 24;

  /// The Matched_Count, 0 to 5. REQ-GUIDE-11.
  final int matched;

  @override
  Widget build(BuildContext context) {
    final codes = CodeTable().codes;
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        for (var i = 0; i < guideTarget.length; i++)
          _cell(guideTarget[i], codes[guideTarget[i]]!, i),
      ],
    );
  }

  Widget _cell(String letter, String code, int index) {
    final done = index < matched;
    final next = index == matched;
    final status = done ? tick : (next ? nextText : '');
    final labelSuffix = done ? ', done' : (next ? ', next' : '');
    const textStyle = TextStyle(color: SounderColors.text);
    return Semantics(
      container: true,
      label: '$letter: ${codeWords(code)}$labelSuffix',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: SounderColors.released,
          border: Border.all(color: SounderColors.text, width: next ? 3 : 1),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              letter,
              style: textStyle.copyWith(fontSize: letterFontSize),
            ),
            Text(
              codeGlyphs(code),
              style: textStyle.copyWith(fontSize: codeFontSize),
            ),
            Text(
              status,
              style: textStyle.copyWith(fontSize: codeFontSize),
            ),
          ],
        ),
      ),
    );
  }
}
