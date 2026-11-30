# Design Document: first-run-guide

## Overview

`first-run-guide` adds three small things to the existing Key_Screen in `app/lib/`:

1. A Guide_Panel above the On_Screen_Key that walks a first-time visitor through keying `I W S W P`, pressing Expand and choosing a Candidate.
2. A Letters_Panel below the Action_Bar that lists `A` to `Z` with their codes.
3. A disabled Expand_Button drawn at opacity 0.5 and exposed as disabled.

The design adds one pure Dart function for the guide step, one store, three widgets, three state fields and four controller methods. It changes no file under `packages/morse_core/` or `worker/`, adds no package, and adds no timer.

### Research findings

These were checked against the code and the packages resolved in `app/`, using the dart MCP server (roots `app/` and `packages/morse_core/` registered) for pub.dev and package source lookups.

- **Key_Screen structure.** `app/lib/ui/key_screen.dart` builds one `Column`: SentenceDisplay, PartialDisplay, OnScreenKey, ActionBar, then the expansion area. All screen state is one immutable `KeyScreenState` published by `KeyScreenController` (`NotifierProvider`, Riverpod 3.5). The Guide_Panel and Letters_Panel slot into this column; the new flags join `KeyScreenState`.
- **Words of the Sentence.** `sentenceTokens` in `app/lib/compose/sentence_tokens.dart` already splits the Sentence into maximal runs of non-Word_Space items (E16). It drops Unknown_Letter_Items from the word text, so the guide needs its own split that keeps the Placeholder `□` (from `sentence_text.dart`) for the Guide_Hint (G2).
- **Choosing a Candidate.** `KeyScreenController.choose(n)` awaits `SpeechService.speak` and switches on `SpeechResult.completed / failed / superseded`. Guide_Success is set on the `completed` branch (G4).
- **Startup storage read.** The controller reads the Notice_Acceptance once in `build()` with `unawaited(_loadAcceptance())`, catching every error. `SharedPreferencesNoticeStore` creates `SharedPreferencesAsync` lazily because its constructor throws `StateError` without a platform implementation, as in widget tests. The Guide_Store copies this pattern, so in existing widget tests the read fails and the Guide_Panel shows. That is the G11 case.
- **Disabled Expand today.** `ActionBar` passes `onPressed: null` to a `FilledButton` with `sounderButtonStyle()`, whose colours are all `WidgetStatePropertyAll`, so the disabled button looks enabled (E17). A `FilledButton` with `onPressed: null` already reports `hasEnabledState: true, isEnabled: false` to semantics. REQ-DISABLED-2 therefore needs no extra code. REQ-DISABLED-1 needs an `Opacity(opacity: 0.5)` wrapper, which fades background, border and label together and keeps size and position.
- **Glyphs.** `partialGlyphs` in `sentence_text.dart` maps `.` to `·` and `-` to `–` with no separator. G7 needs single spaces between glyphs, so a small helper builds on `partialGlyphs`.
- **Code_Table.** `CodeTable().codes` is an unmodifiable map from `'A'`..`'Z'` (plus digits and punctuation) to `.`/`-` strings, exported by `package:morse_core/morse_core.dart`. The Letters_Panel and Target_Row read it at run time.
- **Screen-reader announcement.** Flutter's `Semantics(liveRegion: true)` makes the node a live region, so the web engine marks it `aria-live` and announces a changed label. `SemanticsService.announce` is deprecated in the resolved Flutter in favour of `SemanticsService.sendAnnouncement(FlutterView, String, TextDirection)`. The live region is simpler and needs no call per change, so it is used for REQ-GUIDE-19.
- **kiri_check.** pub.dev reports 1.4.0 as the latest version, which matches `kiri_check: ^1.4.0` in `app/pubspec.yaml`. The API used here was checked in the package source: `property`, `forAll(arb, body, maxExamples:, seed:, onFalsify:)`, `integer`, `boolean`, `constant`, `list`, `combine2`/`combine3`, `oneOf`, and `Arbitrary.map` / `flatMap`. Existing tests use seeds `(200+N)*1000+3` (key-screen) and `(600+N)*1000+3` (shorthand-expansion); the Worker uses `70N007`. This feature uses `(800+N)*1000+3`.
- **Source rules.** `app/test/source_rules_test.dart` scans every file in `lib/compose/` for Flutter imports, clocks and timers (REQ-COMPOSE-1), and every file in `lib/store/` for logging (REQ-FAIL-4). New files there are covered with no test change. Its REQ-CI-2 test asserts it has exactly six tests of its own, so no test is added to that file.
- **Focus.** Space reaches the Morse handler only through the root `Focus` in `KeyScreen`. If a keyboard-focused button is removed from the tree, focus can fall back to the route's `FocusScope`, which is above the root `Focus`, and Space would stop working. Skip guide and Close remove themselves, so the Key_Screen returns focus to the root node after closing the guide.

### Decisions

- **D1. Guide state lives in `KeyScreenState`.** Three booleans are added: `guideVisible`, `guideSuccess`, `lettersVisible`. Guide_Success must be set inside `choose()`, which the controller owns, and all Key_Screen state is already one snapshot. A second notifier would need to watch the first, which costs more than three fields.
- **D2. The Guide_Step is computed in `build`, never stored.** `KeyScreen.build` calls `guideStep(sentence, candidates.length, guideSuccess)` on each rebuild. The step therefore cannot drift from the state (REQ-GUIDE-14), and the step changes only when one of its three inputs changes.
- **D3. The startup read only ever shows the panel.** `_loadGuideSeen` sets `guideVisible = true` when the read returns `false` or throws, and does nothing when it returns `true`. A late read cannot hide a panel that the Guide_Button opened (G6).
- **D4. Skip guide and Close share one method.** `closeGuide()` hides the panel and writes Guide_Seen in the background. A failed write is ignored (REQ-GUIDE-4).
- **D5. Guide_Success is checked against the Sentence at choose time.** `choose()` records whether the words equal the Guide_Target before it awaits speech. On `completed` it sets `guideSuccess` if that was true (REQ-GUIDE-12).
- **D6. Letters_Panel visibility is screen state.** `lettersVisible` is not stored. Each visit starts with the panel hidden.
- **D7. Opacity, not new colours.** The disabled Expand_Button keeps `sounderButtonStyle()` and is wrapped in `Opacity(opacity: expandEnabled ? 1.0 : 0.5)`. The palette in `SounderColors` is unchanged, so `colors_test.dart` is untouched.
- **D8. New Action_Bar callbacks are required.** `ActionBar` gains `required onGuide` and `required onLetters`. In `app/test/action_bar_test.dart`, the `_pumpBar` helper must pass two no-op callbacks, and the layout test's expected label list gains `'Guide', 'Letters'`. This design treats both edits as "adding Guide and Letters to the Action_Bar layout tests" (REQ-GUIDETEST-6). Both are recorded in `.kiro/evidence/LOG.md`. If the user reads that clause more narrowly, work on that test stops under REQ-GUIDETEST-10.

## Architecture

```mermaid
flowchart TD
  subgraph compose["lib/compose (pure Dart)"]
    GS["guide_step.dart<br/>guideWords, matchedCount, guideStep"]
    CG["code_glyphs.dart<br/>codeGlyphs, codeWords"]
  end
  subgraph store["lib/store"]
    GST["guide_store.dart<br/>GuideStore, SharedPreferencesGuideStore"]
  end
  subgraph ui["lib/ui"]
    KS["key_screen.dart"]
    KSC["key_screen_controller.dart<br/>+ guideStoreProvider<br/>+ openGuide, closeGuide, toggleLetters"]
    KSS["key_screen_state.dart<br/>+ guideVisible, guideSuccess, lettersVisible"]
    GP["guide_panel.dart"]
    TR["target_row.dart"]
    LP["letters_panel.dart"]
    AB["action_bar.dart<br/>+ Guide, Letters, Opacity on Expand"]
  end
  MC["morse_core CodeTable"]
  KSC --> GST
  KSC --> KSS
  KSC --> GS
  KS --> KSC
  KS --> GS
  KS --> GP
  KS --> LP
  KS --> AB
  GP --> TR
  TR --> CG
  LP --> CG
  TR --> MC
  LP --> MC
```

### Screen layout

The Column order in `KeyScreen.build` becomes:

1. SentenceDisplay
2. PartialDisplay
3. **GuidePanel** (only while `guideVisible`)
4. OnScreenKey
5. ActionBar: Speak, Undo, Clear, Expand, Guide, Letters
6. **LettersPanel** (only while `lettersVisible`)
7. Expansion area (unchanged: Tokens_Message, Expansion_Notice, Thinking_Indicator, Failure_Message, Candidate_List)

The Sentence and the Partial_Sequence never move. The On_Screen_Key moves only when the Guide_Panel opens or closes, or when the Guide_Line wraps differently (G3). The Letters_Panel is below every element that a key press changes, so opening it moves nothing above it (G8). The Fallback_View stays the top layer of the `Stack`.

### Guided flow

```mermaid
sequenceDiagram
  actor V as Visitor
  participant KS as KeyScreen
  participant C as KeyScreenController
  participant G as GuideStore
  participant S as SpeechService
  KS->>C: build()
  C->>G: isSeen()
  G-->>C: false / throws
  C->>KS: guideVisible = true
  Note over KS: step 1
  V->>KS: key I, word gap
  Note over KS: step 2, I ticked
  V->>KS: key W S W P (word gap after each)
  Note over KS: step 3
  V->>KS: Expand (first visit: notice, then Send)
  C-->>KS: candidates
  Note over KS: step 4
  V->>KS: 1
  KS->>C: choose(1)
  C->>S: speak(candidate)
  S-->>C: completed
  C->>KS: guideSuccess = true
  Note over KS: step 5, Close
  V->>KS: Close
  KS->>C: closeGuide()
  C->>G: markSeen()
```

## Components and Interfaces

### `app/lib/compose/guide_step.dart` (new, pure Dart)

No Flutter import, no clock, no timer, no I/O (REQ-GUIDE-9; enforced by the existing REQ-COMPOSE-1 source rule, which scans all of `lib/compose/`). Imports `package:morse_core/morse_core.dart` and `sentence_text.dart`.

```dart
/// The Guide_Target letters, in order. REQ-GUIDE-8, REQ-GUIDE-11.
const List<String> guideTarget = ['I', 'W', 'S', 'W', 'P'];

/// The words of [sentence]: maximal runs of non-Word_Space items, each as
/// shown in the Sentence (Letter_Item character, Placeholder for an
/// Unknown_Letter_Item). G2. REQ-GUIDE-8.
List<String> guideWords(List<DecodedItem> sentence);

/// Number of leading words equal to the Guide_Target letter at the same
/// position, 0 to 5. REQ-GUIDE-11.
int matchedCount(List<String> words);

/// The Step_Function. REQ-GUIDE-8, REQ-GUIDE-9, REQ-GUIDE-10.
GuideStep guideStep({
  required List<DecodedItem> sentence,
  required int candidateCount,
  required bool success,
});

/// Base of the Guide_Step value. Value equality. REQ-GUIDE-8.
sealed class GuideStep { const GuideStep(); }

/// Step 1 to 5. REQ-GUIDE-8.
final class GuideStepNumber extends GuideStep {
  const GuideStepNumber(this.number); // 1..5
  final int number;
}

/// The Guide_Hint for the first word that does not match. REQ-GUIDE-8.
final class GuideHint extends GuideStep {
  const GuideHint(this.word);
  final String word;
}

/// The exact Guide_Line text for [step]. REQ-GUIDE-10.
String guideLineText(GuideStep step);
```

`guideStep` rules, in order (REQ-GUIDE-8):

1. `success` → step 5.
2. `words` equals `guideTarget` and `candidateCount > 0` → step 4.
3. `words` equals `guideTarget` → step 3.
4. `matchedCount(words) < words.length` → `GuideHint(words[matchedCount])`. This includes a sixth word, because `matchedCount` is at most 5 (G2).
5. `words` is empty → step 1.
6. Otherwise → step 2.

`guideLineText` returns the REQ-GUIDE-10 strings exactly, and `'That was $word. Press Undo and try again.'` for a hint. `GuideStepNumber` and `GuideHint` implement `==` and `hashCode`. `toString` returns only the step number or `GuideHint`, never the word, so no decoded text reaches test output or logs.

### `app/lib/compose/code_glyphs.dart` (new, pure Dart)

```dart
/// [code] (`.` and `-`) as K9 glyphs separated by single spaces, e.g.
/// `.--` → `· – –`. G7. REQ-GUIDE-11, REQ-LETTERS-2.
String codeGlyphs(String code);

/// [code] as words for semantic labels, e.g. `.--` → `dot dash dash`.
/// REQ-LETTERS-4, REQ-GUIDE-18.
String codeWords(String code);
```

`codeGlyphs` is `partialGlyphs(code).split('').join(' ')`, which reuses the existing glyph mapping.

### `app/lib/store/guide_store.dart` (new)

Same pattern as `notice_store.dart` (REQ-GUIDE-5):

```dart
abstract interface class GuideStore {
  /// Whether Guide_Seen is stored. May throw. REQ-GUIDE-1, REQ-GUIDE-2.
  Future<bool> isSeen();
  /// Stores Guide_Seen. May throw. REQ-GUIDE-3, REQ-GUIDE-4.
  Future<void> markSeen();
}

final class SharedPreferencesGuideStore implements GuideStore {
  SharedPreferencesGuideStore({SharedPreferencesAsync? preferences});
  /// Separate from SharedPreferencesNoticeStore.acceptedKey. REQ-GUIDE-5.
  static const String seenKey = 'sounder.guide_seen';
  // isSeen: getBool(seenKey) ?? false; markSeen: setBool(seenKey, true).
}
```

The store holds only one boolean. It never receives the Sentence, a Candidate or typed text, and nothing in it prints or logs (the REQ-FAIL-4 source rule already scans `lib/store/`).

### `app/lib/ui/key_screen_state.dart` (changed)

Three new fields, each defaulting to `false` in the constructor and `copyWith`. Existing callers and `key_screen_state_test.dart` need no change.

| Field | Meaning | REQ |
|---|---|---|
| `guideVisible` | Guide_Panel shown | REQ-GUIDE-1, -3, -6 |
| `guideSuccess` | Guide_Success latch (G4) | REQ-GUIDE-12, -6 |
| `lettersVisible` | Letters_Panel shown | REQ-LETTERS-1 |

### `app/lib/ui/key_screen_controller.dart` (changed)

- New provider, next to `noticeStoreProvider`:
  `final guideStoreProvider = Provider<GuideStore>((ref) => SharedPreferencesGuideStore());`
- `build()` also calls `unawaited(_loadGuideSeen())`.
- `_loadGuideSeen()`: `try { if (!await store.isSeen()) show(); } on Object { show(); }`, where `show()` is `if (ref.mounted) state = state.copyWith(guideVisible: true)`. A `true` result changes nothing (D3; REQ-GUIDE-1, REQ-GUIDE-2).
- `openGuide()`: `state = state.copyWith(guideVisible: true, guideSuccess: false)`. Writes nothing (REQ-GUIDE-6).
- `closeGuide()`: does nothing if the panel is hidden. Otherwise sets `guideVisible: false` and calls `unawaited(_storeGuideSeen())`, which catches and drops any error (REQ-GUIDE-3, REQ-GUIDE-4).
- `toggleLetters()`: flips `lettersVisible` (REQ-LETTERS-1).
- `choose(n)`: before the `await`, computes `final wasTarget = listEquals(guideWords(_session.sentence), guideTarget);`. In the `completed` branch it adds `guideSuccess: state.guideSuccess || wasTarget`. `failed` and `superseded` leave `guideSuccess` unchanged (REQ-GUIDE-12, G4).

`_publish`, `frame`, `undo`, `clear`, `expand`, `sendNotice`, `escape` and `arrowDown` do not change. `copyWith` carries the three new fields through them unchanged (REQ-GUIDE-7, REQ-LETTERS-3).

### `app/lib/ui/guide_panel.dart` (new)

```dart
class GuidePanel extends StatelessWidget {
  const GuidePanel({super.key, required this.step, required this.matched,
      required this.onClose});
  final GuideStep step;      // from guideStep(...)
  final int matched;         // matchedCount(guideWords(sentence))
  final VoidCallback onClose; // Skip guide or Close
}
```

The panel is a bordered `Container` with no barrier. It holds:

- **Guide_Line:** `Semantics(liveRegion: true, child: Text(guideLineText(step)))` at 24 px, `softWrap: true` (REQ-GUIDE-10, REQ-GUIDE-16, REQ-GUIDE-19).
- **Target_Row:** `TargetRow(matched: matched)`.
- **Guide_Control:** a `FilledButton` with `sounderButtonStyle()` (64 by 64 minimum) labelled `Close` when `step == GuideStepNumber(5)` and `Skip guide` otherwise (REQ-GUIDE-13, REQ-GUIDE-17).

The panel keeps the same three rows in every step (G3).

### `app/lib/ui/target_row.dart` (new)

`TargetRow({required int matched})` is a `Wrap` of five cells, one per `guideTarget[i]`. Each cell shows:

- the letter at 32 px;
- `codeGlyphs(CodeTable().codes[letter]!)` at 24 px;
- a status line: `✓` (U+2713) when `i < matched`, the text `next` when `i == matched`, or empty otherwise.

The current cell has a 3 px white border; other cells have a 1 px border. Done, next and pending therefore differ by text and border width, not by colour. Each cell is wrapped in `Semantics(label: '$letter: ${codeWords(code)}, done' | ', next' | '', excludeSemantics: true)` (REQ-GUIDE-11, REQ-GUIDE-16, REQ-GUIDE-18).

### `app/lib/ui/letters_panel.dart` (new)

`LettersPanel()` is a `Wrap` of 26 entries for `A` to `Z`. The letters come from the keys of `CodeTable().codes`, filtered to single ASCII letters and sorted. Each entry is a `Text('$letter  ${codeGlyphs(code)}')` at 24 px inside `Semantics(label: '$letter: ${codeWords(code)}', excludeSemantics: true)`. Colours come from `SounderColors` only, so REQ-A11Y-3 holds. Each entry has a `ValueKey('letters-$letter')` for the widget test (REQ-LETTERS-2, REQ-LETTERS-4, REQ-GUIDE-16).

### `app/lib/ui/action_bar.dart` (changed)

- New required callbacks `onGuide` and `onLetters`. Two `FilledButton`s labelled `Guide` and `Letters` come after Expand and use the same style (REQ-GUIDE-15, REQ-GUIDE-17).
- The Expand button is wrapped as `Opacity(opacity: expandEnabled ? 1.0 : 0.5, child: FilledButton(...))`. `onPressed: null` while disabled keeps the semantics disabled and the label `Expand` (REQ-DISABLED-1, REQ-DISABLED-2).
- The doc comment drops the E17 "same colours" wording and cites REQ-DISABLED-1 to REQ-DISABLED-3.

### `app/lib/ui/key_screen.dart` (changed)

- Owns a `FocusNode _rootFocus` and passes it to the root `Focus` (still `autofocus: true`). `_onKeyEvent` does not change, so every key behaves the same with or without either panel (REQ-GUIDE-7, REQ-LETTERS-3).
- In `build`: `final words = guideWords(state.sentence); final step = guideStep(...)`. While `state.guideVisible`, shows `GuidePanel(step:, matched: matchedCount(words), onClose: _closeGuide)` between PartialDisplay and OnScreenKey.
- `_closeGuide()` calls `controller.closeGuide()`, then `_rootFocus.requestFocus()`, so Space keeps reaching the Morse handler after the focused Skip guide or Close button is removed.
- ActionBar gets `onGuide: controller.openGuide` and `onLetters: controller.toggleLetters`. `LettersPanel` is shown right after the ActionBar while `state.lettersVisible`.

### Press budget

The guided flow is the one the requirements count: 15 switch presses, Expand, Send on the first-visit notice and one choice, which is 18 actions. The guide adds no press to that path. Opening the guide again or toggling Letters costs one activation each. Skip guide or Close costs one.

## Data Models

### Guide_Step

| Value | Condition (first match wins) | Guide_Line |
|---|---|---|
| `GuideStepNumber(5)` | `success` | `You did it. Sounder spoke a whole sentence from 5 letters.` |
| `GuideStepNumber(4)` | words == target, candidates > 0 | `Press 1 (or click a sentence) to speak it.` |
| `GuideStepNumber(3)` | words == target | `Now press Expand (or the Down arrow).` |
| `GuideHint(x)` | some word does not match; x = first such word | `That was x. Press Undo and try again.` |
| `GuideStepNumber(1)` | no words | `Tap Space (or the big key) quickly for a dot, hold it for a dash.` |
| `GuideStepNumber(2)` | otherwise (a non-empty matching prefix) | `Type the first letter of each word in 'I want some water please': I W S W P. Wait after each letter until it appears with a space.` |

No `lib/` literal equals `I want some water please` alone, so the REQ-APPTEST-4 source rule still passes (G12).

### Guide words

For the Sentence items, a word is a maximal run of non-Word_Space items. The word text joins each item as `sentenceText` shows it: the Letter_Item character, or `□` for an Unknown_Letter_Item. Examples:

| Sentence text | Words | Matched_Count | Step |
|---|---|---|---|
| `` | `[]` | 0 | 1 |
| `I ` | `[I]` | 1 | 2 |
| `IW` | `[IW]` | 0 | hint `IW` |
| `I W S W P ` | `[I,W,S,W,P]` | 5 | 3 (4 with candidates) |
| `I W S W P A` | `[I,W,S,W,P,A]` | 5 | hint `A` |
| `I □` | `[I,□]` | 1 | hint `□` |

### Browser storage

| Key | Value | Written by | Read by |
|---|---|---|---|
| `sounder.guide_seen` | `true` | Skip guide, Close | Key_Screen start |
| `sounder.expansion_notice_accepted` | `true` | (unchanged) | (unchanged) |

Nothing else is stored. Leaving mid-guide stores nothing (G5).

### KeyScreenState additions

`guideVisible: bool = false`, `guideSuccess: bool = false`, `lettersVisible: bool = false`.

## Correctness Properties

*A property is a characteristic or behavior that should hold true across all valid executions of a system — essentially, a formal statement about what the system should do. Properties serve as the bridge between human-readable specifications and machine-verifiable correctness guarantees.*

These three properties hold for the pure `guideStep` function in `app/lib/compose/guide_step.dart`. The widgets, the store and the controller are side-effecting and are covered by the widget and controller tests in the Testing Strategy, not by properties (see the prework classification).

### Property 1: The step never decreases while only correct letters are added

*For all* sequences built from an empty Sentence by appending the Guide_Target letters in order, each followed by a Word_Space and zero or more extra Word_Spaces, then a Candidate count that becomes non-zero only after all five letters, then Guide_Success set — the step number returned by `guideStep` for each input is greater than or equal to the step number for the previous input (the step never goes backwards).

**Validates: Requirements 6.1, 2.1**

Requirement IDs: REQ-GUIDETEST-1 (clause a), REQ-GUIDE-8

### Property 2: A wrong word always yields the hint with its decoded text

*For all* Sentences whose first k words (k from 0 to 5) equal the Guide_Target letters at those positions, followed by one word whose text is not the Guide_Target letter at position k, with Guide_Success clear — `guideStep` returns `GuideHint(x)` where x equals that word's text as shown in the Sentence.

**Validates: Requirements 6.1, 2.1**

Requirement IDs: REQ-GUIDETEST-1 (clause b), REQ-GUIDE-8

### Property 3: The step is a pure function of state

*For all* inputs `(sentence, candidateCount, success)`, calling `guideStep` twice on the same input, and once on an equal input built separately, returns equal results.

**Validates: Requirements 6.1, 2.2, 2.7**

Requirement IDs: REQ-GUIDETEST-1 (clause c), REQ-GUIDE-9, REQ-GUIDE-14

## Error Handling

- **Guide_Seen read fails (REQ-GUIDE-2).** `_loadGuideSeen` catches every error from `isSeen` and shows the Guide_Panel, the same as a `false` result. The error is not kept or logged.
- **Guide_Seen write fails (REQ-GUIDE-4).** `_storeGuideSeen` catches every error from `markSeen`. The panel still hides and no message is shown, so the next visit shows the guide again.
- **Late or racing read (D3).** Only a `false` or thrown read shows the panel; a `true` read does nothing. A read that finishes after the Guide_Button opened the panel cannot hide it, and one that finishes after Skip guide closed it cannot reopen it.
- **Unknown_Letter_Item in a word.** `guideWords` keeps the Placeholder `□` in the word text, so a mis-keyed letter becomes a non-matching word and the hint shows `□` (G2). No exception is raised.
- **Speech failure or supersession during the guide.** `choose` leaves `guideSuccess` unchanged on `failed` and `superseded`; only `completed` can latch it (REQ-GUIDE-12). A speech failure still shows the Fallback_View as today.
- **No logging.** Neither the store, the step function nor the changed controller paths print, `debugPrint` or `log`; `GuideStep.toString` and `GuideHint.toString` omit the word. The REQ-FAIL-4 and REQ-GUIDE source rules already enforce this.

## Testing Strategy

### Property-based testing applies here

The Step_Function is pure, total and has a large structured input space, so property-based testing fits (prework: REQ-GUIDE-8, REQ-GUIDE-9, REQ-GUIDE-14). The widgets and store are rendering and side-effect code, so they use widget and controller example tests, not properties.

### Property tests — `app/test/guide_properties_test.dart` (new)

- Library: `kiri_check` `^1.4.0` (already a dev dependency; latest on pub.dev), the same library the key-screen and shorthand-expansion suites use. Not reimplemented.
- One `property(...)` per correctness property, each a single `forAll` with `maxExamples: 200` (≥ 100, REQ-GUIDETEST-1) and a fixed seed `(800 + N) * 1000 + 3`: Property 1 → `801003`, Property 2 → `802003`, Property 3 → `803003`.
- Each description begins with its REQ IDs and a colon, and each test carries the tag comment `// Feature: first-run-guide, Property N: <property text>` (REQ-GUIDETEST-5, REQ-APPTEST-5).
- `onFalsify` prints the counterexample and seed. Generated Sentences are synthetic `DecodedItem` lists, not user text; `GuideStep.toString` prints no word.
- Generators (in `app/test/support/guide_arbitraries.dart`, a new `Mock`-free support file) meet their preconditions by construction, with no `filter`:
  - **Property 1:** `integer(min: 0, max: 5)` letters taken, `list(constant(wordSpace))`-style extra Word_Spaces per letter via `integer(min: 0, max: 2)`, a Candidate count arbitrary that is 0 until all five letters are present then `integer(min: 1, max: 4)`, and a trailing `boolean()` for success. Build the ordered input list, then assert the step number is non-decreasing (`GuideHint` counts as step 2's position in the order; the generator only produces matching prefixes, so no hint arises here).
  - **Property 2:** `integer(min: 0, max: 5)` for k, then a wrong word drawn from letters and `□` that differs from the target letter at position k, assembled with Word_Spaces; assert `guideStep(...) == GuideHint(expectedWord)` with success clear.
  - **Property 3:** any `(sentence, candidateCount, success)` from a general Sentence generator (letters, Unknown_Letter_Items, Word_Spaces), `integer(min: 0, max: 4)`, `boolean()`; assert two calls and a separately built equal input give equal `GuideStep` values.

### Mandatory widget tests

- **`app/test/letters_panel_test.dart` (new), REQ-GUIDETEST-2:** pump `LettersPanel`; assert exactly 26 entries, `A` to `Z` in order, each showing `codeGlyphs(CodeTable().codes[letter]!)` and carrying the semantic label `'<letter>: <code words>'` (REQ-LETTERS-2, REQ-LETTERS-4).
- **`app/test/action_bar_test.dart` (changed), REQ-GUIDETEST-3:** a new test pumps the Action_Bar disabled and enabled and asserts the Expand_Button is wrapped in an `Opacity` of `0.5` when disabled and `1.0` when enabled, and is exposed as disabled vs enabled with the label `Expand` (REQ-DISABLED-1, REQ-DISABLED-2).

### Optional guide widget tests — `app/test/guide_panel_test.dart` (new), REQ-GUIDETEST-4

Not required for the freeze (REQ-GUIDETEST-7) but written if time allows: Guide_Panel shown on the first visit (not-seen `MockGuideStore`); Skip guide and Close each calling `markSeen`; a throwing `MockGuideStore` showing the panel again (REQ-GUIDE-2); the Guide_Button reopening it and clearing Guide_Success; step 5 showing `Close`; Target_Row ticks and `next` marker for matched 0..5; the Guide_Line `Semantics` node being a live region (REQ-GUIDE-19); and Space still keying while either panel is shown (REQ-GUIDE-7, REQ-LETTERS-3). A `MockGuideStore` is defined only under `app/test/`, with a name beginning with `Mock`, following `MockNoticeStore` (REQ-GUIDETEST-5).

### Example tests for the step strings

A small `guide_step_test.dart` (optional, grouped with the properties file or on its own) asserts `guideLineText` for steps 1 to 5 equals the exact REQ-GUIDE-10 strings and that a hint reads `That was <x>. Press Undo and try again.`, which the hint property does not pin down for the fixed step strings.

### Changes to existing tests (G10, G11)

- **G10 / REQ-GUIDETEST-8 — `app/test/action_bar_test.dart`.** In the `REQ-TOKENS-2` test, the two disabled-Expand colour assertions (the `SounderColors.released` / `SounderColors.text` pair and the equality with Clear) are replaced by the REQ-GUIDETEST-3 checks of REQ-DISABLED-1 and REQ-DISABLED-2 plus a check that the REQ-DISABLED-3 contrast exemption applies only to the disabled Expand_Button. The test keeps its not-enabled and ignored-tap assertions. The change is recorded in `.kiro/evidence/LOG.md`.
- **Action_Bar layout tests (REQ-GUIDETEST-6).** The `_pumpBar` helper passes no-op `onGuide` and `onLetters`, and the `REQ-TOKENS-4` label-order test expects `['Speak','Undo','Clear','Expand','Guide','Letters']`. This is the allowed "adding Guide and Letters to the Action_Bar layout tests" change and is recorded in `.kiro/evidence/LOG.md`.
- **G11 / REQ-GUIDETEST-9 — existing Key_Screen widget tests.** Any existing test that pumps the Key_Screen without overriding `guideStoreProvider` will see the Guide_Panel, because the real store's read fails in tests (not-seen). Such a test is fixed only by adding `guideStoreProvider.overrideWithValue(MockGuideStore(seen: true))` to its `ProviderScope` overrides (as `key_screen_test.dart` and `expansion_screen_test.dart` already override the notice store). No assertion, expected value or other line in that test changes. Every file touched this way is listed in `.kiro/evidence/LOG.md`.
- **REQ-GUIDETEST-10.** Any change to an existing test other than the three above stops work and asks the user for approval first; approved changes are listed in `.kiro/evidence/LOG.md`.

### Source rules (no new test in `source_rules_test.dart`)

`guide_step.dart` and `code_glyphs.dart` land in `lib/compose/`, so the REQ-COMPOSE-1 scan enforces no Flutter import, clock or timer (REQ-GUIDE-9). `guide_store.dart` lands in `lib/store/`, so the REQ-FAIL-4 scan enforces no logging. The REQ-CI-2 / REQ-APPTEST-5 scan requires every new test description to begin with its REQ IDs and a colon. `source_rules_test.dart` asserts it has exactly six of its own tests, so none is added there.

### Manual check — REQ-GUIDE-20 (G13)

One timed walkthrough on the hosted app, from first load with cleared site storage to a Candidate spoken by step 4, with the press count and the time, recorded in `.kiro/evidence/`. It must come in under 2 minutes. The walker is a developer, so this checks the flow and the press budget, not a user study.

### Commands

- Engine (must stay green, unchanged): `cd packages/morse_core && dart test`
- Worker (must stay green, unchanged): `cd worker && npm test`
- App: `cd app && flutter test`

A task is done only when its cited tests pass (REQ-GUIDETEST-6).

