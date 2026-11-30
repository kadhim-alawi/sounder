# Requirements Document

## Introduction

`first-run-guide` helps a first-time visitor with no Morse knowledge speak a sentence within 2 minutes. An inline Guide_Panel above the On_Screen_Key walks the visitor through keying `I W S W P`, choosing Expand and speaking a Candidate. A Letters_Panel lists the codes for `A` to `Z`. The disabled Expand button is made to look and read as disabled.

This is the last feature before the freeze on Nov 29, 2026, so it is kept small. It reuses the key-screen and shorthand-expansion code in `app/lib/` and changes no file in `packages/morse_core/` or `worker/`.

Press budget of the guided flow: 15 switch presses for the five letters (`I` 2, `W` 3, `S` 3, `W` 3, `P` 4), plus Expand, Send on the first-time Expansion_Notice, and one choice: 18 actions in total. Spelling `I want some water please` letter by letter in Spell mode takes 44 switch presses.

Every acceptance criterion has an ID in the project style. Areas: `REQ-GUIDE-n` (Guide_Panel, steps and storage), `REQ-LETTERS-n` (Letters_Panel), `REQ-DISABLED-n` (disabled Expand), `REQ-GUIDETEST-n` (tests and scope). None of these reuse an area name from the earlier specs. Tests and doc comments cite these IDs.

### Decisions and assumptions

These points were not fixed by the request. Each is a recorded decision, flagged for review.

- **G1. Target row from step 1.** The request puts the target letters and their codes in step 2. This spec shows the Target_Row in every step, so the visitor sees what to key before the first letter appears. Step 1 shows while the Sentence has no words; step 2 shows from the first word on.
- **G2. Words and matching.** A word is a maximal run of non-Word_Space Decoded_Items, as in shorthand-expansion E16. Word i matches when its text is exactly Guide_Target letter i. A Sentence word beyond the fifth is a mismatch. The Guide_Hint names the first word that does not match, as it is shown in the Sentence (a Placeholder for an Unknown_Letter_Item). Because a word ends only at a Word_Space, `IW` keyed without a word gap is one word and gives the hint `That was IW. Press Undo and try again.`
- **G3. The hint replaces the step line.** When a word does not match, the Guide_Hint is shown in place of the step text, so the Guide_Panel keeps the same rows in every step and the On_Screen_Key moves only when the panel opens or closes, or when a longer text wraps at a narrow width.
- **G4. Step 5 is latched.** Step 5 depends on Guide_Success: a Candidate chosen while the Sentence's words are exactly the Guide_Target, for which the Speech_Service reports `completed`. Guide_Success stays set after the Sentence changes, so the closing message stays until the visitor closes it (product principle 3). Guide_Success is cleared when the Guide button opens the Guide_Panel. A failed or superseded speech sets nothing.
- **G5. Seen-state is stored only by Skip guide and Close.** Leaving the page mid-guide stores nothing, so the guide shows again on the next visit. The Guide button stores nothing.
- **G6. Startup read.** Guide_Seen is read once when the Key_Screen starts. The Guide_Panel is hidden until that read ends, and appears once if the read reports not seen or fails. This one change without a user action is added to key-screen REQ-KEY-12, like shorthand-expansion E23.
- **G7. Glyphs.** Dits and dahs are shown with the key-screen K9 glyphs `·` (U+00B7) and `–` (U+2013), separated by single spaces, for example `W · – –`. The request wrote `—` (U+2014); the K9 glyphs are used for consistency with the Partial_Sequence.
- **G8. Letters_Panel placement.** The Letters_Panel is shown below the action bar, before the shorthand-expansion area, so opening it never moves the Sentence, the Partial_Sequence or the On_Screen_Key.
- **G9. Expansion_Notice inside the guide.** On the first visit, step 3's Expand opens the Expansion_Notice. A second ArrowDown or the Send button sends the request (shorthand-expansion E18). The guide stays on step 3 until Candidates are shown. No guide text is added for the notice.
- **G10. Conflict with an existing test (approved by the user).** The test `REQ-TOKENS-2: a disabled Expand ignores taps and keeps its colours` in `app/test/action_bar_test.dart` (about lines 61 to 75) checks that the disabled Expand button has the `SounderColors.released` and `SounderColors.text` colours and the same colours as Clear (shorthand-expansion E17). REQ-DISABLED-1 replaces that rule. Decision: the two colour assertions are replaced by the REQ-DISABLED-1, REQ-DISABLED-2 and REQ-DISABLED-3 checks: opacity 0.5, disabled semantics, and the 7:1 exemption applying only to the inactive Expand_Button. The checks that a disabled Expand is not enabled and ignores taps stay. The change is recorded in `.kiro/evidence/LOG.md` (REQ-GUIDETEST-8).
- **G11. Existing Key_Screen widget tests (one fix approved in advance).** Existing tests that pump the Key_Screen without overriding the Guide_Store will see the Guide_Panel, because a failed read counts as not seen. Decision: an existing test that breaks for this reason may override the Guide_Store provider with a `MockGuideStore` that reports Guide_Seen as stored. No assertion, expected value or other test code in that test may change. Any other change to an existing test needs the user's approval first: work stops and the user is asked. Every existing test file touched is listed in `.kiro/evidence/LOG.md` (REQ-GUIDETEST-9, REQ-GUIDETEST-10).
- **G12. Guide text in the build.** The step 2 text contains `I want some water please` inside a longer string. The text is shown, never spoken, and no `lib/` string literal equals that sentence on its own, so the shorthand-expansion source rule (REQ-APPTEST-4, task 12.6) still holds.
- **G13. The 2-minute goal is checked by hand.** One timed walkthrough on the hosted app, from first load with cleared storage to a spoken Candidate, is recorded in `.kiro/evidence/`. The person doing it is a developer, not a first-time visitor with no Morse knowledge, so the result is a check of the flow and the press budget, not a user study.

## Glossary

- **Key_Screen**, **Live_Decoder**, **On_Screen_Key**, **Partial_Sequence**, **Decoded_Item**, **Letter_Item**, **Unknown_Letter_Item**, **Word_Space**, **Composer**, **Sentence**, **Undo**, **Clear**, **Placeholder**, **Speak_Action**, **Speech_Service**, **Speech_Failure**, **Fallback_View**, **Repeat_Event**, **Deploy_Workflow**: As defined in the key-screen spec.
- **Expand_Action**, **Expansion_Notice**, **Notice_Acceptance**, **Candidate**, **Candidate_List**, **Candidate_Button**, **Tokens_Message**, **Failure_Message**, **Thinking_Indicator**: As defined in the shorthand-expansion spec.
- **Code_Table**: The existing morse_core `CodeTable` class in `packages/morse_core/lib/src/code_table.dart`, whose `codes` map gives the Morse code of each letter `A` to `Z` as `.` and `-`.
- **Action_Bar**: The row of Key_Screen buttons in `app/lib/ui/action_bar.dart`, today Speak, Undo, Clear and Expand.
- **Expand_Button**: The `Expand` button in the Action_Bar.
- **Guide_Panel**: The inline panel, shown above the On_Screen_Key with no modal barrier, that holds the Guide_Line, the Target_Row and the Guide_Control.
- **Guide_Line**: The one line of text in the Guide_Panel: the text of the current Guide_Step, or the Guide_Hint.
- **Guide_Target**: The five letters `I`, `W`, `S`, `W`, `P`, in that order.
- **Target_Row**: The row in the Guide_Panel showing each Guide_Target letter with its code from the Code_Table, a Tick on every matched letter and a Current_Marker on the next letter to key.
- **Tick**: The mark `✓` (U+2713) shown next to a matched Guide_Target letter.
- **Current_Marker**: A cue that does not depend on colour, such as an outline and the text `next`, on the first Guide_Target letter that is not ticked.
- **Matched_Count**: The number of leading Sentence words, from the first, that each match the Guide_Target letter at the same position (G2), from 0 to 5.
- **Guide_Hint**: The text `That was X. Press Undo and try again.`, where X is the text of the first Sentence word that does not match (G2).
- **Guide_Success**: The latched flag of G4.
- **Guide_Step**: The value computed by the Step_Function: step 1, 2, 3, 4 or 5, or the Guide_Hint with its X.
- **Step_Function**: The pure Dart function that computes the Guide_Step from the Sentence, the number of Candidates in the Candidate_List and Guide_Success.
- **Guide_Control**: The `Skip guide` button in steps 1 to 4, replaced by the `Close` button in step 5.
- **Guide_Button**: The `Guide` button in the Action_Bar.
- **Guide_Seen**: The record in browser storage that the visitor closed the Guide_Panel with Skip guide or Close.
- **Guide_Store**: The app component in `app/lib/store/` that reads and writes Guide_Seen, following the pattern of the shorthand-expansion `NoticeStore`.
- **Letters_Button**: The `Letters` button in the Action_Bar.
- **Letters_Panel**: The inline panel listing the letters `A` to `Z` with their Morse codes.

## Requirements

### Requirement 1: Showing and closing the guide

**User Story:** As a first-time visitor, I want the guide to appear on its own and get out of my way when I want, so that I can start without reading instructions elsewhere.

#### Acceptance Criteria

1. REQ-GUIDE-1: WHEN the Key_Screen starts, THE Key_Screen SHALL read Guide_Seen once through the Guide_Store and SHALL show the Guide_Panel if the read reports that Guide_Seen is not stored (G6).
2. REQ-GUIDE-2: IF reading Guide_Seen fails, THEN THE Key_Screen SHALL treat Guide_Seen as not stored and show the Guide_Panel.
3. REQ-GUIDE-3: WHEN the user activates Skip guide in steps 1 to 4, or Close in step 5, THE Key_Screen SHALL hide the Guide_Panel and write Guide_Seen through the Guide_Store, leaving the Sentence, the Candidate_List and the Live_Decoder unchanged.
4. REQ-GUIDE-4: IF writing Guide_Seen fails, THEN THE Key_Screen SHALL still hide the Guide_Panel and show no error, so that the next visit shows the Guide_Panel again.
5. REQ-GUIDE-5: THE Guide_Store SHALL store only Guide_Seen in on-device browser storage, under a key separate from the Notice_Acceptance, and SHALL store no Sentence, Candidate or typed text.
6. REQ-GUIDE-6: WHEN the user activates the Guide_Button, THE Key_Screen SHALL show the Guide_Panel, clear Guide_Success and write nothing to the Guide_Store, leaving the Sentence and the Candidate_List unchanged. WHILE the Guide_Panel is shown, activating the Guide_Button SHALL keep it shown.
7. REQ-GUIDE-7: THE Key_Screen SHALL show the Guide_Panel inline above the On_Screen_Key with no modal barrier, and SHALL handle Space, the On_Screen_Key, Enter, Escape, ArrowDown, the number keys and every Action_Bar button exactly as when the Guide_Panel is hidden, so that Space stays the Morse key and the guide never blocks an action.

### Requirement 2: Guide steps

**User Story:** As a first-time visitor with no Morse knowledge, I want one short instruction at a time that follows what I do, so that I reach a spoken sentence without getting lost.

#### Acceptance Criteria

1. REQ-GUIDE-8: THE Step_Function SHALL compute the Guide_Step only from the Sentence, the number of Candidates in the Candidate_List and Guide_Success, in this order: step 5 if Guide_Success is set; otherwise step 4 if the Sentence's words are exactly the Guide_Target and the Candidate_List is not empty; otherwise step 3 if the Sentence's words are exactly the Guide_Target; otherwise the Guide_Hint if any Sentence word does not match (G2); otherwise step 1 if the Sentence has no words; otherwise step 2.
2. REQ-GUIDE-9: THE Step_Function SHALL be pure Dart under the key-screen REQ-COMPOSE-1 source rule: no Flutter import, no clock, no timer and no I/O.
3. REQ-GUIDE-10: WHILE the Guide_Panel is shown, THE Key_Screen SHALL show as the Guide_Line the exact text for the current Guide_Step: step 1 `Tap Space (or the big key) quickly for a dot, hold it for a dash.`; step 2 `Type the first letter of each word in 'I want some water please': I W S W P. Wait after each letter until it appears with a space.`; step 3 `Now press Expand (or the Down arrow).`; step 4 `Press 1 (or click a sentence) to speak it.`; step 5 `You did it. Sounder spoke a whole sentence from 5 letters.`; or the Guide_Hint with X replaced by the first non-matching word's text.
4. REQ-GUIDE-11: WHILE the Guide_Panel is shown, THE Key_Screen SHALL show the Target_Row with each Guide_Target letter and its code built from the Code_Table (G7), a Tick on each of the first Matched_Count letters, and the Current_Marker on letter Matched_Count + 1 when Matched_Count is less than 5.
5. REQ-GUIDE-12: WHEN Guide_Success is clear, the Sentence's words are exactly the Guide_Target when a Candidate is chosen (shorthand-expansion REQ-CHOICE-3), and the Speech_Service reports `completed` for that Candidate, THE Key_Screen SHALL set Guide_Success (G4).
6. REQ-GUIDE-13: WHILE the Guide_Step is step 5, THE Guide_Panel SHALL show the `Close` button in place of the `Skip guide` button.
7. REQ-GUIDE-14: THE Key_Screen SHALL change the Guide_Step only through a change in the Sentence, the Candidate_List or Guide_Success, with no timer, so that the Guide_Panel changes only after a user action, an Expansion_Client result or the startup read of G6 (key-screen REQ-KEY-12 extended).

### Requirement 3: Letters help

**User Story:** As a person learning Morse, I want to look up any letter's code on screen, so that I can key words beyond the guide.

#### Acceptance Criteria

1. REQ-LETTERS-1: WHEN the user activates the Letters_Button, THE Key_Screen SHALL show the Letters_Panel if it is hidden and hide it if it is shown, leaving the Sentence, the Candidate_List and the Live_Decoder unchanged.
2. REQ-LETTERS-2: WHILE the Letters_Panel is shown, THE Letters_Panel SHALL list the 26 letters `A` to `Z` in alphabetical order, each with the code read from the Code_Table `codes` map at run time and shown with the G7 glyphs.
3. REQ-LETTERS-3: THE Key_Screen SHALL show the Letters_Panel below the Action_Bar (G8) with no modal barrier, and SHALL handle every key and control exactly as when the Letters_Panel is hidden.
4. REQ-LETTERS-4: THE Letters_Panel SHALL give each entry a semantic label naming the letter and its code as words, for example `W: dot dash dash`.

### Requirement 4: Action bar and accessibility

**User Story:** As a person with limited movement or vision, I want the new buttons and panels to be as large and readable as the rest of the screen, so that I can use them with assistive technology.

#### Acceptance Criteria

1. REQ-GUIDE-15: THE Action_Bar SHALL show its buttons in the order Speak, Undo, Clear, Expand, Guide, Letters, each with the shared Sounder button style and a touch target of at least 48 by 48 logical pixels, wrapping onto further lines as today.
2. REQ-GUIDE-16: THE Key_Screen SHALL show the Guide_Line and the Letters_Panel entries at a font size of at least 24 logical pixels and the Target_Row letters at a font size of at least 32 logical pixels, with every text meeting key-screen REQ-A11Y-3 and REQ-A11Y-4 at viewport widths from 320 to 1920 logical pixels.
3. REQ-GUIDE-17: THE Key_Screen SHALL give the Guide_Button, the Letters_Button, Skip guide and Close each a touch target of at least 48 by 48 logical pixels and a non-empty semantic label naming its action.
4. REQ-GUIDE-18: THE Target_Row SHALL show the Tick and the Current_Marker with cues that do not depend on colour, and SHALL give each Guide_Target letter a semantic label holding the letter, its code as words and whether it is done or next.
5. REQ-GUIDE-19: WHEN the Guide_Line text changes while the Guide_Panel is shown, THE Key_Screen SHALL announce the new Guide_Line text to screen readers once.

### Requirement 5: Disabled Expand

**User Story:** As a person keying, I want to see at a glance when Expand is not available, so that I do not press a button that does nothing.

#### Acceptance Criteria

1. REQ-DISABLED-1: WHILE Expand is disabled (shorthand-expansion REQ-TOKENS-2), THE Expand_Button SHALL be drawn at an opacity of 0.5, applied to its background, border and label, with the same size, shape and position as when enabled. This replaces the "same colours when disabled" rule of shorthand-expansion E17 (G10).
2. REQ-DISABLED-2: WHILE Expand is disabled, THE Expand_Button SHALL be exposed to assistive technology as a disabled button, with its label `Expand` unchanged.
3. REQ-DISABLED-3: THE Key_Screen SHALL apply the 7:1 contrast rule of key-screen REQ-A11Y-3 to every enabled control and every other text, and SHALL exempt only a disabled Expand_Button from that rule.

### Requirement 6: Tests, scope and the 2-minute check

**User Story:** As a Sounder developer, I want the guide logic and the required screens tested, so that the freeze build is safe to ship.

#### Acceptance Criteria

1. REQ-GUIDETEST-1: THE app test suite SHALL include `kiri_check` property tests of the Step_Function, each with a fixed seed and at least 100 generated cases, generating inputs that meet their preconditions by construction: (a) FOR ALL sequences built by appending, from an empty Sentence, the Guide_Target letters in order with a Word_Space after each and 0 or more extra Word_Spaces, followed by a Candidate count that becomes non-zero only after all five letters, and then Guide_Success set, the step number SHALL never decrease from one input to the next (monotonic property); (b) FOR ALL Sentences whose first k words (k from 0 to 5) match the Guide_Target followed by one word that does not match, the Step_Function SHALL return the Guide_Hint with X equal to that word's text, while Guide_Success is clear (hint property); and (c) FOR ALL inputs, calling the Step_Function twice, and on an equal input built separately, SHALL give equal results (state-only property).
2. REQ-GUIDETEST-2: THE app test suite SHALL include a widget test that opens the Letters_Panel and checks that it shows exactly 26 entries, `A` to `Z` in order, each with the code from the Code_Table.
3. REQ-GUIDETEST-3: THE app test suite SHALL include a widget test that, with Expand disabled, checks that the Expand_Button is drawn at opacity 0.5 and is exposed as disabled to assistive technology, and that with Expand enabled it is drawn at full opacity and exposed as enabled.
4. REQ-GUIDETEST-4: WHERE the optional guide widget tests are written, THE app test suite SHALL cover: the Guide_Panel shown on the first visit; Skip guide and Close each writing Guide_Seen; a throwing Guide_Store showing the Guide_Panel again; and the Guide_Button reopening it.
5. REQ-GUIDETEST-5: THE app tests SHALL define every Guide_Store mock only under `app/test/` with a class name beginning with `Mock`, and every test description SHALL begin with the requirement ID or IDs it covers, followed by a colon.
6. REQ-GUIDETEST-6: THE feature SHALL change no file under `packages/morse_core/` or `worker/`, and SHALL change existing tests only in these ways: adding Guide and Letters to the Action_Bar layout tests; the G10 change of REQ-GUIDETEST-8; the G11 Guide_Store override of REQ-GUIDETEST-9; and any further change the user approves under REQ-GUIDETEST-10. `dart test` in `packages/morse_core`, `npm test` in `worker/` and `flutter test` in `app/` SHALL all pass.
7. REQ-GUIDE-20: WHEN the feature is deployed, THE team SHALL record in `.kiro/evidence/` one timed walkthrough on the hosted app, from first load with cleared site storage to a Candidate spoken by step 4, with the number of presses and the time taken, which SHALL be under 2 minutes (G13).
8. REQ-GUIDETEST-7: THE freeze build SHALL require only the REQ-GUIDETEST-1 `kiri_check` properties, the REQ-GUIDETEST-2 Letters_Panel widget test and the REQ-GUIDETEST-3 disabled Expand widget test as mandatory tests of this feature, and SHALL treat the REQ-GUIDETEST-4 guide widget tests as optional, so that their absence neither blocks the freeze build nor fails Requirement 6.
9. REQ-GUIDETEST-8: THE team SHALL replace the two disabled-Expand colour assertions in the `REQ-TOKENS-2` test of `app/test/action_bar_test.dart` (the `SounderColors.released` and `SounderColors.text` pair and the equality with Clear) with the REQ-GUIDETEST-3 checks of REQ-DISABLED-1 and REQ-DISABLED-2 and a check that the REQ-DISABLED-3 contrast exemption applies only to the disabled Expand_Button, SHALL keep that test's not-enabled and ignored-tap checks, and SHALL record the change in `.kiro/evidence/LOG.md` (G10).
10. REQ-GUIDETEST-9: IF an existing Key_Screen widget test fails because the Guide_Panel is shown, THEN THE team SHALL fix that test only by overriding the Guide_Store provider with a `MockGuideStore` that reports Guide_Seen as stored, SHALL leave every assertion, expected value and other line of test code in that test unchanged, and SHALL list the test file in `.kiro/evidence/LOG.md` (G11).
11. REQ-GUIDETEST-10: IF an existing test needs any change other than adding Guide and Letters to the Action_Bar layout tests, the REQ-GUIDETEST-8 change or the REQ-GUIDETEST-9 override, THEN THE team SHALL stop work on that test and ask the user for approval before changing the test, and SHALL list every approved change and its test file in `.kiro/evidence/LOG.md`.
