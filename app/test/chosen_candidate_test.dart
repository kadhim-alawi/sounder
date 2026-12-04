// Tests for the Chosen_Candidate mark (visual-identity V27, item 9 of the
// browser UI fixes) and keyboard use of the Candidate_List (V28, item 10):
// its own focus traversal group in list order, Enter on a focused
// Candidate speaks that Candidate, Enter elsewhere speaks the typed text,
// and Space stays the Morse key. The harness and mocks come from
// layout_test.dart; the candidates are synthetic mock replies (test only);
// nothing is stored, sent or spoken. No pumpAndSettle (REQ-LOOKTEST-9).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sounder/ui/candidate_list.dart';
import 'package:sounder/ui/sounder_colors.dart';

import 'layout_test.dart' show LayoutHarness, etCandidates, pumpLayoutScreen;

/// The widths named for the layout checks.
const List<double> chosenWidths = [320, 1024, 1920];

Finder _card(String text) => find.descendant(
  of: find.byType(CandidateList),
  matching: find.widgetWithText(FilledButton, text),
);

/// Keys `E T`, sends Expand and shows the four [etCandidates].
Future<void> showCandidates(LayoutHarness h, {int reply = 0}) async {
  await h.pressKey(LogicalKeyboardKey.arrowDown);
  h.client.reply(reply, etCandidates);
  await h.frame();
  expect(h.state.candidates, etCandidates);
}

/// Checks that exactly the card numbered [chosen] (1-based, or null for
/// none) has the chosen look, tag and selected semantics.
void expectChosen(WidgetTester tester, int? chosen) {
  for (var i = 0; i < etCandidates.length; i++) {
    final text = etCandidates[i];
    final isChosen = chosen == i + 1;
    final card = _card(text);
    final material = tester.widget<Material>(
      find.descendant(of: card, matching: find.byType(Material)),
    );
    final side = (material.shape! as OutlinedBorder).side;
    final reason = 'card ${i + 1}';
    if (isChosen) {
      expect(side.width, 3, reason: reason);
      expect(side.color, SounderColors.ghostLight, reason: reason);
      expect(material.color, SounderColors.ghostTint, reason: reason);
    } else {
      expect(side.width, lessThanOrEqualTo(2), reason: reason);
      expect(material.color, SounderColors.panel, reason: reason);
    }
    expect(
      find.descendant(of: card, matching: find.text(CandidateList.spokenTag)),
      isChosen ? findsOneWidget : findsNothing,
      reason: reason,
    );
    expect(
      tester.getSemantics(card),
      isSemantics(
        label: '${i + 1}. $text',
        isButton: true,
        isSelected: isChosen,
      ),
      reason: reason,
    );
  }
}

/// The 1-based number of the Candidate whose button has primary focus, or
/// null when focus is outside the Candidate_List.
int? focusedCandidate(WidgetTester tester) {
  for (var i = 0; i < etCandidates.length; i++) {
    final label = find.descendant(
      of: _card(etCandidates[i]),
      matching: find.text(etCandidates[i]),
    );
    if (Focus.of(tester.element(label)).hasPrimaryFocus) return i + 1;
  }
  return null;
}

/// Gives keyboard focus to the Candidate numbered [n] (1-based).
Future<void> focusCandidate(LayoutHarness h, int n) async {
  final label = find.descendant(
    of: _card(etCandidates[n - 1]),
    matching: find.text(etCandidates[n - 1]),
  );
  Focus.of(h.tester.element(label)).requestFocus();
  await h.frame();
  await h.frame();
  expect(focusedCandidate(h.tester), n);
}

void main() {
  group('chosen mark', () {
    testWidgets(
      'REQ-LOOK-40, REQ-CHOICE-3, REQ-LOOKTEST-15: clicking a Candidate '
      'marks it chosen (3 px Ghost-light border, Ghost_Tint fill, ✓ SPOKEN, '
      'selected) and only it',
      (tester) async {
        final semantics = tester.ensureSemantics();
        final h = await pumpLayoutScreen(tester, width: 1024);
        await h.keyET();
        await showCandidates(h);
        expectChosen(tester, null);

        await tester.tap(_card(etCandidates[2]));
        await h.frame();
        expect(h.speech.spoken, [etCandidates[2]]);
        expect(h.state.chosenCandidate, 3);
        expectChosen(tester, 3);
        semantics.dispose();
      },
    );

    testWidgets(
      'REQ-LOOK-40, REQ-CHOICE-3, REQ-LOOKTEST-15: a number key marks that '
      'Candidate chosen, and a second choice moves the mark',
      (tester) async {
        final semantics = tester.ensureSemantics();
        final h = await pumpLayoutScreen(tester, width: 320);
        await h.keyET();
        await showCandidates(h);

        await h.pressKey(LogicalKeyboardKey.digit2);
        expect(h.speech.spoken, [etCandidates[1]]);
        expectChosen(tester, 2);

        await h.pressKey(LogicalKeyboardKey.numpad4);
        expect(h.speech.spoken, [etCandidates[1], etCandidates[3]]);
        expectChosen(tester, 4);
        semantics.dispose();
      },
    );

    testWidgets(
      'REQ-LOOK-40, REQ-NARROW-1, REQ-LOOKTEST-15: the mark stays while '
      'nothing changes and is cleared when the Sentence changes',
      (tester) async {
        final semantics = tester.ensureSemantics();
        final h = await pumpLayoutScreen(tester, width: 1024);
        final afterT = await h.keyET();
        await showCandidates(h);
        await h.pressKey(LogicalKeyboardKey.digit1);
        expectChosen(tester, 1);

        // Idle frames and the Letters toggle change nothing.
        for (var i = 0; i < 5; i++) {
          await h.frame();
        }
        await h.tapButton('Letters');
        expectChosen(tester, 1);

        // Undo changes the Sentence: the mark goes (the list may narrow).
        h.clock.now = afterT + 1400000;
        await h.tapButton('Undo');
        expect(h.state.chosenCandidate, isNull);
        expect(find.text(CandidateList.spokenTag), findsNothing);
        semantics.dispose();
      },
    );

    testWidgets(
      'REQ-LOOK-40, REQ-LOOKTEST-15: a new Candidate_List clears the mark, '
      'even with the same Sentence',
      (tester) async {
        final semantics = tester.ensureSemantics();
        final h = await pumpLayoutScreen(tester, width: 1024);
        await h.keyET();
        await showCandidates(h);
        await h.pressKey(LogicalKeyboardKey.digit3);
        expectChosen(tester, 3);

        // Expand again: the old list and the mark stay until the reply.
        await h.pressKey(LogicalKeyboardKey.arrowDown);
        expect(h.state.thinking, isTrue);
        expectChosen(tester, 3);
        h.client.reply(1, etCandidates);
        await h.frame();
        expect(h.state.chosenCandidate, isNull);
        expectChosen(tester, null);
        semantics.dispose();
      },
    );

    for (final width in chosenWidths) {
      testWidgets(
        'REQ-LOOK-8, REQ-LOOK-40, REQ-LOOKAMEND-12, REQ-LOOKTEST-15: at '
        '$width px the chosen card fits the viewport, and the key and the '
        'buttons do not move when it is marked',
        (tester) async {
          final h = await pumpLayoutScreen(tester, width: width);
          await h.keyET();
          await showCandidates(h);
          final before = h.keyAndBarRects();
          await h.pressKey(LogicalKeyboardKey.digit1);
          expect(tester.takeException(), isNull);
          expect(h.keyAndBarRects(), before);
          final card = tester.getRect(_card(etCandidates[0]));
          final tag = tester.getRect(find.text(CandidateList.spokenTag));
          expect(card.right, lessThanOrEqualTo(width + 0.01));
          expect(tag.right, lessThanOrEqualTo(card.right + 0.01));
          expect(tag.left, greaterThanOrEqualTo(card.left - 0.01));
        },
      );
    }
  });

  group('keyboard', () {
    testWidgets('REQ-LOOK-41, REQ-LOOKTEST-15: Tab goes 1, 2, 3, 4 through the '
        'Candidates before leaving the list, and Shift+Tab goes back', (
      tester,
    ) async {
      final h = await pumpLayoutScreen(tester, width: 1024);
      await h.keyET();
      await showCandidates(h);
      await focusCandidate(h, 1);

      for (final expected in [2, 3, 4]) {
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await h.frame();
        expect(focusedCandidate(tester), expected);
      }
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await h.frame();
      expect(focusedCandidate(tester), isNull, reason: 'Tab leaves the list');

      await focusCandidate(h, 4);
      for (final expected in [3, 2, 1]) {
        await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.tab);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
        await h.frame();
        expect(focusedCandidate(tester), expected);
      }
      // No key above chose anything or spoke.
      expect(h.speech.spoken, isEmpty);
    });

    testWidgets(
      'REQ-LOOK-41, REQ-LOOK-40, REQ-CHOICE-3, REQ-LOOKTEST-15: Enter on a '
      'focused Candidate speaks that Candidate once and marks it chosen; '
      'Enter repeat and key-up do nothing more',
      (tester) async {
        final semantics = tester.ensureSemantics();
        final h = await pumpLayoutScreen(tester, width: 1024);
        await h.keyET();
        await showCandidates(h);
        await focusCandidate(h, 2);

        await tester.sendKeyDownEvent(LogicalKeyboardKey.enter);
        await h.frame();
        await tester.sendKeyRepeatEvent(LogicalKeyboardKey.enter);
        await h.frame();
        await tester.sendKeyUpEvent(LogicalKeyboardKey.enter);
        await h.frame();
        expect(h.speech.spoken, [etCandidates[1]]);
        expectChosen(tester, 2);
        expect(focusedCandidate(tester), 2);

        await h.pressKey(LogicalKeyboardKey.numpadEnter);
        expect(h.speech.spoken, [etCandidates[1], etCandidates[1]]);
        semantics.dispose();
      },
    );

    testWidgets(
      'REQ-LOOK-41, REQ-CHOICE-4, REQ-SPEAK-1, REQ-LOOKTEST-15: Enter with '
      'focus outside the list (the root or Undo) still speaks the typed text',
      (tester) async {
        final h = await pumpLayoutScreen(tester, width: 1024);
        await h.keyET();
        await showCandidates(h);

        await h.pressKey(LogicalKeyboardKey.enter);
        expect(h.speech.spoken, ['E T']);

        final undoLabel = find.descendant(
          of: find.widgetWithText(FilledButton, 'Undo'),
          matching: find.text('Undo'),
        );
        Focus.of(tester.element(undoLabel)).requestFocus();
        await h.frame();
        await h.frame();
        await h.pressKey(LogicalKeyboardKey.enter);
        expect(h.speech.spoken, ['E T', 'E T']);
        expect(h.state.chosenCandidate, isNull);
        expect(h.sentence, 'E T', reason: 'Undo was not activated');
      },
    );

    testWidgets(
      'REQ-LOOK-41, REQ-KEY-1, REQ-LOOKTEST-15: Space with a Candidate '
      'focused is the Morse key: it presses and releases the switch and '
      'chooses nothing',
      (tester) async {
        final h = await pumpLayoutScreen(tester, width: 1024);
        final afterT = await h.keyET();
        await showCandidates(h);
        await focusCandidate(h, 1);

        h.clock.now = afterT + 1400000;
        await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
        await h.frame();
        expect(h.state.isPressed, isTrue);
        expect(h.speech.spoken, isEmpty);
        expect(h.state.chosenCandidate, isNull);
        expect(focusedCandidate(tester), 1);
        h.clock.now += 100000;
        await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
        await h.frame();
        expect(h.state.isPressed, isFalse);
        // The dot completes as the letter E in a new word.
        h.clock.now += 800000;
        await h.frame();
        expect(h.sentence, 'E T E');
        expect(h.speech.spoken, isEmpty);
      },
    );
  });
}
