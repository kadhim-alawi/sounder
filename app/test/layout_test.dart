// Required widget tests for the responsive Key_Screen layout
// (visual-identity tasks 9.4 and 9.5, REQ-LOOKTEST-3). Every test drives the
// screen from a test-controlled Time_Base and never uses pumpAndSettle,
// because the Frame_Ticker schedules a frame every vsync (key-screen D4).
// The Guide_Store, notice store, Expansion_Client and Speech_Service are
// mocks; nothing is stored, sent or spoken (REQ-APPTEST-4).
//
// Sections:
// - Harness: pumping the Key_Screen at a given width, keying letters.
// - Arrangement (task 9.4, Property 3 widget part): Wide_Layout and
//   Narrow_Layout order at 899, 900, 320, 1024 and 1920 px.
// - Stability (task 9.4): the Morse_Key_Area and the Action_Bar buttons
//   keep their rects while the expansion area and the Letters_Panel change,
//   and the expansion area keeps the D14 order.
// - No overflow (task 9.5, Property 12): at 320, 1024 and 1920 px in every
//   audited state, no overflow exception, no horizontal Scrollable, every
//   control and text inside the viewport width; the Header wraps at 320 px.
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sounder/compose/expansion_client.dart';
import 'package:sounder/compose/guide_step.dart';
import 'package:sounder/compose/sentence_text.dart';
import 'package:sounder/speech/fallback_view.dart';
import 'package:sounder/speech/speech_service.dart';
import 'package:sounder/ui/action_bar.dart';
import 'package:sounder/ui/candidate_list.dart';
import 'package:sounder/ui/expansion_notice.dart';
import 'package:sounder/ui/failure_message.dart';
import 'package:sounder/ui/guide_panel.dart';
import 'package:sounder/ui/key_screen.dart';
import 'package:sounder/ui/key_screen_controller.dart';
import 'package:sounder/ui/key_screen_state.dart';
import 'package:sounder/ui/letters_panel.dart';
import 'package:sounder/ui/morse_key_area.dart';
import 'package:sounder/ui/on_screen_key.dart';
import 'package:sounder/ui/screen_header.dart';
import 'package:sounder/ui/sentence_card.dart';
import 'package:sounder/ui/thinking_indicator.dart';
import 'package:sounder/ui/tokens_message.dart';

import 'support/expansion_mocks.dart';
import 'support/manual_time_base.dart';
import 'support/mock_guide_store.dart';
import 'support/mock_speech_service.dart';

// ---------------------------------------------------------------------------
// Harness
// ---------------------------------------------------------------------------

/// One frame at 60 Hz, in Microseconds.
const int frameStep = 16667;

/// Start of the first keyed letter, in Microseconds.
const int startUs = 1000000;

/// Viewport height for every layout test: tall enough that the whole
/// screen, Letters_Panel included, is in view at 320 px wide.
const double viewportHeight = 3200;

/// The widths REQ-LOOKTEST-3 names: both sides of the breakpoint, the
/// narrowest supported width, a laptop and a full HD screen.
const List<double> layoutWidths = [899, 900, 320, 1024, 1920];

/// The Action_Bar button labels, whose rects must not move. REQ-LOOK-12.
const List<String> barLabels = ['Speak', 'Expand', 'Undo', 'Clear'];

/// The clock and mocks shared by one layout test.
final class LayoutHarness {
  LayoutHarness(this.tester, this.clock, this.client, this.speech, this.width);

  final WidgetTester tester;
  final ManualTimeBase clock;
  final MockExpansionClient client;
  final MockSpeechService speech;

  /// The viewport width in logical pixels.
  final double width;

  /// Whether [width] is a Wide_Layout width (REQ-LOOK-5 breakpoint).
  bool get wide => width >= 900;

  /// Renders one frame.
  Future<void> frame() => tester.pump(const Duration(microseconds: frameStep));

  /// Keys one letter from [code] with Space at [at], with 100,000 µs dits,
  /// 300,000 µs dahs and 100,000 µs gaps, then renders one frame 600,000 µs
  /// after the last release so the letter completes. Returns that frame
  /// time; a letter keyed 1,400,000 µs later starts a new word (as in
  /// key_screen_test.dart).
  Future<int> keyLetter(int at, String code) async {
    var next = at;
    var lastRelease = at;
    for (final symbol in code.split('')) {
      clock.now = next;
      await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
      lastRelease = next + (symbol == '-' ? 300000 : 100000);
      clock.now = lastRelease;
      await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
      next = lastRelease + 100000;
    }
    clock.now = lastRelease + 600000;
    await frame();
    return clock.now;
  }

  /// Keys the two-word Sentence `E T`. Returns the frame time after `T`.
  Future<int> keyET() async {
    final next = await keyLetter(startUs, '.');
    final end = await keyLetter(next + 1400000, '-');
    expect(sentence, 'E T');
    return end;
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

  /// The current published Key_Screen state.
  KeyScreenState get state =>
      ProviderScope.containerOf(tester.element(find.byType(KeyScreen)))
          .read(keyScreenControllerProvider);

  /// The Sentence as display text.
  String get sentence => sentenceText(state.sentence);

  /// The on-screen rect of the only widget [finder] finds.
  Rect rectOf(Finder finder) {
    expect(finder, findsOneWidget);
    return tester.getRect(finder);
  }

  /// The rects of the Morse_Key_Area and each Action_Bar button.
  Map<String, Rect> keyAndBarRects() => {
    'MorseKeyArea': rectOf(find.byType(MorseKeyArea)),
    for (final label in barLabels)
      label: rectOf(find.widgetWithText(FilledButton, label)),
  };
}

/// Pumps the Key_Screen with mock overrides on a [width] by
/// [viewportHeight] viewport. [guideSeen] false shows the Guide_Panel.
Future<LayoutHarness> pumpLayoutScreen(
  WidgetTester tester, {
  required double width,
  bool guideSeen = true,
  MockNoticeStore? store,
  MockSpeechService? speech,
}) async {
  tester.view.devicePixelRatio = 1.0;
  tester.view.physicalSize = Size(width, viewportHeight);
  addTearDown(tester.view.reset);
  final clock = ManualTimeBase(startUs);
  final client = MockExpansionClient();
  final speechMock = speech ?? MockSpeechService();
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        timeBaseProvider.overrideWithValue(clock),
        speechServiceProvider.overrideWithValue(speechMock),
        expansionClientProvider.overrideWithValue(client),
        noticeStoreProvider.overrideWithValue(
          store ?? MockNoticeStore(accepted: true),
        ),
        guideStoreProvider.overrideWithValue(MockGuideStore(seen: guideSeen)),
      ],
      child: const MaterialApp(home: KeyScreen()),
    ),
  );
  // Two more frames so the Frame_Ticker has ticked, autofocus applied and
  // the Guide_Seen and Notice_Acceptance reads have finished and rebuilt.
  await tester.pump(const Duration(microseconds: frameStep));
  await tester.pump(const Duration(microseconds: frameStep));
  return LayoutHarness(tester, clock, client, speechMock, width);
}

/// Expects the rects of [finders] to run strictly top to bottom with no
/// vertical overlap, in the given order. Each name labels its failures.
void expectTopToBottom(LayoutHarness h, List<(String, Finder)> finders) {
  for (var i = 0; i + 1 < finders.length; i++) {
    final (aName, a) = finders[i];
    final (bName, b) = finders[i + 1];
    final ra = h.rectOf(a);
    final rb = h.rectOf(b);
    expect(
      ra.bottom,
      lessThanOrEqualTo(rb.top),
      reason:
          '$aName (bottom ${ra.bottom}) should end above $bName '
          '(top ${rb.top}) at ${h.width} px',
    );
  }
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

void main() {
  // -------------------------------------------------------------------------
  // Arrangement (Property 3: Layout switch, widget part)
  // -------------------------------------------------------------------------
  group('arrangement', () {
    /// Pumps the screen with the Guide_Panel shown, keys `E T` and starts an
    /// Expand (Thinking_Indicator in the expansion area); the Letters_Panel
    /// is shown from startup (V23), so every arranged part is on screen.
    Future<LayoutHarness> pumpFull(WidgetTester tester, double width) async {
      final h = await pumpLayoutScreen(tester, width: width, guideSeen: false);
      expect(find.byType(GuidePanel), findsOneWidget);
      await h.keyET();
      await h.pressKey(LogicalKeyboardKey.arrowDown);
      expect(h.state.thinking, isTrue);
      expect(h.state.lettersVisible, isTrue);
      return h;
    }

    for (final width in layoutWidths.where((w) => w >= 900)) {
      testWidgets(
        'REQ-LOOK-6, REQ-LOOK-34, REQ-LOOKAMEND-11, REQ-LOOKTEST-3: at $width '
        'px the Wide_Layout puts the Header above a 420 px left column (key, '
        'bar) and a right column (Guide_Panel, Sentence_Card, expansion area, '
        'Letters_Panel), centred at most 1280 px wide',
        (tester) async {
          final h = await pumpFull(tester, width);

          // Content centred at most 1280 px wide, with 32 px page padding.
          final content = width < 1280 ? width : 1280.0;
          final contentLeft = (width - content) / 2 + 32;
          final contentRight = contentLeft + content - 64;
          final header = h.rectOf(find.byType(ScreenHeader));
          expect(header.left, moreOrLessEquals(contentLeft));
          expect(header.right, moreOrLessEquals(contentRight));
          expect(header.width, lessThanOrEqualTo(1280));

          // Left column: 420 px, key area above the bar.
          final key = h.rectOf(find.byType(MorseKeyArea));
          final bar = h.rectOf(find.byType(ActionBar));
          expect(key.left, moreOrLessEquals(contentLeft));
          expect(key.width, moreOrLessEquals(420));
          expect(bar.left, moreOrLessEquals(contentLeft));
          expect(bar.width, moreOrLessEquals(420));
          expect(key.top, greaterThanOrEqualTo(header.bottom));
          expectTopToBottom(h, [
            ('MorseKeyArea', find.byType(MorseKeyArea)),
            ('Speak', find.widgetWithText(FilledButton, 'Speak')),
            ('Expand', find.widgetWithText(FilledButton, 'Expand')),
          ]);

          // Right column: right of the key with the 32 px gap, top-aligned
          // with it, in REQ-LOOK-6 order.
          final card = h.rectOf(find.byType(SentenceCard));
          expect(card.left, moreOrLessEquals(key.right + 32));
          expect(card.right, moreOrLessEquals(contentRight));
          final guide = h.rectOf(find.byType(GuidePanel));
          expect(guide.top, moreOrLessEquals(key.top));
          final right = <(String, Finder)>[
            ('GuidePanel', find.byType(GuidePanel)),
            ('SentenceCard', find.byType(SentenceCard)),
            ('ThinkingIndicator', find.byType(ThinkingIndicator)),
            ('LettersPanel', find.byType(LettersPanel)),
          ];
          expectTopToBottom(h, right);
          for (final (name, finder) in right) {
            final r = h.rectOf(finder);
            expect(r.left, greaterThanOrEqualTo(card.left), reason: name);
            expect(
              r.right,
              lessThanOrEqualTo(contentRight + 0.01),
              reason: name,
            );
          }
        },
      );
    }

    for (final width in layoutWidths.where((w) => w < 900)) {
      testWidgets(
        'REQ-LOOK-7, REQ-LOOK-34, REQ-LOOKAMEND-11, REQ-LOOKTEST-3: at $width '
        'px the Narrow_Layout is one column: Header, Guide_Panel, '
        'Sentence_Card, Morse_Key_Area, Speak, the Expand/Undo/Clear row, the '
        'expansion area and the Letters_Panel',
        (tester) async {
          final h = await pumpFull(tester, width);

          expectTopToBottom(h, [
            ('ScreenHeader', find.byType(ScreenHeader)),
            ('GuidePanel', find.byType(GuidePanel)),
            ('SentenceCard', find.byType(SentenceCard)),
            ('MorseKeyArea', find.byType(MorseKeyArea)),
            ('Speak', find.widgetWithText(FilledButton, 'Speak')),
            ('Expand', find.widgetWithText(FilledButton, 'Expand')),
          ]);

          // Expand, Undo and Clear in that order, one row when the bar is
          // at least 360 px wide, wrapped otherwise; all below Speak and
          // above the expansion area.
          final speak = h.rectOf(find.widgetWithText(FilledButton, 'Speak'));
          final thinking = h.rectOf(find.byType(ThinkingIndicator));
          final row = [
            for (final label in ['Expand', 'Undo', 'Clear'])
              h.rectOf(find.widgetWithText(FilledButton, label)),
          ];
          for (final r in row) {
            expect(r.top, greaterThanOrEqualTo(speak.bottom));
            expect(r.bottom, lessThanOrEqualTo(thinking.top));
          }
          for (var i = 0; i + 1 < row.length; i++) {
            final a = row[i];
            final b = row[i + 1];
            // Reading order: b is right of a on the same line, or on a
            // later line.
            expect(
              (b.top == a.top && b.left >= a.right) || b.top >= a.bottom,
              isTrue,
              reason: 'Expand, Undo, Clear order at $width px',
            );
          }
          final barWidth = h.rectOf(find.byType(ActionBar)).width;
          if (barWidth >= ActionBar.equalRowMinWidth) {
            expect(row.map((r) => r.top).toSet(), hasLength(1));
          }

          expectTopToBottom(h, [
            ('ThinkingIndicator', find.byType(ThinkingIndicator)),
            ('LettersPanel', find.byType(LettersPanel)),
          ]);

          // One column: every part spans the content width (16 px page
          // padding) and the key is centred in it.
          final header = h.rectOf(find.byType(ScreenHeader));
          expect(header.left, moreOrLessEquals(16));
          expect(header.right, moreOrLessEquals(width - 16));
          for (final type in [SentenceCard, ActionBar, LettersPanel]) {
            final r = h.rectOf(find.byType(type));
            expect(r.left, moreOrLessEquals(16), reason: '$type');
            expect(r.right, moreOrLessEquals(width - 16), reason: '$type');
          }
          final keyCircle = h.rectOf(
            find.descendant(
              of: find.byType(MorseKeyArea),
              matching: find.byType(Stack),
            ),
          );
          expect(keyCircle.center.dx, moreOrLessEquals(width / 2));
        },
      );
    }
  });

  // -------------------------------------------------------------------------
  // Stability: D14 kept in both layouts
  // -------------------------------------------------------------------------
  group('stability', () {
    for (final width in layoutWidths) {
      testWidgets(
        'REQ-LOOK-8, REQ-LOOKAMEND-12, REQ-LOOKTEST-3: at $width px the '
        'Morse_Key_Area and the Action_Bar buttons keep their rects while '
        'the Expansion_Notice, Thinking_Indicator, Failure_Message, '
        'Candidate_List and Letters_Panel appear',
        (tester) async {
          // A notice store whose write fails keeps the Notice_Acceptance
          // unknown, so every Expand shows the Expansion_Notice again and
          // the notice, Thinking… and Candidates can all be shown at once.
          final h = await pumpLayoutScreen(
            tester,
            width: width,
            store: MockNoticeStore(writeError: StateError('write failed')),
          );
          await h.keyET();
          final before = h.keyAndBarRects();

          void expectUnmoved(String when) {
            final now = h.keyAndBarRects();
            for (final name in before.keys) {
              expect(now[name], before[name], reason: '$name moved $when');
            }
          }

          // Expansion_Notice.
          await h.pressKey(LogicalKeyboardKey.arrowDown);
          expect(find.byType(ExpansionNotice), findsOneWidget);
          expectUnmoved('when the Expansion_Notice appeared');

          // Send: Thinking_Indicator.
          await h.pressKey(LogicalKeyboardKey.arrowDown);
          expect(find.byType(ThinkingIndicator), findsOneWidget);
          expect(find.byType(ExpansionNotice), findsNothing);
          expectUnmoved('when the Thinking_Indicator appeared');

          // Failure_Message.
          h.client.fail(0, ExpansionFailureKind.timeout);
          await h.frame();
          expect(find.byType(FailureMessage), findsOneWidget);
          expectUnmoved('when the Failure_Message appeared');

          // Candidate_List (mock reply, test only).
          await h.pressKey(LogicalKeyboardKey.arrowDown);
          await h.pressKey(LogicalKeyboardKey.arrowDown);
          expect(h.client.calls, hasLength(2));
          h.client.reply(1, ['Eat toast', 'Every time']);
          await h.frame();
          expect(find.byType(CandidateList), findsOneWidget);
          expect(find.byType(FailureMessage), findsNothing);
          expectUnmoved('when the Candidate_List appeared');

          // Notice, Thinking… and Candidates together, in the D14 order.
          await h.pressKey(LogicalKeyboardKey.arrowDown); // notice
          await h.pressKey(LogicalKeyboardKey.arrowDown); // send
          await h.pressKey(LogicalKeyboardKey.arrowDown); // notice again
          expect(h.state.noticeVisible, isTrue);
          expect(h.state.thinking, isTrue);
          expect(h.state.candidates, isNotEmpty);
          expectUnmoved('with the notice, Thinking… and Candidates shown');

          // Letters_Panel: shown from startup (V23), so hide it, then show
          // it again.
          await h.tapButton('Letters');
          expect(find.byType(LettersPanel), findsNothing);
          expectUnmoved('when the Letters_Panel was hidden');
          await h.tapButton('Letters');
          expect(find.byType(LettersPanel), findsOneWidget);
          expectUnmoved('when the Letters_Panel appeared');
        },
      );

      testWidgets(
        'REQ-LOOK-8, REQ-LOOKAMEND-12, REQ-LOOKTEST-3: at $width px the '
        'expansion area keeps the D14 order Tokens_Message, '
        'Expansion_Notice, Thinking_Indicator, Failure_Message, '
        'Candidate_List, after the Action_Bar or Sentence_Card and before '
        'the Letters_Panel',
        (tester) async {
          final h = await pumpLayoutScreen(
            tester,
            width: width,
            store: MockNoticeStore(writeError: StateError('write failed')),
          );
          final afterT = await h.keyET();

          // The expansion area starts below the Action_Bar (narrow) or the
          // Sentence_Card (wide).
          final above = h.wide
              ? ('SentenceCard', find.byType(SentenceCard))
              : ('ActionBar', find.byType(ActionBar));

          // Failure_Message on its own (it never shows with the others).
          await h.pressKey(LogicalKeyboardKey.arrowDown); // notice
          await h.pressKey(LogicalKeyboardKey.arrowDown); // send
          h.client.fail(0, ExpansionFailureKind.status);
          await h.frame();
          expectTopToBottom(h, [
            above,
            ('FailureMessage', find.byType(FailureMessage)),
            ('LettersPanel', find.byType(LettersPanel)),
          ]);

          // Expansion_Notice, Thinking_Indicator and Candidate_List.
          await h.pressKey(LogicalKeyboardKey.arrowDown); // notice
          await h.pressKey(LogicalKeyboardKey.arrowDown); // send
          h.client.reply(1, ['Eat toast', 'Every time']);
          await h.frame();
          await h.pressKey(LogicalKeyboardKey.arrowDown); // notice
          await h.pressKey(LogicalKeyboardKey.arrowDown); // send
          await h.pressKey(LogicalKeyboardKey.arrowDown); // notice again
          expectTopToBottom(h, [
            above,
            ('ExpansionNotice', find.byType(ExpansionNotice)),
            ('ThinkingIndicator', find.byType(ThinkingIndicator)),
            ('CandidateList', find.byType(CandidateList)),
            ('LettersPanel', find.byType(LettersPanel)),
          ]);

          // Tokens_Message above the Expansion_Notice: the digit 1 makes
          // the Sentence `E T1`, which Expand does not take; the notice
          // stays shown.
          await h.keyLetter(afterT, '.----');
          expect(h.sentence, 'E T1');
          expect(h.state.noticeVisible, isTrue);
          expectTopToBottom(h, [
            above,
            ('TokensMessage', find.byType(TokensMessage)),
            ('ExpansionNotice', find.byType(ExpansionNotice)),
            ('LettersPanel', find.byType(LettersPanel)),
          ]);
        },
      );
    }
  });

  // -------------------------------------------------------------------------
  // No overflow (Property 12)
  // -------------------------------------------------------------------------
  group('no overflow', () {
    for (final width in noOverflowWidths) {
      for (final audited in auditedStates) {
        testWidgets(
          'REQ-LOOK-8, REQ-LOOK-15, REQ-LOOKAMEND-12, REQ-LOOKTEST-3: at '
          '$width px in the ${audited.name} state nothing overflows, nothing '
          'scrolls sideways and every control is inside the viewport width',
          (tester) async {
            final h = await pumpLayoutScreen(
              tester,
              width: width,
              guideSeen: !audited.guide,
              store: MockNoticeStore(accepted: audited.noticeAccepted),
              speech: MockSpeechService(
                result: audited.speechFails
                    ? SpeechResult.failed
                    : SpeechResult.completed,
              ),
            );
            await audited.reach(h);
            expectNoOverflow(h);
            await audited.cleanUp?.call(h);
          },
        );
      }

      if (width < 900) {
        testWidgets(
          'REQ-LOOK-8, REQ-LOOK-15, REQ-LOOKTEST-3: at $width px the Header '
          'wraps the Guide and Letters buttons onto a second line instead of '
          'overflowing',
          (tester) async {
            final h = await pumpLayoutScreen(tester, width: width);
            expect(tester.takeException(), isNull);
            final header = h.rectOf(find.byType(ScreenHeader));
            final title = h.rectOf(
              find.descendant(
                of: find.byType(ScreenHeader),
                matching: find.text('Sounder'),
              ),
            );
            for (final label in ['Guide', 'Letters']) {
              final button = h.rectOf(find.widgetWithText(FilledButton, label));
              expect(
                button.top,
                greaterThanOrEqualTo(title.bottom),
                reason: '$label should be on a line below the title',
              );
              expect(button.left, greaterThanOrEqualTo(header.left - 0.01));
              expect(button.right, lessThanOrEqualTo(header.right + 0.01));
            }
            expect(header.right, lessThanOrEqualTo(width + 0.01));
          },
        );
      }
    }
  });
}

// ---------------------------------------------------------------------------
// No-overflow helpers (task 9.5, Property 12)
// ---------------------------------------------------------------------------

/// The widths Property 12 names: the narrowest supported width, a laptop
/// and a full HD screen.
const List<double> noOverflowWidths = [320, 1024, 1920];

/// Morse codes of the Guide_Target letters I, W, S, W, P.
const List<String> guideTargetCodes = ['..', '.--', '...', '.--', '.--.'];

/// Candidates for the Sentence `E T` (mock reply, test only). Four, the
/// most a Candidate_List holds, each starting its words with E and T (the
/// app drops any other), with a long one to exercise wrapping.
const List<String> etCandidates = [
  'Exceptionally thoughtful',
  'Eat toast',
  'Every time',
  'Exactly that',
];

/// Candidates for the Guide_Target words (mock reply, test only).
const List<String> guideCandidates = [
  'I would sip warm punch',
  'I want soup with pepper',
];

/// One audited Key_Screen state: how the screen is pumped and how the
/// state is reached. REQ-LOOKTEST-3.
final class AuditedState {
  const AuditedState(
    this.name,
    this.reach, {
    this.guide = false,
    this.noticeAccepted = true,
    this.speechFails = false,
    this.cleanUp,
  });

  /// The state's name in the test description.
  final String name;

  /// Drives the pumped screen into the state and checks it is there.
  final Future<void> Function(LayoutHarness h) reach;

  /// Whether the Guide_Panel is shown (Guide_Seen false).
  final bool guide;

  /// The stored Notice_Acceptance.
  final bool noticeAccepted;

  /// Whether the Speech_Service mock answers `failed`.
  final bool speechFails;

  /// Run after the checks, for example to release a held key.
  final Future<void> Function(LayoutHarness h)? cleanUp;
}

/// Keys [codes] as one-letter words from [startUs], each 1,400,000 µs after
/// the previous letter completed. Returns the frame time after the last.
Future<int> keyWords(LayoutHarness h, List<String> codes) async {
  var at = startUs;
  var end = startUs;
  for (final code in codes) {
    end = await h.keyLetter(at, code);
    at = end + 1400000;
  }
  return end;
}

/// The Guide_Step the Guide_Panel shows.
GuideStep shownStep(LayoutHarness h) =>
    h.tester.widget<GuidePanel>(find.byType(GuidePanel)).step;

/// Keys the Guide_Target, sends Expand and shows [guideCandidates]: step 4.
Future<void> reachGuideStep4(LayoutHarness h) async {
  await keyWords(h, guideTargetCodes);
  await h.pressKey(LogicalKeyboardKey.arrowDown);
  expect(h.client.calls, hasLength(1));
  h.client.reply(0, guideCandidates);
  await h.frame();
  expect(shownStep(h), const GuideStepNumber(4));
}

/// Keys `E T`, sends Expand and shows [etCandidates].
Future<void> reachCandidates(LayoutHarness h) async {
  await h.keyET();
  await h.pressKey(LogicalKeyboardKey.arrowDown);
  h.client.reply(0, etCandidates);
  await h.frame();
  expect(find.byType(CandidateList), findsOneWidget);
  expect(h.state.candidates, etCandidates);
}

/// Every audited state of Property 12.
final List<AuditedState> auditedStates = [
  AuditedState('empty', (h) async {
    expect(h.sentence, isEmpty);
  }),
  AuditedState('keyed', (h) async {
    await h.keyET();
  }),
  AuditedState(
    'pressed',
    (h) async {
      await h.keyET();
      h.clock.now += 1400000;
      await h.tester.sendKeyDownEvent(LogicalKeyboardKey.space);
      await h.frame();
      expect(h.state.isPressed, isTrue);
    },
    cleanUp: (h) async {
      h.clock.now += 100000;
      await h.tester.sendKeyUpEvent(LogicalKeyboardKey.space);
      await h.frame();
    },
  ),
  AuditedState('guide step 1', guide: true, (h) async {
    expect(shownStep(h), const GuideStepNumber(1));
  }),
  AuditedState('guide step 2', guide: true, (h) async {
    await keyWords(h, guideTargetCodes.take(2).toList());
    expect(shownStep(h), const GuideStepNumber(2));
  }),
  AuditedState('guide step 3', guide: true, (h) async {
    await keyWords(h, guideTargetCodes);
    expect(shownStep(h), const GuideStepNumber(3));
  }),
  AuditedState('guide step 4', guide: true, reachGuideStep4),
  AuditedState('guide step 5', guide: true, (h) async {
    await reachGuideStep4(h);
    await h.pressKey(LogicalKeyboardKey.digit1);
    expect(h.speech.spoken, hasLength(1));
    expect(shownStep(h), const GuideStepNumber(5));
  }),
  AuditedState('guide hint', guide: true, (h) async {
    await keyWords(h, ['..', '-']);
    expect(shownStep(h), isA<GuideHint>());
  }),
  AuditedState('Expansion_Notice', noticeAccepted: false, (h) async {
    await h.keyET();
    await h.pressKey(LogicalKeyboardKey.arrowDown);
    expect(find.byType(ExpansionNotice), findsOneWidget);
  }),
  AuditedState('Thinking_Indicator', (h) async {
    await h.keyET();
    await h.pressKey(LogicalKeyboardKey.arrowDown);
    expect(find.byType(ThinkingIndicator), findsOneWidget);
  }),
  AuditedState('Failure_Message', (h) async {
    await h.keyET();
    await h.pressKey(LogicalKeyboardKey.arrowDown);
    h.client.fail(0, ExpansionFailureKind.timeout);
    await h.frame();
    expect(find.byType(FailureMessage), findsOneWidget);
  }),
  AuditedState('Tokens_Message', (h) async {
    final afterT = await h.keyET();
    await h.keyLetter(afterT, '.----');
    expect(h.sentence, 'E T1');
    expect(find.byType(TokensMessage), findsOneWidget);
  }),
  AuditedState('Candidate_List', reachCandidates),
  AuditedState('Letters_Panel open', (h) async {
    await h.keyET();
    expect(find.byType(LettersPanel), findsOneWidget);
  }),
  AuditedState('Fallback_View with the Sentence', speechFails: true, (h) async {
    await h.keyET();
    await h.pressKey(LogicalKeyboardKey.enter);
    expect(find.byType(FallbackView), findsOneWidget);
  }),
  AuditedState('Fallback_View with a Candidate', speechFails: true, (h) async {
    await reachCandidates(h);
    await h.pressKey(LogicalKeyboardKey.digit1);
    expect(find.byType(FallbackView), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(FallbackView),
        matching: find.text(etCandidates.first),
      ),
      findsOneWidget,
    );
  }),
];

/// Property 12 for the current frame: no overflow exception, no horizontal
/// `Scrollable`, and every control and every text inside the viewport
/// width. REQ-LOOK-8, REQ-LOOKTEST-3.
void expectNoOverflow(LayoutHarness h) {
  final tester = h.tester;
  expect(tester.takeException(), isNull, reason: 'at ${h.width} px');

  for (final scrollable in tester.widgetList<Scrollable>(
    find.byType(Scrollable),
  )) {
    expect(
      axisDirectionToAxis(scrollable.axisDirection),
      Axis.vertical,
      reason: 'horizontal Scrollable at ${h.width} px',
    );
  }

  final controls = <(String, Finder)>[
    ('FilledButton', find.byType(FilledButton)),
    ('OnScreenKey', find.byType(OnScreenKey)),
    ('MorseKeyArea', find.byType(MorseKeyArea)),
    ('RichText', find.byType(RichText)),
  ];
  for (final (name, finder) in controls) {
    for (final element in finder.evaluate()) {
      final box = element.renderObject! as RenderBox;
      if (!box.hasSize) continue;
      final rect = box.localToGlobal(Offset.zero) & box.size;
      final label = element.widget is RichText
          ? '$name "${(element.widget as RichText).text.toPlainText()}"'
          : name;
      expect(
        rect.left,
        greaterThanOrEqualTo(-0.01),
        reason: '$label starts left of the viewport at ${h.width} px',
      );
      expect(
        rect.right,
        lessThanOrEqualTo(h.width + 0.01),
        reason: '$label ends right of the viewport at ${h.width} px',
      );
    }
  }
}
