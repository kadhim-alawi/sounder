// Tests for the Header_Toggles (visual-identity V22, item 4 of the browser
// UI fixes) and the Letters_Panel shown at startup (V23, item 5). The
// harness and mocks come from layout_test.dart; nothing is stored, sent or
// spoken. No pumpAndSettle (REQ-LOOKTEST-9).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:sounder/ui/guide_panel.dart';
import 'package:sounder/ui/key_screen.dart';
import 'package:sounder/ui/key_screen_controller.dart';
import 'package:sounder/ui/key_screen_state.dart';
import 'package:sounder/ui/letters_panel.dart';
import 'package:sounder/ui/screen_header.dart';
import 'package:sounder/ui/sounder_colors.dart';

import 'layout_test.dart' show pumpLayoutScreen;
import 'support/mock_guide_store.dart';

Finder _toggle(String label) => find.widgetWithText(FilledButton, label);

/// The toggle's resting border, fill, dot and state word.
void expectLook(WidgetTester tester, String label, {required bool on}) {
  final button = _toggle(label);
  final material = tester.widget<Material>(
    find.descendant(of: button, matching: find.byType(Material)),
  );
  final side = (material.shape! as OutlinedBorder).side;
  expect(side.width, 2, reason: label);
  expect(
    side.color,
    on ? SounderColors.ghostLight : SounderColors.controlOutline,
    reason: label,
  );
  expect(
    material.color,
    on ? SounderColors.ghostTint : Colors.transparent,
    reason: label,
  );

  final dot = tester.widget<DecoratedBox>(
    find
        .descendant(
          of: button,
          matching: find.byWidgetPredicate(
            (w) =>
                w is DecoratedBox &&
                w.decoration is BoxDecoration &&
                (w.decoration as BoxDecoration).shape == BoxShape.circle,
          ),
        )
        .first,
  );
  final d = dot.decoration as BoxDecoration;
  if (on) {
    expect(d.color, SounderColors.ghostLight, reason: '$label dot filled');
    expect(d.border, isNull, reason: label);
  } else {
    expect(d.color, isNull, reason: '$label dot hollow');
    expect(
      (d.border! as Border).top.color,
      SounderColors.controlOutline,
      reason: label,
    );
  }
  expect(
    find.descendant(
      of: button,
      matching: find.text(on ? HeaderToggle.onText : HeaderToggle.offText),
    ),
    findsOneWidget,
    reason: label,
  );
  expect(
    find.descendant(
      of: button,
      matching: find.text(on ? HeaderToggle.offText : HeaderToggle.onText),
    ),
    findsNothing,
    reason: label,
  );
}

/// The toggle's semantics: one button node labelled [label] with a toggled
/// state; the ON/OFF word is not read.
void expectToggleSemantics(
  WidgetTester tester,
  String label, {
  required bool on,
}) {
  expect(
    tester.getSemantics(_toggle(label)),
    isSemantics(
      label: label,
      isButton: true,
      hasToggledState: true,
      isToggled: on,
    ),
    reason: label,
  );
}

void main() {
  for (final on in [true, false]) {
    testWidgets(
      'REQ-LOOK-35, REQ-LOOKTEST-15: a ScreenHeader with both toggles '
      '${on ? 'ON' : 'OFF'} draws their state and exposes toggled $on',
      (tester) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(
          MaterialApp(
            home: Scaffold(
              backgroundColor: SounderColors.night,
              body: ScreenHeader(
                onGuide: () {},
                onLetters: () {},
                guideOn: on,
                lettersOn: on,
              ),
            ),
          ),
        );
        for (final label in ['Guide', 'Letters']) {
          expectLook(tester, label, on: on);
          expectToggleSemantics(tester, label, on: on);
        }
        semantics.dispose();
      },
    );
  }

  test('REQ-LOOK-34, REQ-LETTERS-1, REQ-LOOKTEST-15: the initial state shows '
      'the Letters_Panel', () {
    expect(KeyScreenState.initial().lettersVisible, isTrue);
  });

  testWidgets(
    'REQ-LOOK-34, REQ-LOOK-35, REQ-GUIDE-1, REQ-LOOKTEST-15: a first visit '
    'shows both the Guide_Panel and the Letters_Panel, with both toggles ON; '
    'Letters toggles the panel and its state',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final h = await pumpLayoutScreen(tester, width: 1024, guideSeen: false);
      expect(find.byType(GuidePanel), findsOneWidget);
      expect(find.byType(LettersPanel), findsOneWidget);
      expectLook(tester, 'Guide', on: true);
      expectLook(tester, 'Letters', on: true);
      expectToggleSemantics(tester, 'Guide', on: true);
      expectToggleSemantics(tester, 'Letters', on: true);

      await h.tapButton('Letters');
      expect(find.byType(LettersPanel), findsNothing);
      expectLook(tester, 'Letters', on: false);
      expectToggleSemantics(tester, 'Letters', on: false);

      await h.tapButton('Letters');
      expect(find.byType(LettersPanel), findsOneWidget);
      expectToggleSemantics(tester, 'Letters', on: true);
      semantics.dispose();
    },
  );

  testWidgets(
    'REQ-LOOK-35, REQ-GUIDE-3, REQ-GUIDE-6, REQ-LOOKTEST-15: Guide while ON '
    'closes the Guide_Panel like Skip guide (stores Guide_Seen, focus back '
    'to the root, Space still keys); Guide while OFF opens it again',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final h = await pumpLayoutScreen(tester, width: 1024, guideSeen: false);
      final store = ProviderScope.containerOf(
        tester.element(find.byType(KeyScreen)),
      ).read(guideStoreProvider) as MockGuideStore;
      expect(find.byType(GuidePanel), findsOneWidget);
      expect(store.markSeenCalls, 0);

      await h.tapButton('Guide');
      expect(find.byType(GuidePanel), findsNothing);
      expect(store.markSeenCalls, 1);
      expect(store.seen, isTrue);
      expectLook(tester, 'Guide', on: false);
      expectToggleSemantics(tester, 'Guide', on: false);
      final guideLabel = find.descendant(
        of: _toggle('Guide'),
        matching: find.text('Guide'),
      );
      expect(Focus.of(tester.element(guideLabel)).hasPrimaryFocus, isFalse);
      await h.keyLetter(h.clock.now + 100000, '.');
      expect(h.sentence, 'E');

      await h.tapButton('Guide');
      expect(find.byType(GuidePanel), findsOneWidget);
      expect(store.markSeenCalls, 1);
      expectToggleSemantics(tester, 'Guide', on: true);
      semantics.dispose();
    },
  );

  testWidgets(
    'REQ-LOOK-34, REQ-LOOK-35, REQ-GUIDE-2, REQ-LOOKTEST-15: a return visit '
    '(Guide_Seen stored) shows the Letters_Panel with Guide OFF and '
    'Letters ON',
    (tester) async {
      final semantics = tester.ensureSemantics();
      await pumpLayoutScreen(tester, width: 320);
      expect(find.byType(GuidePanel), findsNothing);
      expect(find.byType(LettersPanel), findsOneWidget);
      expectLook(tester, 'Guide', on: false);
      expectToggleSemantics(tester, 'Guide', on: false);
      expectToggleSemantics(tester, 'Letters', on: true);
      semantics.dispose();
    },
  );
}
