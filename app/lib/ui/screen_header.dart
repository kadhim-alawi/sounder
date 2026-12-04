import 'package:flutter/material.dart';

import 'ghost_mark.dart';
import 'sounder_button_style.dart';
import 'sounder_colors.dart';
import 'sounder_type.dart';

/// The Header: a neutral [GhostMark] 34 logical pixels high (excluded from
/// semantics) and the title `Sounder` in Fraunces 700 at 30 in Text on
/// Night with header semantics on the left, and the `Guide` and `Letters`
/// Header_Toggles on the right. Everything sits in a
/// `Wrap(alignment: WrapAlignment.spaceBetween)` so the toggles move onto a
/// second line at 320 px instead of overflowing.
///
/// Each Header_Toggle (V22) shows its state: ON has a Ghost-light border, a
/// Ghost_Tint fill, a filled Ghost-light dot and the text `ON`; OFF has a
/// Control-outline border, a hollow dot and the text `OFF`. Its semantics
/// are one button node labelled `Guide` or `Letters` with a toggled state
/// ([guideOn], [lettersOn]); the dot and the ON/OFF text are excluded, so
/// a screen reader reads the label and the state once. Pressing a toggle
/// calls [onGuide] or [onLetters]; the Key_Screen passes a close action for
/// Guide while it is ON, so it closes the guide like Skip guide (V30).
/// REQ-LOOK-13, REQ-LOOK-15, REQ-LOOK-28, REQ-LOOK-35, REQ-LOOKAMEND-8.
class ScreenHeader extends StatelessWidget {
  /// A header whose toggles call [onGuide] and [onLetters] and show
  /// [guideOn] and [lettersOn]. REQ-LOOK-15, REQ-LOOK-35.
  const ScreenHeader({
    super.key,
    required this.onGuide,
    required this.onLetters,
    this.guideOn = false,
    this.lettersOn = false,
  });

  /// Opens the Guide_Panel while OFF, closes it while ON (V30).
  /// REQ-GUIDE-6, REQ-GUIDE-3.
  final VoidCallback onGuide;

  /// Opens or closes the Letters_Panel. REQ-LETTERS-1.
  final VoidCallback onLetters;

  /// Whether the Guide_Panel is shown. REQ-LOOK-35.
  final bool guideOn;

  /// Whether the Letters_Panel is shown. REQ-LOOK-35.
  final bool lettersOn;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 16,
      runSpacing: 8,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const GhostMark(size: 34, mood: GhostMood.neutral),
            const SizedBox(width: 12),
            Semantics(
              header: true,
              child: Text(
                'Sounder',
                style: SounderType.display(
                  30,
                  FontWeight.w700,
                  SounderColors.text,
                ),
              ),
            ),
          ],
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            HeaderToggle(label: 'Guide', on: guideOn, onPressed: onGuide),
            HeaderToggle(label: 'Letters', on: lettersOn, onPressed: onLetters),
          ],
        ),
      ],
    );
  }
}

/// One Header_Toggle: a `FilledButton` in `sounderToggleStyle(on: on)`
/// holding the state dot, the one-line [label] and the `ON` or `OFF` text,
/// with toggled semantics. REQ-LOOK-28, REQ-LOOK-35.
class HeaderToggle extends StatelessWidget {
  /// Creates the toggle labelled [label] in state [on]. REQ-LOOK-35.
  const HeaderToggle({
    super.key,
    required this.label,
    required this.on,
    required this.onPressed,
  });

  /// The visible state word while ON. REQ-LOOK-35.
  static const String onText = 'ON';

  /// The visible state word while OFF. REQ-LOOK-35.
  static const String offText = 'OFF';

  /// Diameter of the state dot in logical pixels. REQ-LOOK-35.
  static const double dotSize = 12;

  /// `Guide` or `Letters`; also the semantic label. REQ-LOOK-35.
  final String label;

  /// Whether the toggle is ON. REQ-LOOK-35.
  final bool on;

  /// Called when the toggle is activated. REQ-GUIDE-6, REQ-LETTERS-1.
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return FilledButton(
      onPressed: onPressed,
      style: sounderToggleStyle(on: on),
      // Merges into the button's own node: label, button and toggled.
      child: Semantics(
        toggled: on,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            ExcludeSemantics(
              child: SizedBox.square(
                dimension: dotSize,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: on ? SounderColors.ghostLight : null,
                    border: on
                        ? null
                        : Border.all(
                            color: SounderColors.controlOutline,
                            width: 2,
                          ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Text(label, maxLines: 1, softWrap: false),
            const SizedBox(width: 8),
            ExcludeSemantics(
              child: Text(
                on ? onText : offText,
                maxLines: 1,
                softWrap: false,
                style: SounderType.body(
                  16,
                  FontWeight.w700,
                  SounderColors.text,
                ).copyWith(letterSpacing: 1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
