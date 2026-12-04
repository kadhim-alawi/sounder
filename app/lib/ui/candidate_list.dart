import 'package:flutter/material.dart';

import 'sounder_button_style.dart';
import 'sounder_colors.dart';
import 'sounder_glow.dart';
import 'sounder_type.dart';

/// The Candidate_List: one Candidate_Button per Candidate, numbered 1 to 4
/// in list order. Each button is a Candidate card (`sounderCandidateStyle`:
/// Panel fill, radius 22, at least 80 high) showing a 52 px number circle
/// and the full Candidate text in Fraunces 600 at 32 logical pixels,
/// wrapping with no truncation (visual-identity V7), and has the semantic
/// label `n. text`. The first card has a 2 px Ghost-light border, a
/// Ghost-light number circle and the `SounderGlow.candidate` glow; the
/// others have a 1 px Panel-border edge and a Text-colour number circle.
/// Buttons have no splash, overlay or animation. The list starts
/// `SounderGlow.clearance` (32 px) below whatever is above it, so the glow
/// stays clear of text above (V14). The widget only reports which button
/// was activated; the Key_Screen decides what to speak. Lay it out with a
/// bounded width, as it stretches its buttons to fill it.
/// REQ-CHOICE-2, REQ-CHOICE-3, REQ-A11Y-3, REQ-A11Y-4, REQ-KEY-12,
/// REQ-LOOK-4, REQ-LOOK-13, REQ-LOOK-22, REQ-LOOKAMEND-13.
class CandidateList extends StatelessWidget {
  /// Creates the Candidate_List for [candidates]. REQ-CHOICE-2.
  const CandidateList({
    super.key,
    required this.candidates,
    required this.onChoose,
  });

  /// The Candidates to show, 0 to 4, in list order. REQ-CHOICE-1.
  final List<String> candidates;

  /// Called with the 1-based number of the activated Candidate_Button.
  /// REQ-CHOICE-3.
  final ValueChanged<int> onChoose;

  /// Diameter of the number circle in logical pixels. REQ-LOOK-22.
  static const double numberCircleSize = 52;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: SounderGlow.clearance),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < candidates.length; i++) ...[
            if (i > 0) const SizedBox(height: 16),
            _card(i),
          ],
        ],
      ),
    );
  }

  /// The Candidate card for list index [i]; the first one sits on a
  /// `SounderGlow.candidate` glow. REQ-LOOK-4, REQ-LOOK-22.
  Widget _card(int i) {
    final first = i == 0;
    final button = FilledButton(
      style: sounderCandidateStyle(first: first)
          .copyWith(alignment: Alignment.centerLeft),
      onPressed: () => onChoose(i + 1),
      child: Semantics(
        label: '${i + 1}. ${candidates[i]}',
        excludeSemantics: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            _NumberCircle(number: i + 1, first: first),
            const SizedBox(width: 16),
            Expanded(
              child: Text(
                candidates[i],
                softWrap: true,
                style: SounderType.display(
                  32,
                  FontWeight.w600,
                  SounderColors.text,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (!first) return button;
    return DecoratedBox(
      decoration: BoxDecoration(
        borderRadius: const BorderRadius.all(Radius.circular(22)),
        boxShadow: [SounderGlow.candidate.shadow],
      ),
      child: button,
    );
  }
}

/// The 52 px number circle of a Candidate card: Ghost-light fill with a
/// Text-on-ghost-light number for the first Candidate (V6), otherwise a
/// Text-colour fill with a 1 px Panel-border edge and the number in Night.
/// Inter 700 at 24. REQ-LOOK-22.
class _NumberCircle extends StatelessWidget {
  const _NumberCircle({required this.number, required this.first});

  final int number;
  final bool first;

  @override
  Widget build(BuildContext context) {
    return SizedBox.square(
      dimension: CandidateList.numberCircleSize,
      child: DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: first ? SounderColors.ghostLight : SounderColors.text,
          border: first
              ? null
              : Border.all(color: SounderColors.panelBorder, width: 1),
        ),
        child: Center(
          child: Text(
            '$number',
            style: SounderType.body(
              24,
              FontWeight.w700,
              first ? SounderColors.onGhostLight : SounderColors.night,
            ),
          ),
        ),
      ),
    );
  }
}
