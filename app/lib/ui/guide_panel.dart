import 'package:flutter/material.dart';

import '../compose/guide_emphasis.dart';
import '../compose/guide_step.dart';
import 'ghost_mark.dart';
import 'sounder_button_style.dart';
import 'sounder_colors.dart';
import 'sounder_type.dart';
import 'target_row.dart';

/// The Guide_Panel: inline (no route, no modal barrier), with the same rows
/// in every step (G3). The first row is the [GhostMark] in the mood
/// [ghostMoodFor] gives for [step], with a glow, beside the Speech_Bubble.
/// The bubble holds the `STEP n OF 5` label, the Guide_Control (`Close` in
/// step 5, `Skip guide` otherwise) and the Guide_Line for [step] at 24 px.
/// The second row is the [TargetRow] for [matched]. The Guide_Line is a live
/// region, so a screen reader announces it when its text changes. Its key
/// actions are bold (`guideLineParts`, V24, REQ-LOOK-36). It never
/// changes or closes by itself; only [onClose] closes it.
/// REQ-GUIDE-7, REQ-GUIDE-10, REQ-GUIDE-11, REQ-GUIDE-13, REQ-GUIDE-16,
/// REQ-GUIDE-17, REQ-GUIDE-19, REQ-A11Y-3, REQ-LOOK-14, REQ-LOOK-18,
/// REQ-LOOK-20, REQ-LOOKAMEND-7.
class GuidePanel extends StatelessWidget {
  /// Creates the Guide_Panel. REQ-GUIDE-10.
  const GuidePanel({
    super.key,
    required this.step,
    required this.matched,
    required this.onClose,
    this.ghostSize = 72,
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

  /// Side of the guide's Ghost_Mark in logical pixels: 72, or 48 on narrow
  /// screens (`ScreenMetrics.guideGhostSize`). REQ-LOOK-20.
  final double ghostSize;

  @override
  Widget build(BuildContext context) {
    final isLast = step == const GuideStepNumber(5);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            GhostMark(size: ghostSize, mood: ghostMoodFor(step), glow: true),
            const SizedBox(width: 12),
            Expanded(child: _speechBubble(isLast)),
          ],
        ),
        const SizedBox(height: 16),
        TargetRow(matched: matched),
      ],
    );
  }

  /// The Speech_Bubble: Bubble fill, radius 22 with a 6 px lower-left
  /// corner, padding 20. REQ-LOOK-14, REQ-LOOK-18, REQ-LOOKAMEND-7.
  Widget _speechBubble(bool isLast) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: SounderColors.bubble,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(22),
          topRight: Radius.circular(22),
          bottomRight: Radius.circular(22),
          bottomLeft: Radius.circular(6),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          // Stretch gives the Wrap the bubble's full width, so spaceBetween
          // puts the label left and the Guide_Control right.
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 8,
              children: [
                Text(
                  'STEP ${guideStepLabel(step)} OF 5',
                  style: SounderType.body(
                    16,
                    FontWeight.w700,
                    SounderColors.bubbleLabel,
                  ).copyWith(letterSpacing: 1.2),
                ),
                FilledButton(
                  style: sounderLinkStyle(onBubble: true),
                  onPressed: onClose,
                  child: Text(isLast ? 'Close' : 'Skip guide'),
                ),
              ],
            ),
            const SizedBox(height: 8),
            // Key actions in bold (V24); the plain text and the semantic
            // label stay guideLineText(step). REQ-LOOK-36.
            Semantics(
              liveRegion: true,
              child: Text.rich(
                TextSpan(
                  children: [
                    for (final part in guideLineParts(step))
                      TextSpan(
                        text: part.text,
                        style: part.bold
                            ? const TextStyle(fontWeight: FontWeight.w700)
                            : null,
                      ),
                  ],
                ),
                softWrap: true,
                style: SounderType.body(
                  lineFontSize,
                  FontWeight.w500,
                  SounderColors.bubbleText,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
