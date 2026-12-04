import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../compose/guide_step.dart';
import '../compose/sentence_tokens.dart';
import '../input/keyboard_adapter.dart';
import '../speech/fallback_view.dart';
import 'action_bar.dart';
import 'candidate_list.dart';
import 'expansion_notice.dart';
import 'failure_message.dart';
import 'guide_panel.dart';
import 'key_screen_controller.dart';
import 'letters_panel.dart';
import 'morse_key_area.dart';
import 'screen_header.dart';
import 'screen_metrics.dart';
import 'sentence_card.dart';
import 'sounder_colors.dart';
import 'thinking_indicator.dart';
import 'tokens_message.dart';

/// The Key_Screen: one switch (Space or the On_Screen_Key) drives one
/// Live_Decoder through [KeyScreenController]; a Frame_Ticker calls
/// `advanceTo` once per rendered frame; the Fallback_View is a layer over the
/// screen inside the same root `Focus` (design D4, D8, D10). The expansion
/// area sits below the action bar (design D14).
/// REQ-KEY-1, REQ-KEY-2, REQ-KEY-4, REQ-KEY-5, REQ-KEY-6, REQ-KEY-12,
/// REQ-SPEAK-4, REQ-SPEAK-5, REQ-A11Y-4, REQ-TOKENS-4, REQ-NOTICE-2,
/// REQ-NOTICE-3, REQ-WAIT-2, REQ-CHOICE-3, REQ-CHOICE-5, REQ-FAIL-3.
/// The Guide_Panel sits between the Partial_Sequence and the On_Screen_Key
/// and the Letters_Panel right after the action bar; neither changes key
/// handling (first-run-guide design, key_screen.dart). REQ-GUIDE-3,
/// REQ-GUIDE-7, REQ-GUIDE-10, REQ-GUIDE-11, REQ-GUIDE-14, REQ-LETTERS-1,
/// REQ-LETTERS-3.
/// visual-identity: a `LayoutBuilder` picks the Wide_Layout or the
/// Narrow_Layout from `screenLayoutFor`, centred at most 1280 px wide; the
/// Letters_Panel now follows the expansion area; the Fallback_View stays the
/// last `Stack` child so the Key_Screen's `SentenceDisplay` is first in tree
/// order. REQ-LOOK-6, REQ-LOOK-7, REQ-LOOK-8, REQ-LOOK-26, REQ-LOOK-27,
/// REQ-LOOKAMEND-11, REQ-LOOKAMEND-12.
class KeyScreen extends ConsumerStatefulWidget {
  /// Creates the Key_Screen. REQ-KEY-6.
  const KeyScreen({super.key});

  @override
  ConsumerState<KeyScreen> createState() => _KeyScreenState();
}

class _KeyScreenState extends ConsumerState<KeyScreen>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;

  /// The root `Focus` node, so focus can return to it when the focused
  /// Skip guide or Close button is removed. REQ-GUIDE-3, REQ-GUIDE-7.
  final FocusNode _rootFocus = FocusNode(debugLabel: 'KeyScreen root');

  @override
  void initState() {
    super.initState();
    // Warm the voice list once (design L2). REQ-SPEAK-1.
    unawaited(ref.read(speechServiceProvider).init());
    // Frame_Ticker: one advanceTo per rendered frame with that frame's raw
    // timestamp (design D1, D4). REQ-KEY-4, REQ-KEY-5.
    _ticker = createTicker(_onTick)..start();
  }

  void _onTick(Duration _) {
    ref
        .read(keyScreenControllerProvider.notifier)
        .frame(SchedulerBinding.instance.currentSystemFrameTimeStamp);
  }

  @override
  void dispose() {
    _ticker.dispose();
    _rootFocus.dispose();
    super.dispose();
  }

  /// Skip guide and Close: hide the Guide_Panel, then give focus back to
  /// the root so Space keeps reaching the Morse handler. REQ-GUIDE-3,
  /// REQ-GUIDE-7.
  void _closeGuide() {
    ref.read(keyScreenControllerProvider.notifier).closeGuide();
    _rootFocus.requestFocus();
  }

  /// Space, Enter, Escape, ArrowDown and the number keys 1 to 4 are handled
  /// here at the root, so no focused control activates and the browser
  /// performs no default action (design D8). Space stays the Morse key in
  /// every state. REQ-KEY-1, REQ-KEY-2, REQ-SPEAK-4, REQ-TOKENS-4,
  /// REQ-NOTICE-2, REQ-NOTICE-3, REQ-CHOICE-3.
  KeyEventResult _onKeyEvent(FocusNode node, KeyEvent event) {
    final controller = ref.read(keyScreenControllerProvider.notifier);
    switch (keyActionFor(event)) {
      case KeyAction.press:
        controller.press(event.timeStamp);
      case KeyAction.release:
        controller.release(event.timeStamp);
      case KeyAction.speak:
        unawaited(controller.speak());
      case KeyAction.closeFallback:
        // Escape: Fallback_View first, then the Expansion_Notice (design
        // D12). REQ-SPEAK-4, REQ-NOTICE-3.
        controller.escape();
      case KeyAction.expand:
        // ArrowDown: Send while the notice is shown, else Expand (E18).
        // REQ-TOKENS-4, REQ-NOTICE-2.
        controller.arrowDown();
      case KeyAction.choose1:
        unawaited(controller.choose(1));
      case KeyAction.choose2:
        unawaited(controller.choose(2));
      case KeyAction.choose3:
        unawaited(controller.choose(3));
      case KeyAction.choose4:
        unawaited(controller.choose(4));
      case KeyAction.swallow:
        break;
      case KeyAction.ignore:
        return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(keyScreenControllerProvider);
    final controller = ref.read(keyScreenControllerProvider.notifier);
    final check = sentenceTokens(state.sentence);
    // The Guide_Step is computed from state only, on every build.
    // REQ-GUIDE-10, REQ-GUIDE-11, REQ-GUIDE-14.
    final words = guideWords(state.sentence);
    final step = guideStep(
      sentence: state.sentence,
      candidateCount: state.candidates.length,
      success: state.guideSuccess,
    );
    // The expansion area below the action bar, in the D14 order. It only
    // grows downward, so the Sentence, Partial_Sequence and On_Screen_Key
    // never move. REQ-TOKENS-3, REQ-NOTICE-1, REQ-WAIT-1, REQ-WAIT-2,
    // REQ-FAIL-1, REQ-FAIL-3, REQ-CHOICE-2.
    final expansionArea = <Widget>[
      if (tokensMessageFor(check) != null) TokensMessage(check: check),
      if (state.noticeVisible)
        ExpansionNotice(
          onSend: controller.sendNotice,
          onCancel: controller.cancelNotice,
        ),
      if (state.thinking) const ThinkingIndicator(),
      if (state.failureVisible) const FailureMessage(),
      if (state.candidates.isNotEmpty)
        CandidateList(
          candidates: state.candidates,
          onChoose: (n) => unawaited(controller.choose(n)),
          chosen: state.chosenCandidate,
        ),
    ];
    // Every child is built once per build; the arrangement only places it.
    // Guide and Letters live in the Header (visual-identity V5).
    // REQ-GUIDE-6, REQ-LETTERS-1, REQ-LOOK-15.
    // The Header_Toggles show whether each panel is shown (V22).
    // REQ-LOOK-35.
    // Guide while ON closes the Guide_Panel exactly like Skip guide: hide,
    // store Guide_Seen, focus back to the root (V30). REQ-LOOK-35,
    // REQ-GUIDE-3.
    final header = ScreenHeader(
      onGuide: state.guideVisible ? _closeGuide : controller.openGuide,
      onLetters: controller.toggleLetters,
      guideOn: state.guideVisible,
      lettersOn: state.lettersVisible,
    );
    final bar = ActionBar(
      onSpeak: () => unawaited(controller.speak()),
      onUndo: controller.undo,
      onClear: controller.clear,
      onExpand: controller.expand,
      // Disabled and faded, not hidden, when Expand is not offered.
      // REQ-TOKENS-2, REQ-TOKENS-4, REQ-DISABLED-1, REQ-LOOKAMEND-10.
      expandEnabled: check is TokensReady,
    );
    // The Letters_Panel comes after the expansion area (replacing
    // first-run-guide G8). REQ-LETTERS-1, REQ-LETTERS-3, REQ-LOOKAMEND-11.
    const letters = LettersPanel();
    return Focus(
      focusNode: _rootFocus,
      autofocus: true,
      onKeyEvent: _onKeyEvent,
      child: Material(
        color: SounderColors.night,
        child: Stack(
          children: [
            Positioned.fill(
              child: SafeArea(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final m = screenLayoutFor(constraints.maxWidth);
                    final sentence = SentenceCard(
                      sentence: state.sentence,
                      fontSize: m.sentenceFontSize,
                    );
                    final guide = state.guideVisible
                        ? GuidePanel(
                            step: step,
                            matched: matchedCount(words),
                            onClose: _closeGuide,
                            ghostSize: m.guideGhostSize,
                          )
                        : null;
                    final keyArea = MorseKeyArea(
                      diameter: m.keyDiameter,
                      isPressed: state.isPressed,
                      partialSequence: state.partialSequence,
                      onPress: controller.press,
                      onRelease: controller.release,
                    );
                    // Everything that appears or changes while the user
                    // works the key: below the buttons (narrow) or in the
                    // right column (wide), so the key and the buttons never
                    // move. REQ-LOOKAMEND-11, REQ-LOOKAMEND-12.
                    final below = <Widget>[
                      for (final widget in expansionArea) ...[
                        const SizedBox(height: 16),
                        widget,
                      ],
                      if (state.lettersVisible) ...[
                        const SizedBox(height: 16),
                        letters,
                      ],
                    ];
                    return SingleChildScrollView(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1280),
                          child: Padding(
                            padding: EdgeInsets.all(m.pagePadding),
                            child: m.kind == ScreenLayoutKind.wide
                                ? _wideLayout(
                                    m,
                                    header: header,
                                    sentence: sentence,
                                    guide: guide,
                                    keyArea: keyArea,
                                    bar: bar,
                                    below: below,
                                  )
                                : _narrowLayout(
                                    header: header,
                                    sentence: sentence,
                                    guide: guide,
                                    keyArea: keyArea,
                                    bar: bar,
                                    below: below,
                                  ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
            if (state.fallbackVisible)
              Positioned.fill(
                child: FallbackView(
                  sentence: state.sentence,
                  candidateText: state.fallbackCandidate,
                  onClose: controller.closeFallback,
                ),
              ),
          ],
        ),
      ),
    );
  }

  /// Wide_Layout: the Header above a top-aligned `Row` of a 420 px left
  /// column (Morse_Key_Area, Action_Bar) and a flexible right column
  /// (Guide_Panel, Sentence_Card, expansion area, Letters_Panel; V21),
  /// 32 px apart. The columns are independent, so nothing in the right
  /// column moves the key or the buttons. REQ-LOOK-6, REQ-LOOK-34,
  /// REQ-LOOKAMEND-11, REQ-LOOKAMEND-12.
  Widget _wideLayout(
    ScreenMetrics m, {
    required Widget header,
    required Widget sentence,
    required Widget? guide,
    required Widget keyArea,
    required Widget bar,
    required List<Widget> below,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        const SizedBox(height: 16),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: m.leftColumnWidth,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [keyArea, bar],
              ),
            ),
            SizedBox(width: m.columnGap),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (guide != null) ...[guide, const SizedBox(height: 16)],
                  sentence,
                  ...below,
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }

  /// Narrow_Layout: one column of Header, Guide_Panel, Sentence_Card
  /// (V21), Morse_Key_Area, Action_Bar, expansion area and Letters_Panel.
  /// Only items below the buttons change while the user works the key. A
  /// 16 px gap after the Action_Bar plus the 16 px before each item below
  /// keeps text below the bar `SounderGlow.clearance` away from the Expand
  /// glow (V25). REQ-LOOK-4, REQ-LOOK-7, REQ-LOOK-34, REQ-LOOKAMEND-11,
  /// REQ-LOOKAMEND-12.
  Widget _narrowLayout({
    required Widget header,
    required Widget sentence,
    required Widget? guide,
    required Widget keyArea,
    required Widget bar,
    required List<Widget> below,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        const SizedBox(height: 16),
        if (guide != null) ...[guide, const SizedBox(height: 16)],
        sentence,
        keyArea,
        bar,
        const SizedBox(height: 16),
        ...below,
      ],
    );
  }
}
