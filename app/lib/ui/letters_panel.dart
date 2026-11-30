import 'package:flutter/widgets.dart';
import 'package:morse_core/morse_core.dart';

import '../compose/code_glyphs.dart';
import 'sounder_colors.dart';

/// The Letters_Panel: the 26 letters `A` to `Z` in alphabetical order, in a
/// `Wrap` so entries move onto a new line at narrow widths. The letters and
/// their codes are read from the Code_Table `codes` map at run time, and
/// each code is shown with the G7 glyphs. Each entry is shown at 24 px with
/// colours from [SounderColors] only, and has a semantic label naming the
/// letter and its code as words, for example `W: dot dash dash`.
/// REQ-LETTERS-2, REQ-LETTERS-4, REQ-GUIDE-16, REQ-A11Y-3.
class LettersPanel extends StatelessWidget {
  /// Creates the Letters_Panel. REQ-LETTERS-2.
  const LettersPanel({super.key});

  /// The entry font size in logical pixels (at least 24). REQ-GUIDE-16.
  static const double entryFontSize = 24;

  static final RegExp _singleLetter = RegExp(r'^[A-Z]$');

  @override
  Widget build(BuildContext context) {
    final codes = CodeTable().codes;
    final letters = codes.keys.where(_singleLetter.hasMatch).toList()..sort();
    return Wrap(
      spacing: 24,
      runSpacing: 8,
      children: [
        for (final letter in letters) _entry(letter, codes[letter]!),
      ],
    );
  }

  Widget _entry(String letter, String code) {
    return Semantics(
      container: true,
      label: '$letter: ${codeWords(code)}',
      excludeSemantics: true,
      child: Text(
        '$letter  ${codeGlyphs(code)}',
        key: ValueKey('letters-$letter'),
        style: const TextStyle(
          color: SounderColors.text,
          fontSize: entryFontSize,
        ),
      ),
    );
  }
}
