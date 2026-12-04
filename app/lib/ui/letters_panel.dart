import 'package:flutter/widgets.dart';
import 'package:morse_core/morse_core.dart';

import '../compose/code_glyphs.dart';
import 'morse_shape_painter.dart';
import 'sounder_colors.dart';
import 'sounder_type.dart';

/// The Letters_Panel: a Panel card (radius 24, padding 20, 1 px
/// Panel_Border edge) holding the 26 letters `A` to `Z` in alphabetical
/// order, in a `Wrap` so entries move onto a new line at narrow widths. The
/// letters and their codes are read from the Code_Table `codes` map at run
/// time. Each entry is the letter as one `Text` in Fraunces 600 at 28 px
/// with the key `letters-$letter`, followed by its code as Morse_Shapes
/// with a Dot_Unit of 7 and the key `letters-code-$letter`. Each entry has
/// a semantic label naming the letter and its code as words, for example
/// `W: dot dash dash`. REQ-LOOK-23, REQ-LETTERS-2, REQ-LETTERS-4,
/// REQ-GUIDE-16, REQ-A11Y-3.
class LettersPanel extends StatelessWidget {
  /// Creates the Letters_Panel. REQ-LETTERS-2.
  const LettersPanel({super.key});

  /// The entry letter font size in logical pixels (at least 24).
  /// REQ-LOOK-23, REQ-GUIDE-16.
  static const double entryFontSize = 28;

  /// The Dot_Unit of each entry's Morse_Shapes. REQ-LOOK-23.
  static const double codeUnit = 7;

  static final RegExp _singleLetter = RegExp(r'^[A-Z]$');

  @override
  Widget build(BuildContext context) {
    final codes = CodeTable().codes;
    final letters = codes.keys.where(_singleLetter.hasMatch).toList()..sort();
    return DecoratedBox(
      decoration: BoxDecoration(
        color: SounderColors.panel,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: SounderColors.panelBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Wrap(
          spacing: 20,
          runSpacing: 12,
          children: [
            for (final letter in letters) _entry(letter, codes[letter]!),
          ],
        ),
      ),
    );
  }

  /// One entry: letter and Morse_Shapes under one semantics node whose
  /// label is `<letter>: <code words>`. REQ-LOOK-23, REQ-LETTERS-4.
  Widget _entry(String letter, String code) {
    return Semantics(
      container: true,
      label: '$letter: ${codeWords(code)}',
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            letter,
            key: ValueKey('letters-$letter'),
            style: SounderType.display(
              entryFontSize,
              FontWeight.w600,
              SounderColors.text,
            ),
          ),
          const SizedBox(width: 10),
          MorseCode(
            key: ValueKey('letters-code-$letter'),
            code: code,
            unit: codeUnit,
            color: SounderColors.text,
          ),
        ],
      ),
    );
  }
}
