// Optional widget tests for the Guide_Panel (first-run-guide task 5.3,
// REQ-GUIDETEST-4). Every test drives the Key_Screen from a test-controlled
// Time_Base and never uses pumpAndSettle, because the Frame_Ticker schedules
// a frame every vsync (key-screen D4). The Guide_Store, notice store,
// Expansion_Client and Speech_Service are mocks; nothing is stored, sent or
// spoken (REQ-GUIDETEST-5).
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sounder/compose/guide_step.dart';
import 'package:sounder/compose/sentence_text.dart';
import 'package:sounder/ui/guide_panel.dart';
import 'package:sounder/ui/key_screen.dart';
import 'package:sounder/ui/key_screen_controller.dart';
import 'package:sounder/ui/key_screen_state.dart';
import 'package:sounder/ui/letters_panel.dart';
import 'package:sounder/ui/target_row.dart';

import 'support/expansion_mocks.dart';
import 'support/manual_time_base.dart';
import 'support/mock_guide_store.dart';
import 'support/mock_speech_service.dart';

/// One frame at 60 Hz, in Microseconds.
const int frameStep = 16667;

/// The Guide_Target codes, keyed in order: I W S W P.
const List<String> targetCodes = ['..', '.--', '...', '.--', '.--.'];

/// The clock and mocks shared by one widget test.
final class GuideHarness {
  GuideHarness(this.tester, this.clock, this.guide, this.client, this.speech);

  final WidgetTester tester;
  final ManualTimeBase clock;
  final MockGuideStore guide;
  final MockExpansionClient client;
  final MockSpeechService speech;

  /// Renders one frame.
  Future<void> frame() => tester.pump(const Duration(microseconds: frameStep));

  /// Keys one letter from [code] (`.` and `-`) with Space at [startUs], with
  /// 100,000 µs dits, 300,000 µs dahs and 100,000 µs gaps, then renders one
  /// frame 600,000 µs after the last release so the letter completes.
  /// Returns that frame time; a letter keyed 1,400,000 µs later starts a new
  /// word (as in key_screen_test.dart).
  Future<int> keyLetter(int startUs, String code) async {
    var at = startUs;
    var lastRelease = startUs;
    for (final symbol in code.split('')) {
      clock.now = at;
      await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
      lastRelease = at + (symbol == '-' ? 300000 : 100000);
      clock.now = lastRelease;
      await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
      at = lastRelease + 100000;
    }
    clock.now = lastRelease + 600000;
    await frame();
    return clock.now;
  }

  /// Keys the Guide_Target `I W S W P`, one word per letter, from [startUs].
  Future<void> keyTarget(int startUs) async {
    var at = startUs;
    for (var i = 0; i < targetCodes.length; i++) {
      final end = await keyLetter(at, targetCodes[i]);
      at = end + 1400000;
    }
    expect(guideWords(state.sentence), guideTarget);
  }

  /// One non-repeat key-down and key-up of [key], with a frame after each.
  Future<void> pressKey(LogicalKeyboardKey key) async {
    await tester.sendKeyDownEvent(key);
    await frame();
    await tester.sendKeyUpEvent(key);
    await frame();
  }

  /// Taps the button labelled [label] and renders one frame.
  Future<void> tapButton(String label) async {
    await tester.tap(find.widgetWithText(FilledButton, label));
    await frame();
  }

  /// Taps the Guide_Control labelled [label] inside the Guide_Panel.
  Future<void> tapGuideControl(String label) async {
    await tester.tap(
      find.descendant(
        of: find.byType(GuidePanel),
        matching: find.widgetWithText(FilledButton, label),
      ),
    );
    await frame();
  }

  /// Whether the Guide_Panel is on screen.
  bool get guideShown => find.byType(GuidePanel).evaluate().isNotEmpty;

  /// The current published Key_Screen state.
  KeyScreenState get state =>
      ProviderScope.containerOf(tester.element(find.byType(KeyScreen)))
          .read(keyScreenControllerProvider);

  /// The Sentence as display text.
  String get sentence => sentenceText(state.sentence);
}

/// Pumps the Key_Screen with mock overrides on a 1024 by 1600 viewport, so
/// the Guide_Panel, the Action_Bar and the expansion area are all in view.
Future<GuideHarness> pumpGuideScreen(
  WidgetTester tester, {
  required MockGuideStore guide,
  int startUs = 1000000,
}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = const Size(1024, 1600);
  addTearDown(tester.view.reset);
  final clock = ManualTimeBase(startUs);
  final client = MockExpansionClient();
  final speech = MockSpeechService();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        timeBaseProvider.overrideWithValue(clock),
        speechServiceProvider.overrideWithValue(speech),
        expansionClientProvider.overrideWithValue(client),
        noticeStoreProvider.overrideWithValue(MockNoticeStore(accepted: true)),
        guideStoreProvider.overrideWithValue(guide),
      ],
      child: const MaterialApp(home: KeyScreen()),
    ),
  );
  // Two more frames so the Frame_Ticker has ticked, autofocus applied and
  // the Guide_Seen read has finished and been rebuilt.
  await tester.pump(const Duration(microseconds: frameStep));
  await tester.pump(const Duration(microseconds: frameStep));
  return GuideHarness(tester, clock, guide, client, speech);
}

void main() {
  const t = 1000000;

  testWidgets(
    'REQ-GUIDE-1, REQ-GUIDETEST-4: on the first visit the Guide_Panel shows '
    'step 1 with Skip guide after one Guide_Seen read',
    (tester) async {
      final h = await pumpGuideScreen(tester, guide: MockGuideStore());

      expect(h.guide.readCalls, 1);
      expect(h.guideShown, isTrue);
      expect(
        find.text(guideLineText(const GuideStepNumber(1))),
        findsOneWidget,
      );
      expect(find.widgetWithText(FilledButton, 'Skip guide'), findsOneWidget);
      expect(h.guide.markSeenCalls, 0);
    },
  );

  testWidgets(
    'REQ-GUIDE-1, REQ-GUIDETEST-4: a stored Guide_Seen keeps the Guide_Panel '
    'hidden',
    (tester) async {
      final h = await pumpGuideScreen(tester, guide: MockGuideStore(seen: true));

      expect(h.guide.readCalls, 1);
      expect(h.guideShown, isFalse);
    },
  );

  testWidgets(
    'REQ-GUIDE-2, REQ-GUIDETEST-4: a Guide_Store that throws on read shows '
    'the Guide_Panel and no error',
    (tester) async {
      final h = await pumpGuideScreen(
        tester,
        guide: MockGuideStore(seen: true, throwOnRead: true),
      );

      expect(h.guide.readCalls, 1);
      expect(tester.takeException(), isNull);
      expect(h.guideShown, isTrue);
    },
  );

  testWidgets(
    'REQ-GUIDE-3, REQ-GUIDE-7, REQ-GUIDETEST-4: Skip guide hides the panel, '
    'writes Guide_Seen once, keeps the Sentence and Space still keys',
    (tester) async {
      final h = await pumpGuideScreen(tester, guide: MockGuideStore());
      final afterE = await h.keyLetter(t, '.');
      expect(h.sentence, 'E');

      await h.tapGuideControl('Skip guide');

      expect(h.guideShown, isFalse);
      expect(h.guide.markSeenCalls, 1);
      expect(h.guide.seen, isTrue);
      expect(h.sentence, 'E');

      // Focus went back to the root, so Space still reaches the Morse key.
      await h.keyLetter(afterE + 1400000, '-');
      expect(h.sentence, 'E T');
    },
  );

  testWidgets(
    'REQ-GUIDE-4, REQ-GUIDETEST-4: a failed Guide_Seen write still hides the '
    'panel and shows no error',
    (tester) async {
      final h = await pumpGuideScreen(
        tester,
        guide: MockGuideStore(throwOnWrite: true),
      );

      await h.tapGuideControl('Skip guide');

      expect(tester.takeException(), isNull);
      expect(h.guideShown, isFalse);
      expect(h.guide.markSeenCalls, 1);
      expect(h.guide.seen, isFalse);
    },
  );

  testWidgets(
    'REQ-GUIDE-12, REQ-GUIDE-13, REQ-GUIDE-3, REQ-GUIDE-6, REQ-GUIDETEST-4: '
    'speaking a Candidate for I W S W P shows step 5 with Close; Close '
    'writes Guide_Seen and the Guide_Button reopens the panel with '
    'Guide_Success cleared',
    (tester) async {
      final h = await pumpGuideScreen(tester, guide: MockGuideStore());
      await h.keyTarget(t);
      expect(
        find.text(guideLineText(const GuideStepNumber(3))),
        findsOneWidget,
      );

      await h.tapButton('Expand');
      expect(h.client.calls, [guideTarget]);
      h.client.reply(0, ['I want some water please']);
      await h.frame();
      expect(
        find.text(guideLineText(const GuideStepNumber(4))),
        findsOneWidget,
      );
      expect(find.widgetWithText(FilledButton, 'Skip guide'), findsOneWidget);

      await h.pressKey(LogicalKeyboardKey.digit1);

      expect(h.speech.spoken, ['I want some water please']);
      expect(h.state.guideSuccess, isTrue);
      expect(
        find.text(guideLineText(const GuideStepNumber(5))),
        findsOneWidget,
      );
      expect(
        find.descendant(
          of: find.byType(GuidePanel),
          matching: find.widgetWithText(FilledButton, 'Close'),
        ),
        findsOneWidget,
      );
      expect(find.widgetWithText(FilledButton, 'Skip guide'), findsNothing);

      await h.tapGuideControl('Close');
      expect(h.guideShown, isFalse);
      expect(h.guide.markSeenCalls, 1);

      await h.tapButton('Guide');

      expect(h.guideShown, isTrue);
      expect(h.state.guideSuccess, isFalse);
      expect(h.guide.markSeenCalls, 1);
      expect(guideWords(h.state.sentence), guideTarget);
      expect(h.state.candidates, ['I want some water please']);
      // Candidates are still shown, so the step falls back to 4.
      expect(
        find.text(guideLineText(const GuideStepNumber(4))),
        findsOneWidget,
      );
      expect(find.widgetWithText(FilledButton, 'Skip guide'), findsOneWidget);

      // While shown, the Guide_Button keeps it shown.
      await h.tapButton('Guide');
      expect(h.guideShown, isTrue);
      expect(h.guide.markSeenCalls, 1);
    },
  );

  for (var matched = 0; matched <= 5; matched++) {
    testWidgets(
      'REQ-GUIDE-11, REQ-GUIDE-18, REQ-GUIDETEST-4: the Target_Row for '
      'matched $matched shows $matched ticks and the next marker on the '
      'right letter',
      (tester) async {
        final semantics = tester.ensureSemantics();
        await tester.pumpWidget(
          MaterialApp(
            home: Material(child: TargetRow(matched: matched)),
          ),
        );

        expect(find.text(TargetRow.tick), findsNWidgets(matched));
        expect(
          find.text(TargetRow.nextText),
          findsNWidgets(matched < 5 ? 1 : 0),
        );
        const words = [
          'I: dot dot',
          'W: dot dash dash',
          'S: dot dot dot',
          'W: dot dash dash',
          'P: dot dash dash dot',
        ];
        for (var i = 0; i < words.length; i++) {
          final suffix = i < matched ? ', done' : (i == matched ? ', next' : '');
          expect(
            find.bySemanticsLabel('${words[i]}$suffix'),
            findsAtLeastNWidgets(1),
          );
        }
        semantics.dispose();
      },
    );
  }

  testWidgets(
    'REQ-GUIDE-19, REQ-GUIDETEST-4: the Guide_Line is a live region holding '
    'the current step text',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final h = await pumpGuideScreen(tester, guide: MockGuideStore());
      final step1 = guideLineText(const GuideStepNumber(1));

      expect(
        tester.getSemantics(find.text(step1)),
        containsSemantics(label: step1, isLiveRegion: true),
      );

      await h.keyLetter(t, '..');
      final step2 = guideLineText(const GuideStepNumber(2));
      expect(
        tester.getSemantics(find.text(step2)),
        containsSemantics(label: step2, isLiveRegion: true),
      );
      semantics.dispose();
    },
  );

  testWidgets(
    'REQ-GUIDE-7, REQ-LETTERS-3, REQ-GUIDETEST-4: Space keys letters while '
    'the Guide_Panel and the Letters_Panel are shown',
    (tester) async {
      final h = await pumpGuideScreen(tester, guide: MockGuideStore());
      expect(h.guideShown, isTrue);

      final afterE = await h.keyLetter(t, '.');
      expect(h.sentence, 'E');

      await h.tapButton('Letters');
      expect(find.byType(LettersPanel), findsOneWidget);
      expect(h.guideShown, isTrue);
      expect(h.sentence, 'E');

      await h.keyLetter(afterE + 1400000, '-');
      expect(h.sentence, 'E T');
      expect(find.byType(LettersPanel), findsOneWidget);
      expect(h.guideShown, isTrue);
    },
  );
}
