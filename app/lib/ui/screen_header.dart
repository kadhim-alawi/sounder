import 'package:flutter/material.dart';

import 'ghost_mark.dart';
import 'sounder_button_style.dart';
import 'sounder_colors.dart';
import 'sounder_type.dart';

/// The Header: a neutral [GhostMark] 34 logical pixels high (excluded from
/// semantics) and the title `Sounder` in Fraunces 700 at 30 in Text on
/// Night with header semantics on the left, and the `Guide` and `Letters`
/// link buttons on the right. Everything sits in a
/// `Wrap(alignment: WrapAlignment.spaceBetween)` so the buttons move onto a
/// second line at 320 px instead of overflowing. REQ-LOOK-13, REQ-LOOK-15,
/// REQ-LOOKAMEND-8.
class ScreenHeader extends StatelessWidget {
  /// A header whose buttons call [onGuide] and [onLetters]. REQ-LOOK-15.
  const ScreenHeader({
    super.key,
    required this.onGuide,
    required this.onLetters,
  });

  /// Opens the Guide_Panel. REQ-GUIDE-6.
  final VoidCallback onGuide;

  /// Opens or closes the Letters_Panel. REQ-LETTERS-1.
  final VoidCallback onLetters;

  @override
  Widget build(BuildContext context) {
    // Link style: transparent, underlined Inter 600 at 22, at least 48 by 48.
    // REQ-LOOK-13, REQ-GUIDE-17, REQ-LOOKAMEND-8.
    final linkStyle = sounderLinkStyle(onBubble: false);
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
            FilledButton(
              onPressed: onGuide,
              style: linkStyle,
              child: const Text('Guide'),
            ),
            FilledButton(
              onPressed: onLetters,
              style: linkStyle,
              child: const Text('Letters'),
            ),
          ],
        ),
      ],
    );
  }
}
