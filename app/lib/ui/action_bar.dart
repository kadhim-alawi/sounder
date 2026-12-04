import 'package:flutter/material.dart';

import 'sounder_button_style.dart';
import 'sounder_glow.dart';

/// The Action_Bar: Speak first as a full-width primary button 68 logical
/// pixels high with the speak glow, then Expand, Undo and Clear in that
/// order. While the bar is at least [equalRowMinWidth] wide the three share
/// one row at equal widths with [gap] between them; below that they wrap at
/// their natural widths, so nothing overflows at narrow widths. Guide and
/// Letters live in the Header (REQ-LOOK-15).
///
/// Every button is a `FilledButton` with a Sounder style variant: no
/// splash, transparent overlay, zero elevation, no animation and at least
/// 64 by 64 logical pixels for Expand, Undo and Clear (key-screen D9,
/// visual-identity V1, V16). Expand is always present, so the layout does
/// not move. While Expand is not offered it is disabled, exposed as
/// disabled to assistive technology, and drawn at opacity 0.5 with the same
/// size, shape and position; only that disabled label is exempt from the
/// 7:1 contrast rule.
///
/// REQ-LOOK-12, REQ-LOOK-13, REQ-LOOK-14, REQ-LOOKAMEND-8,
/// REQ-LOOKAMEND-10, REQ-COMPOSE-3, REQ-COMPOSE-4, REQ-COMPOSE-5,
/// REQ-A11Y-1, REQ-A11Y-2, REQ-A11Y-4, REQ-KEY-12, REQ-TOKENS-2,
/// REQ-TOKENS-4, REQ-DISABLED-1, REQ-DISABLED-2, REQ-DISABLED-3.
class ActionBar extends StatelessWidget {
  /// Creates the action bar. REQ-COMPOSE-5, REQ-TOKENS-4, REQ-LOOK-12.
  const ActionBar({
    super.key,
    required this.onSpeak,
    required this.onUndo,
    required this.onClear,
    required this.onExpand,
    required this.expandEnabled,
  });

  /// Height of the Speak button in logical pixels. REQ-LOOK-12.
  static const double speakHeight = 68;

  /// Gap between buttons in logical pixels. REQ-LOOK-12.
  static const double gap = 12;

  /// Vertical gap between Speak and the Expand, Undo and Clear row, in
  /// logical pixels. Wider than [gap] so the transparent Expand label stays
  /// [SounderGlow.clearance] away from the Speak glow box. REQ-LOOK-4,
  /// REQ-LOOK-12.
  static const double speakRowGap = 20;

  /// Narrowest bar width at which Expand, Undo and Clear share one row at
  /// equal widths. REQ-LOOK-12.
  static const double equalRowMinWidth = 360;

  /// Called when Speak is activated (a Speak_Action). REQ-SPEAK-1.
  final VoidCallback onSpeak;

  /// Called when Undo is activated. REQ-COMPOSE-3.
  final VoidCallback onUndo;

  /// Called when Clear is activated. REQ-COMPOSE-4.
  final VoidCallback onClear;

  /// Called when Expand is activated (an Expand_Action), only while
  /// [expandEnabled] is true. REQ-TOKENS-4.
  final VoidCallback onExpand;

  /// Whether Expand is offered. When false the Expand button is disabled,
  /// drawn at opacity 0.5, and activating it does nothing. REQ-TOKENS-2,
  /// REQ-DISABLED-1, REQ-DISABLED-2, REQ-LOOKAMEND-10.
  final bool expandEnabled;

  @override
  Widget build(BuildContext context) {
    // The glow sits on a box behind the button with the button's stadium
    // shape, so it follows the pill outline. REQ-LOOK-4, REQ-LOOK-12.
    final speak = DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.all(Radius.circular(speakHeight / 2)),
        boxShadow: [SounderGlow.speak.shadow],
      ),
      child: SizedBox(
        height: speakHeight,
        child: FilledButton(
          style: sounderPrimaryStyle(),
          onPressed: onSpeak,
          child: const Text('Speak'),
        ),
      ),
    );

    // Opacity fades background, border and label together and keeps the
    // size and position; onPressed: null exposes the button as disabled.
    // REQ-DISABLED-1, REQ-DISABLED-2, REQ-LOOKAMEND-10.
    final expand = Opacity(
      opacity: expandEnabled ? 1.0 : 0.5,
      child: FilledButton(
        style: sounderOutlineStyle(),
        onPressed: expandEnabled ? onExpand : null,
        child: const Text('Expand'),
      ),
    );
    final secondary = sounderSecondaryStyle();
    final undo = FilledButton(
      style: secondary,
      onPressed: onUndo,
      child: const Text('Undo'),
    );
    final clear = FilledButton(
      style: secondary,
      onPressed: onClear,
      child: const Text('Clear'),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        speak,
        const SizedBox(height: speakRowGap),
        LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxWidth >= equalRowMinWidth) {
              return Row(
                children: [
                  Expanded(child: expand),
                  const SizedBox(width: gap),
                  Expanded(child: undo),
                  const SizedBox(width: gap),
                  Expanded(child: clear),
                ],
              );
            }
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [expand, undo, clear],
            );
          },
        ),
      ],
    );
  }
}
