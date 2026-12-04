/// Widget tests for the Ghost_Mark in the Guide_Panel (visual-identity
/// Property 11, widget part: Ghost face). The function part is in
/// `guide_step_test.dart`.
///
/// The hint words below are synthetic test data, not user input.
///
/// **Validates: Requirements REQ-LOOK-20, REQ-LOOK-21, REQ-LOOKTEST-8**
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sounder/compose/guide_step.dart';
import 'package:sounder/ui/ghost_mark.dart';
import 'package:sounder/ui/guide_panel.dart';

/// Steps 1 to 5 and Guide_Hints for a few words, including the Placeholder.
const List<GuideStep> _steps = [
  GuideStepNumber(1),
  GuideStepNumber(2),
  GuideStepNumber(3),
  GuideStepNumber(4),
  GuideStepNumber(5),
  GuideHint('X'),
  GuideHint('IW'),
  GuideHint('\u2022'),
];

Future<void> _pump(WidgetTester tester, GuideStep step) => tester.pumpWidget(
  MaterialApp(
    home: Scaffold(
      body: SizedBox(
        width: 600,
        child: GuidePanel(step: step, matched: 0, onClose: () {}),
      ),
    ),
  ),
);

void main() {
  testWidgets(
    'REQ-LOOK-20, REQ-LOOKTEST-8: the GuidePanel passes ghostMoodFor(step) '
    'to its GhostMark for every step and a hint',
    (tester) async {
      for (final step in _steps) {
        await _pump(tester, step);
        final marks = tester.widgetList<GhostMark>(find.byType(GhostMark));
        expect(marks, hasLength(1), reason: '$step');
        final mark = marks.single;
        expect(mark.mood, ghostMoodFor(step), reason: '$step');
        final painter =
            tester
                    .widget<CustomPaint>(
                      find.descendant(
                        of: find.byType(GhostMark),
                        matching: find.byType(CustomPaint),
                      ),
                    )
                    .painter!
                as GhostPainter;
        expect(painter.mood, ghostMoodFor(step), reason: '$step');
      }
    },
  );

  testWidgets(
    'REQ-LOOK-21, REQ-LOOKTEST-8: the GhostMark in the GuidePanel has no '
    'semantics node',
    (tester) async {
      final handle = tester.ensureSemantics();
      for (final step in _steps) {
        await _pump(tester, step);
        final paint = find.descendant(
          of: find.byType(GhostMark),
          matching: find.byType(CustomPaint),
        );
        final exclude = find.descendant(
          of: find.byType(GhostMark),
          matching: find.byWidgetPredicate(
            (w) => w is ExcludeSemantics && w.excluding,
          ),
        );
        expect(exclude, findsOneWidget, reason: '$step');
        expect(
          find.descendant(of: exclude, matching: find.byType(CustomPaint)),
          findsOneWidget,
          reason: '$step',
        );
        expect(
          tester.renderObject(paint).debugSemantics,
          isNull,
          reason: '$step',
        );
      }
      handle.dispose();
    },
  );
}
