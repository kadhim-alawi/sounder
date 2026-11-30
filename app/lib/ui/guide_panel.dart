import 'package:flutter/material.dart';

import '../compose/guide_step.dart';
import 'sounder_button_style.dart';
import 'sounder_colors.dart';
import 'target_row.dart';

/// The Guide_Panel: an inline bordered panel (no route, no modal barrier)
/// with the same three rows in every step (G3): the Guide_Line for [step]
/// at 24 px, the [TargetRow] for [matched], and the Guide_Control, which is
/// `Close` in step 5 and `Skip guide` otherwise. The Guide_Line is a live
/// region, so a screen reader announces it when its text changes. It never
/// changes or closes by itself; only [onClose] closes it.
/// REQ-GUIDE-7, REQ-GUIDE-10, REQ-GUIDE-11, REQ-GUIDE-13, REQ-GUIDE-16,
/// REQ-GUIDE-17, REQ-GUIDE-19, REQ-A11Y-3.
class GuidePanel extends StatelessWidget {
  /// Creates the Guide_Panel. REQ-GUIDE-10.
  const GuidePanel({
    super.key,
    required this.step,
    required this.matched,
    required this.onClose,
  });

  /// The Guide_Line font size in logical pixels (at least 24).
  /// REQ-GUIDE-16.
  static const double lineFontSize = 24;

  /// The current Guide_Step, from `guideStep`. REQ-GUIDE-10, REQ-GUIDE-13.
  final GuideStep step;

  /// The Matched_Count, 0 to 5, from `matchedCount`. REQ-GUIDE-11.
  final int matched;

  /// Called when Skip guide or Close is activated. REQ-GUIDE-3.
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final isLast = step == const GuideStepNumber(5);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SounderColors.screenBackground,
        border: Border.all(color: SounderColors.text, width: 1),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Semantics(
            liveRegion: true,
            child: Text(
              guideLineText(step),
              softWrap: true,
              style: const TextStyle(
                color: SounderColors.text,
                fontSize: lineFontSize,
              ),
            ),
          ),
          const SizedBox(height: 16),
          TargetRow(matched: matched),
          const SizedBox(height: 16),
          FilledButton(
            style: sounderButtonStyle(),
            onPressed: onClose,
            child: Text(isLast ? 'Close' : 'Skip guide'),
          ),
        ],
      ),
    );
  }
}
