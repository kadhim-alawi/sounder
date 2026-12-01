# Implementation Plan: first-run-guide

## Overview

This plan adds the Guide_Panel, the Letters_Panel and the faded disabled Expand_Button to the Key_Screen, as described in `design.md`. It is kept small because this is the last feature before the freeze. The order is:

1. Task 1 adds the pure Dart step logic in `app/lib/compose/` and its three mandatory `kiri_check` properties.
2. Task 2 adds the Guide_Store and the new Key_Screen state and controller methods.
3. Task 3 adds the Guide_Panel, Target_Row and Letters_Panel widgets, with the mandatory Letters_Panel widget test.
4. Task 4 changes the Action_Bar (Guide, Letters, faded Expand), including the D8 approval gate and the G10 test change.
5. Task 5 wires everything into `key_screen.dart` and applies the G11 fix to existing Key_Screen tests.
6. Task 6 is the checkpoint. Task 7 records the timed walkthrough after the user deploys.

Conventions for every task:

- Change no file under `packages/morse_core/` or `worker/`. Add no package to `app/pubspec.yaml` (REQ-GUIDETEST-6).
- Every test description begins with its requirement IDs and a colon, for example `REQ-GUIDETEST-1, REQ-GUIDE-8: ...`. Every new public declaration has a doc comment citing at least one requirement ID (REQ-GUIDETEST-5).
- Every Guide_Store mock lives under `app/test/` and its class name begins with `Mock` (REQ-GUIDETEST-5).
- Nothing prints, `debugPrint`s or logs a Sentence, word, Candidate or typed text. `GuideStep.toString` omits the word.
- No timer, no clock and no Flutter import in `app/lib/compose/` (REQ-GUIDE-9, enforced by the existing REQ-COMPOSE-1 source rule). Do not add tests to `app/test/source_rules_test.dart`.
- Existing tests change only in the ways REQ-GUIDETEST-6 lists. If an existing test needs any other change, or if the change is the D8 `_pumpBar` edit and the user has not approved it, stop work on that test and ask the user (REQ-GUIDETEST-10). Every existing test file touched, and every approval outcome, is recorded in `.kiro/evidence/LOG.md`.
- Use the dart MCP server (roots `app/` and `packages/morse_core/`) for the analyzer and tests where it works; otherwise run `cd app && flutter test` in the shell and say so.
- A task is done only when its cited tests pass.

## Tasks

- [x] 1. Add the guide step logic and its properties
  - [x] 1.1 Create `app/lib/compose/guide_step.dart` and `app/lib/compose/code_glyphs.dart`
    - `guide_step.dart`: `guideTarget`, `guideWords`, `matchedCount`, the sealed `GuideStep` with `GuideStepNumber` and `GuideHint` (value `==` and `hashCode`; `toString` without the word), `guideStep({sentence, candidateCount, success})` with the six ordered rules of the design, and `guideLineText` returning the exact REQ-GUIDE-10 strings
    - `guideWords` keeps the Placeholder `□` for an Unknown_Letter_Item, as `sentenceText` shows it; a sixth word is a mismatch (G2)
    - `code_glyphs.dart`: `codeGlyphs(code)` as `partialGlyphs(code).split('').join(' ')` and `codeWords(code)` giving `dot`/`dash` words (G7)
    - Imports only `package:morse_core/morse_core.dart` and `sentence_text.dart`; no Flutter, clock, timer or I/O
    - No `lib/` literal equals `I want some water please` on its own (G12, REQ-APPTEST-4)
    - _Requirements: REQ-GUIDE-8, REQ-GUIDE-9, REQ-GUIDE-10, REQ-GUIDE-11, REQ-LETTERS-2, REQ-LETTERS-4_

  - [x] 1.2 Write Property 1 in `app/test/guide_properties_test.dart`
    - **Property 1: The step never decreases while only correct letters are added**
    - Create `app/test/support/guide_arbitraries.dart` with the design's generators, built to meet their preconditions with no `filter`
    - `kiri_check` `forAll`, seed `801003`, `maxExamples: 200`, tag comment `// Feature: first-run-guide, Property 1: ...`
    - **Validates: Requirements 6.1, 2.1** (REQ-GUIDETEST-1 clause a, REQ-GUIDE-8)

  - [x] 1.3 Write Property 2 in `app/test/guide_properties_test.dart`
    - **Property 2: A wrong word always yields the hint with its decoded text**
    - k from 0 to 5 matching words, then one wrong word from letters and `□`; assert `GuideHint(expectedWord)` with success clear
    - Seed `802003`, `maxExamples: 200`, tag comment as above
    - **Validates: Requirements 6.1, 2.1** (REQ-GUIDETEST-1 clause b, REQ-GUIDE-8)

  - [x] 1.4 Write Property 3 in `app/test/guide_properties_test.dart`
    - **Property 3: The step is a pure function of state**
    - General Sentence generator (letters, Unknown_Letter_Items, Word_Spaces), `integer(min: 0, max: 4)`, `boolean()`; two calls and a separately built equal input give equal results
    - Seed `803003`, `maxExamples: 200`, tag comment as above
    - **Validates: Requirements 6.1, 2.2, 2.7** (REQ-GUIDETEST-1 clause c, REQ-GUIDE-9, REQ-GUIDE-14)

  - [x] 1.5 Write example tests in `app/test/guide_step_test.dart`
    - `guideLineText` for steps 1 to 5 equals the exact REQ-GUIDE-10 strings; a hint reads `That was <x>. Press Undo and try again.`
    - The design's guide-words table rows (`IW`, `I □`, a sixth word) give the listed steps
    - `codeGlyphs('.--')` is `· – –` and `codeWords('.--')` is `dot dash dash`
    - _Requirements: REQ-GUIDE-8, REQ-GUIDE-10, REQ-LETTERS-4_

- [x] 2. Add the Guide_Store and the controller state
  - [x] 2.1 Create `app/lib/store/guide_store.dart` and `app/test/support/mock_guide_store.dart`
    - `GuideStore` interface (`isSeen`, `markSeen`) and `SharedPreferencesGuideStore` with key `sounder.guide_seen`, creating `SharedPreferencesAsync` lazily as `SharedPreferencesNoticeStore` does
    - Stores only the one boolean; no logging (REQ-FAIL-4 source rule)
    - `MockGuideStore({bool seen = false, bool throwOnRead = false, bool throwOnWrite = false})` that counts `markSeen` calls, following `MockNoticeStore`
    - _Requirements: REQ-GUIDE-1, REQ-GUIDE-2, REQ-GUIDE-4, REQ-GUIDE-5, REQ-GUIDETEST-5_

  - [x] 2.2 Extend `key_screen_state.dart` and `key_screen_controller.dart`
    - `KeyScreenState`: `guideVisible`, `guideSuccess`, `lettersVisible`, each defaulting to `false` in the constructor and `copyWith`
    - Controller: `guideStoreProvider`; `unawaited(_loadGuideSeen())` in `build()`, which only ever shows the panel (D3); `openGuide()` sets `guideVisible: true, guideSuccess: false` and writes nothing; `closeGuide()` hides the panel and writes Guide_Seen in the background, dropping any error (D4); `toggleLetters()`
    - `choose(n)`: compute `wasTarget` before the speech `await`; set `guideSuccess` only on `SpeechResult.completed` (D5, G4)
    - No other controller method changes
    - _Requirements: REQ-GUIDE-1, REQ-GUIDE-2, REQ-GUIDE-3, REQ-GUIDE-4, REQ-GUIDE-6, REQ-GUIDE-7, REQ-GUIDE-12, REQ-GUIDE-14, REQ-LETTERS-1_

- [x] 3. Add the panel widgets
  - [x] 3.1 Create `app/lib/ui/guide_panel.dart` and `app/lib/ui/target_row.dart`
    - `GuidePanel(step, matched, onClose)`: bordered container, no barrier; Guide_Line in `Semantics(liveRegion: true)` at 24 px; `TargetRow`; one `FilledButton` with `sounderButtonStyle()` labelled `Close` in step 5 and `Skip guide` otherwise
    - `TargetRow(matched)`: five cells with the letter at 32 px, `codeGlyphs` at 24 px, `✓` / `next` / empty status, 3 px border on the next cell and 1 px on others, and a semantic label `'<letter>: <code words>, done'` or `', next'`
    - Colours from `SounderColors` only
    - _Requirements: REQ-GUIDE-10, REQ-GUIDE-11, REQ-GUIDE-13, REQ-GUIDE-16, REQ-GUIDE-17, REQ-GUIDE-18, REQ-GUIDE-19_

  - [x] 3.2 Create `app/lib/ui/letters_panel.dart`
    - `Wrap` of 26 entries `A` to `Z` read from `CodeTable().codes` at run time, filtered to single letters and sorted; each `Text('$letter  ${codeGlyphs(code)}')` at 24 px with `ValueKey('letters-$letter')` and `Semantics(label: '$letter: ${codeWords(code)}', excludeSemantics: true)`
    - _Requirements: REQ-LETTERS-2, REQ-LETTERS-4, REQ-GUIDE-16_

  - [x] 3.3 Write the Letters_Panel widget test in `app/test/letters_panel_test.dart`
    - Pump `LettersPanel`; assert exactly 26 entries, `A` to `Z` in order, each showing `codeGlyphs(CodeTable().codes[letter]!)` and carrying the label `'<letter>: <code words>'`
    - _Requirements: REQ-GUIDETEST-2, REQ-LETTERS-2, REQ-LETTERS-4_

- [x] 4. Change the Action_Bar
  - [x] 4.1 Add Guide and Letters to `app/lib/ui/action_bar.dart`, gated on D8 approval
    - **Before editing anything in this task, check `.kiro/evidence/LOG.md` for the user's D8 approval. If it is not recorded, stop and ask the user whether `_pumpBar` in `app/test/action_bar_test.dart` may pass two no-op callbacks `onGuide` and `onLetters`. Record the answer in `.kiro/evidence/LOG.md`. If the user declines, stop this task and report; do not choose a workaround alone**
    - `ActionBar`: required `onGuide` and `onLetters`; `Guide` and `Letters` buttons after Expand with the shared style; Expand wrapped in `Opacity(opacity: expandEnabled ? 1.0 : 0.5)` with `onPressed: null` while disabled; doc comment drops the E17 "same colours" wording and cites REQ-DISABLED-1 to REQ-DISABLED-3
    - `app/lib/ui/key_screen.dart`: pass `onGuide: controller.openGuide` and `onLetters: controller.toggleLetters` so the app still compiles
    - `app/test/action_bar_test.dart`, after approval only: `_pumpBar` passes the two no-op callbacks, and the `REQ-TOKENS-4` label-order test expects `['Speak','Undo','Clear','Expand','Guide','Letters']`. No other line changes
    - Record both test edits in `.kiro/evidence/LOG.md`
    - _Requirements: REQ-GUIDE-15, REQ-GUIDE-17, REQ-DISABLED-1, REQ-DISABLED-2, REQ-GUIDETEST-6, REQ-GUIDETEST-10_

  - [x] 4.2 Replace the disabled-Expand colour assertions and add the disabled-Expand widget test in `app/test/action_bar_test.dart` (G10)
    - In the `REQ-TOKENS-2: a disabled Expand ignores taps and keeps its colours` test (about lines 61 to 75), replace only the two colour assertions (the `SounderColors.released` / `SounderColors.text` pair and the equality with Clear) with: the Expand_Button's `Opacity` is 0.5; it is exposed as a disabled button labelled `Expand`; the 7:1 exemption applies only to the disabled Expand_Button (every other button keeps `sounderButtonStyle()` colours at full opacity). Keep the not-enabled and ignored-tap checks. Update the description to cite `REQ-DISABLED-1, REQ-DISABLED-2, REQ-DISABLED-3` in place of "keeps its colours"
    - Add a new test: with Expand disabled the `Opacity` is 0.5 and semantics show `isEnabled: false`; with Expand enabled the `Opacity` is 1.0 and semantics show `isEnabled: true`, label `Expand` in both
    - Record the G10 change in `.kiro/evidence/LOG.md`: file, test name, removed assertions, replacing checks, and that the user approved it in the requirements (G10)
    - _Requirements: REQ-GUIDETEST-3, REQ-GUIDETEST-8, REQ-DISABLED-1, REQ-DISABLED-2, REQ-DISABLED-3_

- [x] 5. Wire the panels into the Key_Screen
  - [x] 5.1 Show the panels in `app/lib/ui/key_screen.dart`
    - Own a `FocusNode _rootFocus` for the root `Focus` (still `autofocus: true`); `_onKeyEvent` unchanged
    - Compute `guideWords` and `guideStep` in `build`; while `guideVisible`, show `GuidePanel` between PartialDisplay and OnScreenKey; while `lettersVisible`, show `LettersPanel` right after the ActionBar
    - `_closeGuide()` calls `controller.closeGuide()` then `_rootFocus.requestFocus()`
    - _Requirements: REQ-GUIDE-3, REQ-GUIDE-7, REQ-GUIDE-10, REQ-GUIDE-11, REQ-GUIDE-14, REQ-LETTERS-1, REQ-LETTERS-3_

  - [x] 5.2 Apply the G11 fix to existing Key_Screen widget tests
    - Run `cd app && flutter test`. For each existing test that fails only because the Guide_Panel now shows, add `guideStoreProvider.overrideWithValue(MockGuideStore(seen: true))` to its `ProviderScope` overrides and the needed import. Change no assertion, expected value or other line of test code
    - If an existing test fails for any other reason, or would need any other change, stop, do not edit it, and ask the user (REQ-GUIDETEST-10)
    - List every existing test file touched in `.kiro/evidence/LOG.md`, with the reason, or record that none needed the fix
    - _Requirements: REQ-GUIDETEST-6, REQ-GUIDETEST-9, REQ-GUIDETEST-10_

  - [x] 5.3 Write the optional guide widget tests in `app/test/guide_panel_test.dart`
    - Guide_Panel shown on the first visit (not-seen `MockGuideStore`); Skip guide and Close each calling `markSeen`; a throwing `MockGuideStore` showing the panel; the Guide_Button reopening it and clearing Guide_Success; step 5 showing `Close`; Target_Row ticks and `next` for matched 0 to 5; the Guide_Line node is a live region; Space still keys while either panel is shown
    - Their absence does not block the freeze (REQ-GUIDETEST-7)
    - _Requirements: REQ-GUIDETEST-4, REQ-GUIDE-1, REQ-GUIDE-2, REQ-GUIDE-3, REQ-GUIDE-6, REQ-GUIDE-7, REQ-GUIDE-13, REQ-GUIDE-19, REQ-LETTERS-3_

- [x] 6. Checkpoint - Ensure all tests pass
  - Run `cd app && flutter test` once (no watch mode). All tests pass, including `source_rules_test.dart` and the three `first-run-guide` properties
  - Run `git diff --stat -- packages/morse_core worker` and `git status --porcelain -- packages/morse_core worker` and confirm both are empty. Optionally run `cd packages/morse_core && dart test` and `cd worker && npm test` to confirm they still pass
  - Confirm `.kiro/evidence/LOG.md` records the D8 approval outcome, the G10 change and every existing test file touched under G11
  - Ensure all tests pass, ask the user if questions arise.
  - _Requirements: REQ-GUIDETEST-6, REQ-GUIDETEST-7, REQ-GUIDETEST-8, REQ-GUIDETEST-9, REQ-GUIDETEST-10_

- [x] 7. Record the timed 2-minute walkthrough in `.kiro/evidence/`
  - This task waits for the user. After the feature is deployed, the user does one timed walkthrough on the hosted app, from first load with cleared site storage to a Candidate spoken by step 4, and gives the agent the press count and the time
  - The agent records only what the user provides, in a new file `.kiro/evidence/first-run-guide-walkthrough.md`: date, browser, press count against the 18-action budget, time taken, and whether it is under 2 minutes
  - State that the walker is a developer, so the result checks the flow and press budget, not a first-time visitor (G13)
  - _Requirements: REQ-GUIDE-20_

## Notes

- Tasks marked with `*` are optional and can be skipped for the freeze build (REQ-GUIDETEST-7). The three properties (1.2 to 1.4), the Letters_Panel test (3.3) and the disabled-Expand test (4.2) are mandatory.
- Task 4.1 must not edit `_pumpBar` until the user's D8 approval is recorded in `.kiro/evidence/LOG.md`.
- Task 7 depends on a user deploy and walkthrough. The agent does not run it itself.

## Task Dependency Graph

```json
{
  "waves": [
    { "id": 0, "tasks": ["1.1", "2.1"] },
    { "id": 1, "tasks": ["1.2", "1.5", "2.2", "3.2"] },
    { "id": 2, "tasks": ["1.3", "3.1", "3.3"] },
    { "id": 3, "tasks": ["1.4", "4.1"] },
    { "id": 4, "tasks": ["4.2"] },
    { "id": 5, "tasks": ["5.1"] },
    { "id": 6, "tasks": ["5.2"] },
    { "id": 7, "tasks": ["5.3"] },
    { "id": 8, "tasks": ["6"] },
    { "id": 9, "tasks": ["7"] }
  ]
}
```
