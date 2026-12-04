import 'package:flutter/material.dart';

import '../input/keyboard_adapter.dart';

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
    this.chosen,
  });

  /// The 1-based number of the Chosen_Candidate, or null when none is
  /// chosen. REQ-LOOK-40.
  final int? chosen;

  /// The tag on the Chosen_Candidate. REQ-LOOK-40.
  static const String spokenTag = '\u2713 SPOKEN';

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
      // Its own focus traversal group in list order, so Tab visits 1, 2, 3
      // and 4 before leaving the list (V28). REQ-LOOK-41.
      child: FocusTraversalGroup(
        policy: OrderedTraversalPolicy(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (var i = 0; i < candidates.length; i++) ...[
              if (i > 0) const SizedBox(height: 16),
              FocusTraversalOrder(
                order: NumericFocusOrder(i.toDouble()),
                child: _enterChooses(i, _card(i)),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// While the card for list index [i] has keyboard focus, a non-repeat
  /// Enter key-down chooses it instead of speaking the typed text (V28).
  /// The handler sits above the button's own focus node, so it sees the
  /// event before the Key_Screen root; every other key, Space included, is
  /// left to the root. REQ-LOOK-41, REQ-CHOICE-3.
  Widget _enterChooses(int i, Widget card) => Focus(
    canRequestFocus: false,
    skipTraversal: true,
    onKeyEvent: (node, event) {
      if (keyActionFor(event) != KeyAction.speak) {
        return KeyEventResult.ignored;
      }
      onChoose(i + 1);
      return KeyEventResult.handled;
    },
    child: card,
  );

  /// The Candidate card for list index [i]; the first one sits on a
  /// `SounderGlow.candidate` glow. The Chosen_Candidate has a Ghost_Tint
  /// fill, a 3 px Ghost-light border, the [spokenTag] and the selected
  /// semantic state (V27). REQ-LOOK-4, REQ-LOOK-22, REQ-LOOK-40.
  Widget _card(int i) {
    final first = i == 0;
    final isChosen = chosen == i + 1;
    final button = FilledButton(
      style: sounderCandidateStyle(
        first: first,
        chosen: isChosen,
      ).copyWith(alignment: Alignment.centerLeft),
      onPressed: () => onChoose(i + 1),
      child: Semantics(
        label: '${i + 1}. ${candidates[i]}',
        selected: isChosen,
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
            if (isChosen) ...[const SizedBox(width: 12), const _SpokenTag()],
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

/// The `✓ SPOKEN` tag of the Chosen_Candidate: Text-on-ghost-light in
/// Inter 700 at 16 on a Ghost-light pill. Excluded from semantics with the
/// rest of the card content; the card reports the state as selected.
/// REQ-LOOK-40.
class _SpokenTag extends StatelessWidget {
  const _SpokenTag();

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        color: SounderColors.ghostLight,
        borderRadius: BorderRadius.all(Radius.circular(14)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        child: Text(
          CandidateList.spokenTag,
          maxLines: 1,
          softWrap: false,
          style: SounderType.body(
            16,
            FontWeight.w700,
            SounderColors.onGhostLight,
          ).copyWith(letterSpacing: 1),
        ),
      ),
    );
  }
}
