# Requirements Document

## Introduction

`visual-identity` gives Sounder the "spooky but kind" look of the three mockups before the demo video is recorded. It is a visual pass after the feature freeze, derived from the approved design in `design.md` (decisions V1 to V16, resolved questions Q1 to Q5, the accepted mockup differences and the test-change list A to F).

The feature changes colours, fonts, layout and drawing in `app/lib/ui/`, `app/lib/speech/fallback_view.dart`, `app/lib/main.dart`, `app/pubspec.yaml`, `app/web/` and a few pure helpers in `app/lib/compose/`. It changes no file in `packages/morse_core/` or `worker/`, and no behaviour: every key binding, controller method, state field, semantic label of a control, stored value and network call stays as it is.

Every acceptance criterion has an ID in the project style. Areas: `REQ-LOOK-n` (visual behaviour), `REQ-FONT-n` (bundled fonts, font privacy and attribution), `REQ-LOOKAMEND-n` (existing requirements this feature replaces or amends) and `REQ-LOOKTEST-n` (tests and scope). No earlier spec uses these area names. The `REQ-LOOK-n` numbers already cited in `design.md` (REQ-LOOK-1, 2, 3, 5, 9, 12, 14, 20) keep the meaning they have there. Tests and doc comments cite these IDs.

Amendment after the browser check (tasks 1 to 10 done): two visual bugs were seen in a real browser. The Expand label wrapped to `Expan` / `d` in the 420 pixel left column, and the Word_Code_Shapes of neighbouring words ran together while the last word's code was squeezed. The user chose to amend this spec with computed word spacing. REQ-LOOK-28 to REQ-LOOK-31 and REQ-LOOKTEST-14 are added, REQ-LOOK-17 and REQ-LOOKTEST-10 are amended, and no existing test changes (change G). Behaviour, the Guide_Step logic, `packages/morse_core/` and `worker/` stay unchanged.

## Glossary

- **Key_Screen**, **On_Screen_Key**, **Partial_Sequence**, **Decoded_Item**, **Letter_Item**, **Unknown_Letter_Item**, **Word_Space**, **Sentence**, **Placeholder**, **Speech_Service**, **Fallback_View**, **Deploy_Workflow**: As defined in the key-screen spec.
- **Expansion_Notice**, **Candidate**, **Candidate_List**, **Tokens_Message**, **Failure_Message**, **Thinking_Indicator**: As defined in the shorthand-expansion spec.
- **Action_Bar**, **Expand_Button**, **Guide_Panel**, **Guide_Line**, **Guide_Hint**, **Guide_Step**, **Guide_Target**, **Step_Function**, **Target_Row**, **Tick**, **Current_Marker**, **Matched_Count**, **Letters_Panel**, **Code_Table**: As defined in the first-run-guide spec.
- **Palette**: The 14 colour constants of `SounderColors` in `app/lib/ui/sounder_colors.dart`: Night #14101F, Panel #1F1A2E, Panel_Border #3A3152, Control_Outline #756A99, Raised #2A2340, Text #F4F0FF, Muted_Text #B9B0CF, Ghost_Light #7CF5C8, Text_On_Ghost_Light #0E2A21, Pumpkin #FF9B54, Bubble #F4F0FF, Bubble_Text #14101F, Bubble_Label #4A3F66, Bubble_Link #3B3155.
- **Contrast_Ratio**: The WCAG 2.x contrast ratio of two colours, computed from their 8-bit sRGB values.
- **Text_Pairs**: The list `SounderColors.textPairs` of every foreground/background pair used for text on screen, each with a name and an `exempt` flag.
- **Graphic_Pairs**: The list `SounderColors.graphicPairs` of every non-text shape colour that carries information (Morse_Shapes, Focus_Rings, the next Target_Tile border, control outlines) with the background behind it.
- **Glow**: A Ghost_Light `BoxShadow` around a box, defined by a Glow_Spec.
- **Glow_Spec**: An alpha (0 to 1, of Ghost_Light) and a blur radius in logical pixels, in `app/lib/ui/sounder_glow.dart`. Its `tintAt(d)` gives the estimated Ghost_Light coverage at distance `d` outside the glowing box.
- **Glow_Clearance**: 32 logical pixels (`SounderGlow.clearance`).
- **Screen_Metrics**: The value returned by the pure function `screenLayoutFor(width)` in `app/lib/ui/screen_metrics.dart`: layout kind, page padding, content width, left column width, column gap, Key_Diameter, Sentence font size and Guide ghost size.
- **Wide_Layout**: The two-column arrangement used when the viewport width is at least 900 logical pixels.
- **Narrow_Layout**: The one-column arrangement used when the viewport width is less than 900 logical pixels.
- **Key_Diameter**: The diameter in logical pixels of the round On_Screen_Key, from Screen_Metrics.
- **Morse_Key_Area**: The square box of Key_Diameter that stacks the On_Screen_Key and the `PartialDisplay` overlay.
- **Morse_Shape**: A filled circle (dot) of diameter one Dot_Unit, or a filled pill (dash) 3 Dot_Units wide and 1 Dot_Unit high.
- **Dot_Unit**: The size in logical pixels of one geometry unit of a Morse_Shape layout.
- **Morse_Geometry**: The pure Dart functions `layoutLetter`, `letterWidth`, `layoutWord`, `wordWidth` and `wrapRows` in `app/lib/compose/morse_geometry.dart`, with a gap of 1 unit between symbols of a letter and 3 units between letters of a word.
- **Word_Codes**: The pure Dart function `sentenceWordCodes` in `app/lib/compose/sentence_word_codes.dart`, which gives each Sentence word's UTF-16 range and the code of each of its letters, or null for a word holding an Unknown_Letter_Item or a character missing from the Code_Table.
- **Sentence_Card**: The Panel card that holds the Empty_Hint, the `SentenceDisplay` and the Word_Code_Shapes.
- **Word_Code_Shapes**: The decorative Morse_Shapes drawn under each word of the Sentence by `WordCodePainter`.
- **Empty_Hint**: The text `Your words will appear here…` (ending in U+2026) in the Sentence_Card.
- **Header**: The row at the top of the Key_Screen with the Ghost_Mark, the title `Sounder`, and the `Guide` and `Letters` buttons.
- **Ghost_Mark**: The friendly ghost drawn by `GhostPainter` in `app/lib/ui/ghost_mark.dart`, from geometry written in this project.
- **Ghost_Mood**: `neutral` or `happy`, given for a Guide_Step by the pure function `ghostMoodFor`.
- **Speech_Bubble**: The Bubble-coloured box in the Guide_Panel holding the Step_Label, the Skip guide or Close button and the Guide_Line.
- **Step_Label**: The text `STEP n OF 5`, where `n` is `guideStepLabel(step)`: the step number, or 2 for the Guide_Hint.
- **Target_Tile**: One tile of the Target_Row for one Guide_Target letter, in one of three states: done (index less than Matched_Count), next (index equal to Matched_Count) or pending.
- **Focus_Ring**: The 3 logical pixel outline drawn outside a focusable control's shape while the control has keyboard focus.
- **Bundled_Fonts**: The unmodified upstream variable font files of Fraunces (`app/assets/fonts/fraunces/Fraunces-Variable.ttf`) and Inter (`app/assets/fonts/inter/Inter-Variable.ttf`) from google/fonts, each with its `OFL.txt`.
- **Web_Bootstrap**: The file `app/web/flutter_bootstrap.js`.
- **Font_Fallback_Path**: The same-origin path `/no-font-fallback/`, which holds no fonts.
- **Button_Label**: The label of an Action_Bar button (Speak, Expand, Undo, Clear) or a Header button (Guide, Letters): one `Text` with `maxLines: 1` and `softWrap: false` inside a `FittedBox(fit: BoxFit.scaleDown)`, built by the `ButtonLabel` widget in `app/lib/ui/button_label.dart`.
- **Code_Unit**: The Dot_Unit of the Word_Code_Shapes: `0.12 × fontSize`, where `fontSize` is the Sentence font size from the Screen_Metrics.
- **Code_Box**: The rectangle covered by one word's Word_Code_Shapes: `wordWidth(letterCodes) × Code_Unit` wide and one Code_Unit high.
- **Code_Gap**: 12 logical pixels (`minCodeGap` in `app/lib/compose/sentence_word_spacing.dart`), the smallest horizontal distance between two neighbouring Code_Boxes on the same line.
- **Sentence_Word_Spacing**: The extra width in logical pixels added to every space of the Sentence through `TextStyle.wordSpacing`, computed for the Sentence_Card by the algorithm in the design section "Computing the Sentence word spacing".
- **Changed_Test_List**: The test changes A to E in the design section "Changed tests (before and after)": A `app/test/colors_test.dart`, B `app/test/action_bar_test.dart`, C `app/test/guide_step_test.dart`, D `app/test/key_screen_test.dart`, E `app/test/letters_panel_test.dart` line 43. Change F records that `app/test/source_rules_test.dart` is not changed. Change G records that the fixes REQ-LOOK-28 to REQ-LOOK-31 change no existing test.
- **Evidence_Log**: The file `.kiro/evidence/LOG.md`.

## Requirements

### Requirement 1: Palette and contrast

**User Story:** As a person with low vision, I want every text and every meaningful shape to stand out clearly from what is behind it, so that the new look is as readable as the old one.

#### Acceptance Criteria

1. REQ-LOOK-1: THE Palette SHALL hold exactly the 14 values listed in the Glossary, and `app/lib/ui/sounder_colors.dart` SHALL be the only file under `app/lib/` that contains a `Color(0x` literal.
2. REQ-LOOK-2: THE Key_Screen SHALL draw text only in foreground/background pairs registered in Text_Pairs, and every Text_Pairs entry except the disabled Expand_Button label SHALL have a Contrast_Ratio of at least 7:1. Text drawn on the released key's radial gradient SHALL be registered against both gradient stops (Raised and Panel).
3. REQ-LOOK-3: THE Key_Screen SHALL draw information-carrying shapes (Morse_Shapes, Focus_Rings, the next Target_Tile border and control outlines) only in pairs registered in Graphic_Pairs, and every Graphic_Pairs entry SHALL have a Contrast_Ratio of at least 3:1, including Control_Outline on Panel (3.43:1) and Control_Outline on Night (3.81:1).
4. REQ-LOOK-4: THE Key_Screen SHALL use only Glow_Specs with alpha greater than 0 and at most 0.5, blur radius at most 40, and `tintAt(Glow_Clearance)` at most 0.05, and SHALL keep every text that is not on an opaque surface at least Glow_Clearance away from every glowing box (V14).

### Requirement 2: Bundled fonts and font privacy

**User Story:** As a Sounder user, I want the app's fonts to come from Sounder itself, so that opening the app sends no font request to Google.

#### Acceptance Criteria

1. REQ-FONT-1: THE app SHALL bundle the Bundled_Fonts as the `fonts:` families `Fraunces` and `Inter` in `app/pubspec.yaml`, with the font data unchanged and only the file names changed, and SHALL declare each `OFL.txt` as an asset next to its font.
2. REQ-FONT-2: THE Key_Screen SHALL name the font family in every `TextStyle` it draws, using Fraunces for display text and Inter for all other text, and THE app SHALL set `ThemeData(fontFamily: 'Inter')` in `app/lib/main.dart`.
3. REQ-FONT-3: THE app SHALL give every Fraunces style `fontFamilyFallback: ['Inter']`, so that the Placeholder `□` (U+25A1) and the Tick `✓` (U+2713) are drawn from bundled Inter.
4. REQ-FONT-4: THE app SHALL set the `opsz` font variation of every style to its font size, clamped to 9 to 144 for Fraunces and 14 to 32 for Inter, and SHALL set weight only through `fontWeight` (V15).
5. REQ-FONT-5: THE Web_Bootstrap SHALL load the app with `fontFallbackBaseUrl` set to the Font_Fallback_Path, so that a glyph missing from both Bundled_Fonts shows as a missing-glyph box and is never looked up on `fonts.gstatic.com` (V11).
6. REQ-FONT-6: THE app SHALL contain no `fonts.googleapis.com` or `fonts.gstatic.com` string under `app/lib/` or `app/web/`.
7. REQ-FONT-7: THE repository SHALL include a root `THIRD_PARTY.md` with one entry per Bundled_Font giving its name, upstream URL, copyright line, licence (SIL OFL 1.1), the path of the bundled copy and of its `OFL.txt`, and a note that the file name was changed and the font data was not.
8. REQ-FONT-8: THE `README.md` section `## Privacy` SHALL end its bullet list with exactly this one added item, and no other README line SHALL change: `- The Flutter web engine (CanvasKit) is loaded from Google's CDN when the page opens; Sounder's own fonts are bundled and no font is loaded from Google.`
9. REQ-FONT-9: THE Deploy_Workflow file `.github/workflows/deploy.yml` SHALL stay unchanged, keeping the default CanvasKit CDN with no `--no-web-resources-cdn` flag (Q5).

### Requirement 3: Responsive layout

**User Story:** As a person using Sounder on a laptop or a phone, I want the screen to fit my window, so that I never scroll sideways to reach the key or a button.

#### Acceptance Criteria

1. REQ-LOOK-5: THE `screenLayoutFor` function SHALL be pure and SHALL return, for a width of at least 900 logical pixels, the Wide_Layout kind with page padding 32, content width `min(width, 1280) − 64`, left column width 420, column gap 32, Key_Diameter 340, Sentence font size 52 and Guide ghost size 72; and for a width below 900, the Narrow_Layout kind with page padding 16, content width `width − 32`, Key_Diameter `min(340, contentWidth − 32)`, Sentence font size 36 and Guide ghost size 48 below 480 pixels or 72 otherwise, treating any width below 320 as 320.
2. REQ-LOOK-6: WHILE the Wide_Layout is in use, THE Key_Screen SHALL show the Header above two top-aligned columns: a left column 420 logical pixels wide holding the Morse_Key_Area and the Action_Bar, and a right column holding the Sentence_Card, the Guide_Panel, the expansion area and the Letters_Panel, in that order, with all content centred at a maximum width of 1280 logical pixels (V10).
3. REQ-LOOK-7: WHILE the Narrow_Layout is in use, THE Key_Screen SHALL show one column in this order: Header, Sentence_Card, Guide_Panel, Morse_Key_Area, Speak, the Expand, Undo and Clear row, the expansion area and the Letters_Panel.
4. REQ-LOOK-8: THE Key_Screen SHALL lay out without overflow and without horizontal scrolling at every viewport width from 320 to 1920 logical pixels, with every control inside the viewport width, the Header wrapping instead of overflowing at 320 pixels, and the expansion area keeping the shorthand-expansion D14 order Tokens_Message, Expansion_Notice, Thinking_Indicator, Failure_Message, Candidate_List.

### Requirement 4: Round Morse key

**User Story:** As Mariam, who presses one button with her thumb, I want a large round key that shows the letter I am keying as dots and dashes, so that I can see every press land.

#### Acceptance Criteria

1. REQ-LOOK-9: THE Key_Screen SHALL draw the Partial_Sequence inside the Morse_Key_Area as Morse_Shapes, one dot per dit and one dash per dah in keyed order, with a Dot_Unit of Key_Diameter / 12, rows built by `wrapRows` with at most 8 units per row and centred 1 unit apart, scaled down only when the rows exceed 0.7 × Key_Diameter wide or 0.4 × Key_Diameter high; WHILE the Partial_Sequence is empty, THE Key_Screen SHALL draw one dot and one dash at 40 % opacity of the shape colour as a hint.
2. REQ-LOOK-10: WHILE the On_Screen_Key is released, THE On_Screen_Key SHALL be drawn as a circle of Key_Diameter with a radial gradient from Raised to Panel, a 3 logical pixel Ghost_Light border, the released Glow (alpha 0.30, blur 24), Text-coloured Morse_Shapes and the caption `Tap for a dot` / `Hold for a dash` on two lines in Inter 600 at 22 logical pixels, Text colour, while keeping the bounding square as its pointer hit area (V4).
3. REQ-LOOK-11: WHILE the On_Screen_Key is pressed, THE On_Screen_Key SHALL be drawn with a Ghost_Light fill, a 5 logical pixel Ghost_Light border, the pressed Glow (alpha 0.50, blur 40), Text_On_Ghost_Light Morse_Shapes and the caption `Pressed` in Text_On_Ghost_Light, with no animation between the two states (V3).

### Requirement 5: Header, Action_Bar and buttons

**User Story:** As a person with limited movement, I want the main action large and first, and every button easy to find with a keyboard, so that speaking costs as little effort as possible.

#### Acceptance Criteria

1. REQ-LOOK-12: THE Action_Bar SHALL show Speak first as a full-width primary button 68 logical pixels high (Ghost_Light fill, Text_On_Ghost_Light label in Inter 700 at 28 logical pixels, speak Glow), followed by Expand, Undo and Clear in that order, as three equal-width buttons with 12 logical pixel gaps WHILE the Action_Bar is at least 360 logical pixels wide, and wrapped at natural widths otherwise.
2. REQ-LOOK-13: THE Key_Screen SHALL draw every button, including the Header buttons, Skip guide, Close and each Candidate, as a `FilledButton` with a Sounder button style that has no splash, a transparent overlay, zero elevation, zero animation duration and a minimum size of 48 by 48 logical pixels; Expand SHALL use the outline style (transparent, 2 pixel Text border, Inter 600 at 24) and Undo, Clear, Send, Cancel and the Fallback_View Close SHALL use the secondary style (Panel fill, 2 pixel Control_Outline border, Inter 600 at 24), each at least 64 by 64 logical pixels (V1, V16).
3. REQ-LOOK-14: WHILE a focusable control has keyboard focus, THE Key_Screen SHALL draw a Focus_Ring outside the control's shape, in Bubble_Text for a control inside the Speech_Bubble and in Ghost_Light for every other control (V5).
4. REQ-LOOK-15: THE Header SHALL show a neutral Ghost_Mark 34 logical pixels high, excluded from semantics, then the title `Sounder` in Fraunces 700 at 30 logical pixels in Text on Night with header semantics, and on the right the `Guide` and `Letters` buttons in the link style (transparent, underlined, Inter 600 at 22), wrapping onto a second line when the row does not fit.
5. REQ-LOOK-28: THE Action_Bar and THE Header SHALL draw the label of each of their buttons (Speak, Expand, Undo, Clear, Guide and Letters) as a Button_Label, one `Text` with `maxLines: 1` and `softWrap: false`; IF a Button_Label is wider than the content area of its button, THEN THE Action_Bar or THE Header SHALL scale that label down on one line with `FittedBox(fit: BoxFit.scaleDown)` instead of wrapping it, and every button SHALL keep its REQ-LOOK-13 minimum size (48 by 48 logical pixels, 64 by 64 for Expand, Undo and Clear).

### Requirement 6: Sentence card

**User Story:** As a person composing a sentence, I want my words large on a calm card with their Morse under them, so that I can check what I have keyed.

#### Acceptance Criteria

1. REQ-LOOK-16: THE Sentence_Card SHALL draw a Panel card with radius 24 and padding 24 holding one `SentenceDisplay` `Text` with the whole Sentence in Fraunces 600 at the Screen_Metrics Sentence font size, line height 1.9, wrapped with no line limit; WHILE the Sentence is empty, THE Sentence_Card SHALL show the Empty_Hint in Fraunces 500 at 34 logical pixels in Muted_Text, excluded from semantics, and SHALL keep the Empty_Hint's space when the Sentence has text (V13).
2. REQ-LOOK-17: THE Sentence_Card SHALL draw Word_Code_Shapes centred under each Sentence word (shifted sideways only as REQ-LOOK-29 allows), built from Word_Codes with the Code_Table `codes` read at run time and laid out with the same text, style (including the Sentence_Word_Spacing), text scaler, text direction and width as the `SentenceDisplay` `Text`; IF a word holds an Unknown_Letter_Item, is broken across lines, or has a Code_Box wider than the `SentenceDisplay` width, THEN THE Sentence_Card SHALL draw no shapes for that word; THE Word_Code_Shapes SHALL be excluded from semantics (V12, amended by V18).
3. REQ-LOOK-29: THE Sentence_Card SHALL draw the Word_Code_Shapes of every drawn word at the Code_Unit `0.12 × fontSize`, so that each Code_Box is exactly `wordWidth(letterCodes) × 0.12 × fontSize` wide, and SHALL place each Code_Box centred under its word's glyph box, shifted sideways only as far as needed to lie inside the `SentenceDisplay` width (V18).
4. REQ-LOOK-30: WHILE the Sentence has text, THE Sentence_Card SHALL keep every two neighbouring Code_Boxes on the same line at least Code_Gap (12 logical pixels) apart horizontally, by applying the Sentence_Word_Spacing as `TextStyle.wordSpacing` identically to the `SentenceDisplay` `Text` and to the `WordCodePainter` `TextPainter`, so that both lay out the same line breaks and word boxes; WHEN no two neighbouring Code_Boxes on the same line are closer than Code_Gap at word spacing 0, THE Sentence_Word_Spacing SHALL be 0 (V18).
5. REQ-LOOK-31: THE `SentenceDisplay` SHALL take an optional word spacing that defaults to 0 and SHALL keep exactly one `Text` and its semantics, and THE Fallback_View SHALL show its Sentence through `SentenceDisplay` with the default word spacing of 0.

### Requirement 7: Guide panel and ghost

**User Story:** As a first-time visitor, I want a friendly ghost to talk me through the first sentence, so that the guide feels kind rather than clinical.

#### Acceptance Criteria

1. REQ-LOOK-18: WHILE the Guide_Panel is shown, THE Guide_Panel SHALL show a Ghost_Mark of the Screen_Metrics Guide ghost size with the ghost Glow beside a Speech_Bubble (Bubble fill, radius 22 with a 6 pixel lower-left corner, padding 20) holding the Step_Label in Inter 700 at 16 logical pixels with letter spacing 1.2 in Bubble_Label, the Skip guide or Close button in Bubble_Link, and the Guide_Line in Inter 500 at 24 logical pixels in Bubble_Text, with the Target_Row below; THE Step_Label SHALL read `STEP 2 OF 5` WHILE the Guide_Hint is shown (V8).
2. REQ-LOOK-19: THE Target_Row SHALL draw each Target_Tile with its letter in Fraunces 600 at 32 logical pixels and its code as Morse_Shapes with a Dot_Unit of 6, as follows: a done tile with a Ghost_Light fill, letter and shapes in Text_On_Ghost_Light and the status `✓` and `DONE` as separate texts in Inter 700 at 18; the next tile with a Panel fill, a 2 pixel Pumpkin border and the status `NEXT` in Pumpkin; and a pending tile with a Panel fill, a 1 pixel Control_Outline border and an empty status line, keeping every tile's semantic label unchanged (V6).
3. REQ-LOOK-20: THE `ghostMoodFor` function SHALL return `happy` for Guide_Steps 4 and 5 and `neutral` for steps 1 to 3 and every Guide_Hint, and THE Guide_Panel SHALL draw its Ghost_Mark with that Ghost_Mood.
4. REQ-LOOK-21: THE Ghost_Mark SHALL be drawn by a `CustomPainter` in project code with no SVG asset and no new package, using only Text for the body, Night for the eyes and smile and Pumpkin for the cheeks, with neutral oval eyes or happy arc eyes, and SHALL be excluded from semantics (V9).

### Requirement 8: Candidates, Letters_Panel and messages

**User Story:** As a person choosing a sentence, I want the suggestions numbered and large, so that I can pick one with a single press.

#### Acceptance Criteria

1. REQ-LOOK-22: THE Candidate_List SHALL draw each Candidate as a Panel card with radius 22 and a minimum height of 80 logical pixels holding a 52 logical pixel number circle and the Candidate text in Fraunces 600 at 32 logical pixels in Text; THE first Candidate SHALL have a 2 pixel Ghost_Light border, a Ghost_Light number circle with its number in Text_On_Ghost_Light and the candidate Glow, and every other Candidate SHALL have a 1 pixel Panel_Border edge and a Text number circle with its number in Night; THE Candidate_List SHALL start at least 32 logical pixels below the item above it, and each Candidate's semantic label SHALL stay `n. text`.
2. REQ-LOOK-23: WHILE the Letters_Panel is shown, THE Letters_Panel SHALL draw a Panel card with radius 24 and padding 20 holding the 26 entries `A` to `Z` in order, each as one `Text` with the letter in Fraunces 600 at 28 logical pixels and the existing key `letters-$letter`, followed by its code from the Code_Table as Morse_Shapes with a Dot_Unit of 7 and the key `letters-code-$letter`, keeping each entry's semantic label (for example `W: dot dash dash`).
3. REQ-LOOK-24: THE Expansion_Notice, Thinking_Indicator, Failure_Message, Tokens_Message and Fallback_View SHALL change only their colours and fonts to the Palette and the Bundled_Fonts, keeping every text unchanged; THE Fallback_View SHALL show its Sentence through `SentenceDisplay` at 36 logical pixels with no card and no Word_Code_Shapes.

### Requirement 9: Stillness and unchanged behaviour

**User Story:** As a person who tires quickly, I want the screen to stay still and every control to work exactly as before, so that the new look costs me nothing.

#### Acceptance Criteria

1. REQ-LOOK-25: WHILE no input arrives, THE Key_Screen SHALL move, animate, blink or repaint nothing, with every `CustomPainter` of this feature returning false from `shouldRepaint` for equal inputs (key-screen REQ-KEY-12 kept).
2. REQ-LOOK-26: THE feature SHALL keep every key binding, controller method, state field, semantic label of a control, stored value and network call of the Key_Screen unchanged, and SHALL keep `key_screen_controller.dart`, `key_screen_state.dart` and every file in `app/lib/input/`, `app/lib/net/` and `app/lib/store/` unchanged.
3. REQ-LOOK-27: THE Key_Screen SHALL keep exactly one `Text` (the caption) and one `DecoratedBox` (the circle) inside `OnScreenKey`, exactly one `Text` inside `SentenceDisplay`, `PartialDisplay` as a widget type outside `OnScreenKey` with no `Text`, and the Key_Screen's `SentenceDisplay` first in tree order, so that the existing behaviour tests find the same widgets (V1, V2).

### Requirement 10: Replaced and amended requirements

**User Story:** As a Sounder developer, I want every earlier requirement this look changes to be recorded, so that the specs never contradict each other.

#### Acceptance Criteria

1. REQ-LOOKAMEND-1: THE Key_Screen SHALL meet key-screen REQ-A11Y-3 as amended: 7:1 for every Text_Pairs entry except the disabled Expand_Button label (REQ-LOOK-2), 3:1 for every Graphic_Pairs entry (REQ-LOOK-3), and no limit on the relative luminance of backgrounds; the clause "every background has a WCAG relative luminance of at most 0.2" is dropped (Q1).
2. REQ-LOOKAMEND-2: THE `PartialDisplay` SHALL meet key-screen REQ-A11Y-1 as amended: semantic label `Current letter` with the Partial_Sequence as words for its value (for example `dot dash`), or label `Current letter is empty` WHILE the Partial_Sequence is empty.
3. REQ-LOOKAMEND-3: THE On_Screen_Key SHALL meet key-screen REQ-A11Y-5 as amended: dits and dahs differ by shape (circle versus pill), and pressed versus released differ by caption text and by border width (5 versus 3 logical pixels), so that no state depends on colour alone.
4. REQ-LOOKAMEND-4: WHEN a press or release reaches the Key_Screen, THE On_Screen_Key SHALL show the pressed or released appearance of REQ-LOOK-10 and REQ-LOOK-11 in the next frame, within the 50 ms press-to-feedback budget, with semantics label `Morse key` and value `pressed` or `released` (key-screen REQ-KEY-8 amended: same timing and semantics, new drawing).
5. REQ-LOOKAMEND-5: THE Key_Screen SHALL meet key-screen REQ-KEY-9 as amended: the Sentence at a font size of at least 32 logical pixels (36 narrow, 52 wide), and the Partial_Sequence at a Dot_Unit of at least 20 logical pixels at full size, scaled down only for sequences that need more rows than fit.
6. REQ-LOOKAMEND-6: THE Key_Screen SHALL meet key-screen REQ-KEY-10 as amended: the Partial_Sequence shown as one dot per dit and one dash per dah in keyed order, drawn inside the On_Screen_Key as Morse_Shapes (REQ-LOOK-9) instead of in a separate text display.
7. REQ-LOOKAMEND-7: WHILE the Guide_Panel is shown, THE Key_Screen SHALL show as the Guide_Line the exact text for the current Guide_Step (first-run-guide REQ-GUIDE-10 amended): step 1 `Boo! Don't worry, I'm friendly. Tap Space (or the glowing key) quickly for a dot, and hold it for a dash.`; step 2 `Spell the first letters of "I want some water please": I W S W P. Pause after each letter until it settles.`; step 3 `All five letters! Now press Expand (or the Down arrow).`; step 4 `Your sentences have arrived! Press 1 (or click one) to say it out loud.`; step 5 `You did it! Sounder spoke a whole sentence from 5 letters.`; or the Guide_Hint `Hmm, that was X. Press Undo and try again.` with X replaced by the first non-matching word's text. No `app/lib/` string literal SHALL equal `I want some water please` on its own (REQ-APPTEST-4 kept).
8. REQ-LOOKAMEND-8: THE Key_Screen SHALL meet first-run-guide REQ-GUIDE-15 as amended: the Action_Bar holds Speak, Expand, Undo and Clear in that order (REQ-LOOK-12), the Guide and Letters buttons move to the Header (REQ-LOOK-15), the shared `sounderButtonStyle()` is replaced by the style variants of REQ-LOOK-13, and every button keeps a touch target of at least 48 by 48 logical pixels.
9. REQ-LOOKAMEND-9: THE Target_Row SHALL keep first-run-guide REQ-GUIDE-18 with restyled cues: done shown by the `✓` and `DONE` texts, next by the `NEXT` text with a 2 logical pixel border, codes by Morse_Shapes, and each Target_Tile's semantic label unchanged.
10. REQ-LOOKAMEND-10: WHILE Expand is disabled, THE Expand_Button SHALL keep first-run-guide REQ-DISABLED-1 and REQ-DISABLED-3 unchanged on the outline style: opacity 0.5 with the same size, shape and position, and the only exempt entry in Text_Pairs.
11. REQ-LOOKAMEND-11: THE Key_Screen SHALL show the Letters_Panel after the expansion area, in the right column of the Wide_Layout and at the bottom of the Narrow_Layout, replacing the first-run-guide G8 placement; and the first-run-guide D7 rule "palette unchanged, `colors_test.dart` untouched" SHALL be superseded by REQ-LOOK-1 and test change A.
12. REQ-LOOKAMEND-12: THE Key_Screen SHALL keep shorthand-expansion D14: nothing that appears or changes in the expansion area or the Letters_Panel moves the Morse_Key_Area or the Action_Bar buttons, in both the Wide_Layout and the Narrow_Layout.
13. REQ-LOOKAMEND-13: THE Candidate_List SHALL keep shorthand-expansion REQ-CHOICE-2 unchanged, with Candidate text at 32 logical pixels (V7, Q2), and `app/test/expansion_screen_test.dart` SHALL stay unchanged.

### Requirement 11: Tests and scope

**User Story:** As a Sounder developer, I want the look tested and its scope fixed, so that a visual pass cannot break the app before the demo.

#### Acceptance Criteria

1. REQ-LOOKTEST-1: THE app test suite SHALL include `app/test/colors_test.dart`, rewritten as test change A, checking the 14 Palette values, every non-exempt Text_Pairs entry at 7:1 or more, every Graphic_Pairs entry at 3:1 or more, that exactly one Text_Pairs entry is exempt and that it is the disabled Expand_Button label, and the 5 % glow-tint pairs; this test is required.
2. REQ-LOOKTEST-2: THE app test suite SHALL include `kiri_check` property tests in `app/test/screen_metrics_test.dart` checking, FOR ALL widths from 320 to 1920, that the layout kind is Wide_Layout exactly when the width is at least 900 and that the Key_Diameter is 340 when wide, at most content width − 32 when narrow, and always from 160 to 340; this test is required.
3. REQ-LOOKTEST-3: THE app test suite SHALL include the widget test `app/test/layout_test.dart` checking the Wide_Layout and Narrow_Layout arrangement at 899, 900, 320, 1024 and 1920 logical pixels, no overflow exception, no horizontal `Scrollable`, every control within the viewport width, and that the Morse_Key_Area and Action_Bar buttons do not move when the Expansion_Notice, Thinking_Indicator, Failure_Message, Candidate_List or Letters_Panel appear; this test is required.
4. REQ-LOOKTEST-4: THE app test suite SHALL include `kiri_check` property tests in `app/test/morse_geometry_test.dart` checking, FOR ALL codes over `.` and `-`, the span count, order, 1-unit symbol gaps and extent of `layoutLetter`; FOR ALL lists of non-empty codes, the 3-unit letter gaps and extent of `layoutWord`; and FOR ALL codes and every `maxUnits` of at least 3, that `wrapRows` keeps the symbols in order with no empty row and no row wider than `maxUnits`; this test is required.
5. REQ-LOOKTEST-5: THE app test suite SHALL include `kiri_check` property tests in `app/test/sentence_word_codes_test.dart` checking, FOR ALL Sentences of Letter_Items, Unknown_Letter_Items and Word_Spaces, that the Word_Codes ranges equal the `guideWords` words and that each word without a Placeholder has the Code_Table code of each letter and each word with a Placeholder has null; this test is required.
6. REQ-LOOKTEST-6: THE app test suite SHALL extend `app/test/guide_step_test.dart` to check, FOR ALL Guide_Step values, that `guideStepLabel` is from 1 to 5, equals the step number for steps and is 2 for every Guide_Hint, and that `ghostMoodFor` is `happy` exactly for steps 4 and 5; and SHALL include unit tests in `app/test/glow_test.dart` checking `tintAt(Glow_Clearance)` of every Glow_Spec is at most 0.05; these tests are required.
7. REQ-LOOKTEST-7: THE app test suite SHALL include the source-rule test `app/test/look_source_rules_test.dart` checking that no file under `app/lib/` other than `sounder_colors.dart` contains `Color(0x`, that no file under `app/lib/` or `app/web/` contains `fonts.googleapis.com` or `fonts.gstatic.com`, that `app/pubspec.yaml` declares both font families from `assets/fonts/`, and that the Web_Bootstrap sets `fontFallbackBaseUrl` to the Font_Fallback_Path; this test is required.
8. REQ-LOOKTEST-8: WHERE the optional widget tests are written, THE app test suite SHALL cover: rendered text pairs registered in Text_Pairs in the audited states (`contrast_audit_test.dart`); key Morse_Shapes, hint, colours per press state and semantics for Partial_Sequences of length 0 to 12 (`partial_display_test.dart`); Word_Code_Shapes, the kept Empty_Hint space and the painter boxes matching the paragraph boxes (`sentence_card_test.dart`); the Guide_Panel passing its Ghost_Mood (`ghost_mark_test.dart`); glow clearance in pumped layouts at 320, 1024 and 1920 (`glow_test.dart`); and each focusable control's Focus_Ring (`focus_ring_test.dart`). Their absence SHALL not block the build.
9. REQ-LOOKTEST-9: THE app test suite SHALL run every `kiri_check` property with a fixed seed and at least 100 generated cases, SHALL use no `pumpAndSettle` in widget tests, and SHALL begin every test description with the requirement ID or IDs it covers followed by a colon.
10. REQ-LOOKTEST-10: THE feature SHALL change existing tests only as listed in the Changed_Test_List (A to E), SHALL leave `app/test/source_rules_test.dart` (change F), `app/test/guide_panel_test.dart`, `app/test/expansion_screen_test.dart` and every other existing test unchanged, SHALL change no existing test for the fixes REQ-LOOK-28 to REQ-LOOK-31 (change G: `glow_test.dart`, `sentence_card_test.dart`, `action_bar_test.dart`, `painter_repaint_test.dart`, `layout_test.dart` and every other existing test file stay as they are after task 10), and SHALL record each changed test file and line with its before and after assertion, and change G, in the Evidence_Log.
11. REQ-LOOKTEST-11: IF an existing test needs any change not listed in the Changed_Test_List, THEN THE team SHALL stop work on that test and ask the user for approval before changing it, and SHALL record every approved change in the Evidence_Log.
12. REQ-LOOKTEST-12: THE feature SHALL change no file under `packages/morse_core/` or `worker/`, SHALL add no package to `app/pubspec.yaml`, and `dart test` in `packages/morse_core`, `npm test` in `worker/` and `flutter test` in `app/` SHALL all pass.
13. REQ-LOOKTEST-13: WHEN the feature is deployed, THE team SHALL record in `.kiro/evidence/` one walkthrough of the hosted app at 1024 and 375 logical pixels, from cleared storage through step 5, with screenshots in `.kiro/evidence/screenshots/` and a browser network log showing no request to `fonts.googleapis.com` or `fonts.gstatic.com`, noting the expected CanvasKit requests to Google's CDN.
14. REQ-LOOKTEST-14: THE app test suite SHALL include, in new files only, the widget test `app/test/button_label_test.dart` checking at 320, 1024 and 1920 logical pixels that each Action_Bar and Header Button_Label `Text` has `maxLines == 1` and `softWrap == false`, is laid out on one line and lies inside its button; the widget test `app/test/sentence_spacing_test.dart` checking, for the Sentence `I W S W P` at the Wide_Layout and Narrow_Layout Sentence font sizes, that every word has a Code_Box exactly `wordWidth(letterCodes) × 0.12 × fontSize` wide and that neighbouring Code_Boxes on the same line are at least Code_Gap apart; and `kiri_check` property tests in `app/test/sentence_word_spacing_test.dart` checking the Sentence_Word_Spacing postcondition; these tests are required.
