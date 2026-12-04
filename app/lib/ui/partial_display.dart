import 'package:flutter/widgets.dart';

import '../compose/code_glyphs.dart';
import 'morse_shape_painter.dart';
import 'sounder_colors.dart';

/// Shows the Partial_Sequence as Morse_Shapes inside the Morse_Key: a dot
/// (filled circle of diameter [unit]) for each `.` and a dash (pill
/// `3 × unit` by [unit]) for each `-`, in keyed order. The shapes wrap into
/// rows of at most 8 units (`wrapRows(code, 8)`), 1 unit apart, and scale
/// down to fit `0.7 × diameter` by `0.4 × diameter`, so nothing is cut off.
/// An empty Partial_Sequence draws the hint `.-` at 40 % opacity.
///
/// Shape colour: Text while released, Text-on-ghost-light while pressed.
/// Holds no `Text`. Semantics: label "Current letter" with the code as
/// words (`dot dash`) for its value, or label "Current letter is empty".
/// REQ-KEY-9, REQ-KEY-10, REQ-A11Y-1, REQ-A11Y-5, REQ-LOOK-9, REQ-LOOK-27,
/// REQ-LOOKAMEND-2, REQ-LOOKAMEND-5, REQ-LOOKAMEND-6.
class PartialDisplay extends StatelessWidget {
  /// Creates the Partial_Sequence display. REQ-KEY-10, REQ-LOOK-9.
  const PartialDisplay({
    super.key,
    required this.partialSequence,
    this.isPressed = false,
    this.diameter = 340,
  });

  /// The code drawn when the Partial_Sequence is empty. REQ-LOOKAMEND-2.
  static const String emptyHint = '.-';

  /// Opacity of the empty hint. REQ-LOOKAMEND-2.
  static const double emptyHintOpacity = 0.4;

  /// The Live_Decoder Partial_Sequence as `.` and `-`. REQ-KEY-10.
  final String partialSequence;

  /// Whether the key is pressed; selects the shape colour. REQ-LOOK-27,
  /// REQ-A11Y-5.
  final bool isPressed;

  /// The Morse_Key diameter in logical pixels. REQ-LOOKAMEND-5.
  final double diameter;

  /// Dot diameter for a key of [diameter]: `diameter / 12`. REQ-LOOK-9,
  /// REQ-LOOKAMEND-6.
  static double unitFor(double diameter) => diameter / 12;

  /// Dot diameter for this key size: `diameter / 12`. REQ-LOOK-9.
  double get unit => unitFor(diameter);

  @override
  Widget build(BuildContext context) {
    final empty = partialSequence.isEmpty;
    final base = isPressed ? SounderColors.onGhostLight : SounderColors.text;
    final color = empty ? base.withValues(alpha: emptyHintOpacity) : base;
    final maxWidth = 0.7 * diameter;
    return Semantics(
      container: true,
      label: empty ? 'Current letter is empty' : 'Current letter',
      value: empty ? null : codeWords(partialSequence),
      excludeSemantics: true,
      child: Align(
        alignment: const Alignment(0, -0.2),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: maxWidth,
            maxHeight: 0.4 * diameter,
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            // maxWidth / unit = 8.4, so MorseCode wraps at 8 units, which is
            // `wrapRows(code, 8)` at every diameter. REQ-LOOK-9.
            child: MorseCode(
              code: empty ? emptyHint : partialSequence,
              unit: unit,
              color: color,
              maxWidth: maxWidth,
            ),
          ),
        ),
      ),
    );
  }
}
