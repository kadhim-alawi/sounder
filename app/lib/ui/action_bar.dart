import 'package:flutter/material.dart';

import 'sounder_button_style.dart';

/// The Speak, Undo, Clear, Expand, Guide and Letters buttons in a `Wrap`, so
/// they move onto a new line instead of overflowing at narrow widths. Each
/// is at least 64 by 64 logical pixels and labelled with its action, with no
/// splash, overlay or animation (design D9). Expand is always present, so
/// the layout does not move. While Expand is not offered it is disabled,
/// exposed as disabled to assistive technology, and drawn at opacity 0.5
/// with the same size, shape and position. Only that disabled Expand button
/// is exempt from the 7:1 contrast rule. REQ-COMPOSE-3, REQ-COMPOSE-4,
/// REQ-COMPOSE-5, REQ-A11Y-1, REQ-A11Y-2, REQ-A11Y-4, REQ-KEY-12,
/// REQ-TOKENS-2, REQ-TOKENS-4, REQ-DISABLED-1, REQ-DISABLED-2,
/// REQ-DISABLED-3, REQ-GUIDE-15, REQ-GUIDE-17.
class ActionBar extends StatelessWidget {
  /// Creates the action bar. REQ-COMPOSE-5, REQ-TOKENS-4, REQ-GUIDE-15.
  const ActionBar({
    super.key,
    required this.onSpeak,
    required this.onUndo,
    required this.onClear,
    required this.onExpand,
    required this.expandEnabled,
    required this.onGuide,
    required this.onLetters,
  });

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
  /// REQ-DISABLED-1, REQ-DISABLED-2.
  final bool expandEnabled;

  /// Called when the Guide button is activated. REQ-GUIDE-6, REQ-GUIDE-15,
  /// REQ-GUIDE-17.
  final VoidCallback onGuide;

  /// Called when the Letters button is activated. REQ-LETTERS-1,
  /// REQ-GUIDE-15, REQ-GUIDE-17.
  final VoidCallback onLetters;

  @override
  Widget build(BuildContext context) {
    final style = sounderButtonStyle();
    return Wrap(
      spacing: 16,
      runSpacing: 16,
      children: [
        FilledButton(
          style: style,
          onPressed: onSpeak,
          child: const Text('Speak'),
        ),
        FilledButton(
          style: style,
          onPressed: onUndo,
          child: const Text('Undo'),
        ),
        FilledButton(
          style: style,
          onPressed: onClear,
          child: const Text('Clear'),
        ),
        // Opacity fades background, border and label together and keeps the
        // size and position; onPressed: null exposes the button as disabled.
        // REQ-DISABLED-1, REQ-DISABLED-2.
        Opacity(
          opacity: expandEnabled ? 1.0 : 0.5,
          child: FilledButton(
            style: style,
            onPressed: expandEnabled ? onExpand : null,
            child: const Text('Expand'),
          ),
        ),
        FilledButton(
          style: style,
          onPressed: onGuide,
          child: const Text('Guide'),
        ),
        FilledButton(
          style: style,
          onPressed: onLetters,
          child: const Text('Letters'),
        ),
      ],
    );
  }
}
