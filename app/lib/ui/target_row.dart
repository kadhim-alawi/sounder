import 'package:flutter/widgets.dart';
import 'package:morse_core/morse_core.dart';

import '../compose/code_glyphs.dart';
import '../compose/guide_step.dart';
import 'morse_shape_painter.dart';
import 'sounder_colors.dart';
import 'sounder_type.dart';

/// The Target_Row: one tile per [guideTarget] letter, in a `Wrap` so the
/// tiles move onto a new line at narrow widths. Each tile shows the letter
/// in Fraunces 600 at 32 px, its code from the Code_Table (read at run time)
/// as Morse_Shapes with a Dot_Unit of 6, and a status line.
///
/// - Done (index below the Matched_Count): Ghost-light fill, letter and
///   shapes in Text-on-ghost-light, status `✓` and `DONE` as two texts.
/// - Next (index equal to the Matched_Count): Panel fill, 2 px Pumpkin
///   border, status `NEXT` in Pumpkin.
/// - Pending: Panel fill, 1 px Control outline border, empty status line
///   (keeps tile heights equal).
///
/// Done, next and pending differ by text and border, not only by colour,
/// and each tile keeps its semantic label: the letter, its code as words and
/// whether it is done or next.
/// REQ-LOOK-19, REQ-LOOKAMEND-9, REQ-GUIDE-11, REQ-GUIDE-16, REQ-GUIDE-18.
class TargetRow extends StatelessWidget {
  /// Creates the Target_Row for a Matched_Count of [matched], 0 to 5.
  /// REQ-GUIDE-11.
  const TargetRow({super.key, required this.matched});

  /// The Tick shown on a done tile (U+2713), drawn from Inter.
  /// REQ-GUIDE-11, REQ-LOOK-19.
  static const String tick = '\u2713';

  /// The text after the Tick on a done tile. REQ-LOOK-19, REQ-LOOKAMEND-9.
  static const String doneText = 'DONE';

  /// The Current_Marker text on the next tile. REQ-GUIDE-11, REQ-LOOK-19.
  static const String nextText = 'NEXT';

  /// The tile letter font size in logical pixels (at least 32).
  /// REQ-GUIDE-16, REQ-LOOK-19.
  static const double letterFontSize = 32;

  /// The status line font size in logical pixels. REQ-LOOK-19.
  static const double statusFontSize = 18;

  /// The Dot_Unit of each tile's code shapes. REQ-LOOK-19.
  static const double codeUnit = 6;

  /// The Matched_Count, 0 to 5. REQ-GUIDE-11.
  final int matched;

  @override
  Widget build(BuildContext context) {
    final codes = CodeTable().codes;
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (var i = 0; i < guideTarget.length; i++)
          _tile(guideTarget[i], codes[guideTarget[i]]!, i),
      ],
    );
  }

  Widget _tile(String letter, String code, int index) {
    final done = index < matched;
    final next = index == matched;
    final labelSuffix = done ? ', done' : (next ? ', next' : '');
    final ink = done ? SounderColors.onGhostLight : SounderColors.text;
    final Border? border = done
        ? null
        : next
        ? Border.all(color: SounderColors.pumpkin, width: 2)
        : Border.all(color: SounderColors.controlOutline, width: 1);

    final Widget status;
    if (done) {
      final style = SounderType.body(statusFontSize, FontWeight.w700, ink);
      status = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(tick, style: style),
          const SizedBox(width: 4),
          Text(doneText, style: style),
        ],
      );
    } else if (next) {
      status = Text(
        nextText,
        style: SounderType.body(
          statusFontSize,
          FontWeight.w700,
          SounderColors.pumpkin,
        ),
      );
    } else {
      status = Text(
        '',
        style: SounderType.body(statusFontSize, FontWeight.w700, ink),
      );
    }

    return Semantics(
      container: true,
      label: '$letter: ${codeWords(code)}$labelSuffix',
      excludeSemantics: true,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: done ? SounderColors.ghostLight : SounderColors.panel,
          border: border,
          borderRadius: const BorderRadius.all(Radius.circular(16)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              letter,
              style: SounderType.display(letterFontSize, FontWeight.w600, ink),
            ),
            const SizedBox(height: 6),
            MorseCode(code: code, unit: codeUnit, color: ink),
            const SizedBox(height: 6),
            status,
          ],
        ),
      ),
    );
  }
}
