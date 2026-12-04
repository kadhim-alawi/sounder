/// Widget tests for the Focus_Ring (visual-identity V5): every focusable
/// control on the Key_Screen draws a 3 px ring outside its shape while it
/// has keyboard focus, in Bubble text inside the Speech_Bubble and in
/// Ghost-light everywhere else.
///
/// Each test pumps the real widget that puts the control on screen, then
/// checks the control twice: the pumped `FilledButton`'s own style resolved
/// with `{WidgetState.focused}`, and the button's `Material` shape after the
/// button is actually given focus.
///
/// The sentences and candidates below are synthetic test data, not user
/// input.
///
/// **Validates: Requirements REQ-LOOK-14, REQ-LOOKTEST-8**
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:morse_core/morse_core.dart';
import 'package:sounder/compose/guide_step.dart';
import 'package:sounder/speech/fallback_view.dart';
import 'package:sounder/ui/action_bar.dart';
import 'package:sounder/ui/candidate_list.dart';
import 'package:sounder/ui/expansion_notice.dart';
import 'package:sounder/ui/guide_panel.dart';
import 'package:sounder/ui/screen_header.dart';
import 'package:sounder/ui/sounder_colors.dart';

Finder _button(String label) => find.widgetWithText(FilledButton, label);

/// Pumps [child] in a 600 px wide body on Night.
Future<void> _pump(WidgetTester tester, Widget child) => tester.pumpWidget(
  MaterialApp(
    home: Scaffold(
      backgroundColor: SounderColors.night,
      body: SingleChildScrollView(child: SizedBox(width: 600, child: child)),
    ),
  ),
);

/// Whether the button found by [button] sits inside the Speech_Bubble (a
/// box filled with `SounderColors.bubble`). REQ-LOOK-14.
bool _insideBubble(WidgetTester tester, Finder button) => find
    .ancestor(
      of: button,
      matching: find.byWidgetPredicate(
        (w) =>
            w is DecoratedBox &&
            w.decoration is BoxDecoration &&
            (w.decoration as BoxDecoration).color == SounderColors.bubble,
      ),
    )
    .evaluate()
    .isNotEmpty;

/// Checks the Focus_Ring of the button labelled [label]: inside the
/// Speech_Bubble exactly when [onBubble]; focused `side` is 3 px,
/// `BorderSide.strokeAlignOutside`, in Bubble text when [onBubble] and
/// Ghost-light otherwise; the unfocused side is not the ring; the Material
/// is drawn without the ring before focus and with it after the button
/// takes focus. REQ-LOOK-14.
Future<void> _expectRing(
  WidgetTester tester,
  String label, {
  bool onBubble = false,
}) async {
  final button = _button(label);
  expect(button, findsOneWidget, reason: label);
  expect(_insideBubble(tester, button), onBubble, reason: label);

  final ring = BorderSide(
    color: onBubble ? SounderColors.bubbleText : SounderColors.ghostLight,
    width: 3,
    strokeAlign: BorderSide.strokeAlignOutside,
  );

  // The pumped button's own style.
  final style = tester.widget<FilledButton>(button).style;
  expect(style, isNotNull, reason: label);
  final side = style!.side;
  expect(side, isNotNull, reason: label);
  final focused = side!.resolve({WidgetState.focused})!;
  expect(focused.width, 3, reason: label);
  expect(focused.strokeAlign, BorderSide.strokeAlignOutside, reason: label);
  expect(focused.color, ring.color, reason: label);
  expect(focused.style, BorderStyle.solid, reason: label);
  expect(side.resolve(<WidgetState>{}), isNot(ring), reason: label);

  // The button actually focused: its Material shape carries the ring.
  final material = find
      .descendant(of: button, matching: find.byType(Material))
      .first;
  final rest = tester.widget<Material>(material).shape! as OutlinedBorder;
  expect(rest.side, isNot(ring), reason: '$label before focus');
  Focus.of(
    tester.element(find.descendant(of: button, matching: find.text(label))),
  ).requestFocus();
  // When focus moves from another button, the new button's focused state
  // reaches its Material one frame later, so pump two frames.
  await tester.pump();
  await tester.pump();
  expect(
    Focus.of(
      tester.element(find.descendant(of: button, matching: find.text(label))),
    ).hasPrimaryFocus,
    isTrue,
    reason: label,
  );
  final shape = tester.widget<Material>(material).shape! as OutlinedBorder;
  expect(shape.side, ring, reason: '$label focused');
}

void main() {
  testWidgets(
    'REQ-LOOK-14, REQ-LOOKTEST-8: the header Guide and Letters buttons have '
    'a 3 px Ghost-light ring outside while focused',
    (tester) async {
      await _pump(tester, ScreenHeader(onGuide: () {}, onLetters: () {}));
      await _expectRing(tester, 'Guide');
      await _expectRing(tester, 'Letters');
    },
  );

  testWidgets(
    'REQ-LOOK-14, REQ-LOOKTEST-8: Speak, Expand, Undo and Clear have a 3 px '
    'Ghost-light ring outside while focused',
    (tester) async {
      await _pump(
        tester,
        ActionBar(
          onSpeak: () {},
          onUndo: () {},
          onClear: () {},
          onExpand: () {},
          expandEnabled: true,
        ),
      );
      for (final label in ['Speak', 'Expand', 'Undo', 'Clear']) {
        await _expectRing(tester, label);
      }
    },
  );

  testWidgets(
    'REQ-LOOK-14, REQ-LOOKTEST-8: Skip guide and Close in the Speech_Bubble '
    'have a 3 px Bubble-text ring outside while focused',
    (tester) async {
      await _pump(
        tester,
        GuidePanel(step: const GuideStepNumber(1), matched: 0, onClose: () {}),
      );
      await _expectRing(tester, 'Skip guide', onBubble: true);

      // Step 5 reuses the same button element, which would keep its focus;
      // clear it so Close starts unfocused.
      FocusManager.instance.primaryFocus?.unfocus();
      await tester.pump();
      await tester.pump();

      await _pump(
        tester,
        GuidePanel(step: const GuideStepNumber(5), matched: 5, onClose: () {}),
      );
      await _expectRing(tester, 'Close', onBubble: true);
    },
  );

  testWidgets(
    'REQ-LOOK-14, REQ-LOOKTEST-8: every Candidate has a 3 px Ghost-light '
    'ring outside while focused',
    (tester) async {
      const candidates = [
        'I want some water please',
        'I wish someone would phone',
        'It was so warm, perfect',
        'I will stay with Paul',
      ];
      await _pump(
        tester,
        CandidateList(candidates: candidates, onChoose: (_) {}),
      );
      for (final candidate in candidates) {
        await _expectRing(tester, candidate);
      }
    },
  );

  testWidgets(
    'REQ-LOOK-14, REQ-LOOKTEST-8: Send and Cancel have a 3 px Ghost-light '
    'ring outside while focused',
    (tester) async {
      await _pump(tester, ExpansionNotice(onSend: () {}, onCancel: () {}));
      await _expectRing(tester, 'Send');
      await _expectRing(tester, 'Cancel');
    },
  );

  testWidgets('REQ-LOOK-14, REQ-LOOKTEST-8: the Fallback_View Close has a 3 px '
      'Ghost-light ring outside while focused', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: FallbackView(sentence: const <DecodedItem>[], onClose: () {}),
      ),
    );
    await _expectRing(tester, 'Close');
  });
}
