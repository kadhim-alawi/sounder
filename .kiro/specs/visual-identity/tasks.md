# Implementation Plan: visual-identity

## Overview

The work is in Dart (Flutter app in `app/`), following `design.md`. It runs in this order: fonts and web assets, theme foundation (palette, type, glow, button styles), pure helpers in `lib/compose/` and `lib/ui/screen_metrics.dart` with their property tests, the shape and ghost painters, each restyled widget, and last the responsive `KeyScreen` that wires everything together. Approved test changes A to E are done in the same task as the code that makes them necessary.

Standing rules for every task:

- No file under `packages/morse_core/` or `worker/` is changed, and no package is added to `app/pubspec.yaml` (REQ-LOOKTEST-12).
- Existing tests change only as listed in changes A to E of `design.md`, section "Changed tests (before and after)". If any other existing test fails or seems to need an edit, stop work on that test and ask the user for approval before changing it, then record the approved change in `.kiro/evidence/LOG.md` (REQ-LOOKTEST-10, REQ-LOOKTEST-11).
- Every test description begins with its requirement IDs and a colon. `kiri_check` properties use a fixed seed and at least 100 cases. Widget tests never call `pumpAndSettle` (REQ-LOOKTEST-9).
- Only widget tests are optional (`*`). The contrast test, the layout and no-overflow tests, the source-rule tests, the pure property and unit tests, and changes A to E are required.

## Tasks

- [x] 1. Bundle the fonts and add the web, licence and README changes
  - [x] 1.1 Add the font files and the pubspec `fonts:` block
    - Download the unmodified upstream files from google/fonts: `ofl/fraunces/Fraunces[SOFT,WONK,opsz,wght].ttf` and `ofl/inter/Inter[opsz,wght].ttf`, plus each folder's `OFL.txt`
    - Save them as `app/assets/fonts/fraunces/Fraunces-Variable.ttf`, `app/assets/fonts/fraunces/OFL.txt`, `app/assets/fonts/inter/Inter-Variable.ttf`, `app/assets/fonts/inter/OFL.txt`; rename only, do not change font data; do not bundle italics
    - Check the byte sizes match the design (360,440 and 876,576 bytes)
    - In `app/pubspec.yaml` `flutter:` section add the `assets:` entries for both `OFL.txt` files and the `fonts:` block with families `Fraunces` and `Inter`, one `asset:` each, no `weight:` lines, exactly as in the design section "Fonts and assets"
    - Add no package to `dependencies` or `dev_dependencies`
    - _Requirements: REQ-FONT-1, REQ-LOOKTEST-12_

  - [x] 1.2 Create `app/web/flutter_bootstrap.js`
    - Contents: `{{flutter_js}}`, `{{flutter_build_config}}`, a comment citing visual-identity V11, and `_flutter.loader.load({ config: { fontFallbackBaseUrl: "/no-font-fallback/" } });`
    - No `fonts.googleapis.com` or `fonts.gstatic.com` string anywhere under `app/web/`
    - _Requirements: REQ-FONT-5, REQ-FONT-6_

  - [x] 1.3 Create root `THIRD_PARTY.md`
    - One entry each for Fraunces and Inter: name, upstream URL (`https://github.com/google/fonts/tree/main/ofl/fraunces`, `.../ofl/inter`), copyright line ("Copyright 2018 The Fraunces Project Authors", "Copyright 2020 The Inter Project Authors"), licence SIL OFL 1.1, path of the bundled font and of its `OFL.txt`, and a note that the file name was changed and the font data was not
    - _Requirements: REQ-FONT-7_

  - [x] 1.4 Append the Privacy line to `README.md`
    - In section `## Privacy`, append as the last bullet of the list, after the "On the device." item, exactly: `- The Flutter web engine (CanvasKit) is loaded from Google's CDN when the page opens; Sounder's own fonts are bundled and no font is loaded from Google.`
    - Change no other README line; leave `.github/workflows/deploy.yml` unchanged (no `--no-web-resources-cdn`)
    - _Requirements: REQ-FONT-8, REQ-FONT-9_

- [x] 2. Build the theme foundation
  - [x] 2.1 Replace the palette in `app/lib/ui/sounder_colors.dart`
    - Add `final class TextPair(name, foreground, background, {exempt = false})`
    - Replace the colour constants with the 14 values: `night` #14101F, `panel` #1F1A2E, `panelBorder` #3A3152, `controlOutline` #756A99, `raised` #2A2340, `text` #F4F0FF, `mutedText` #B9B0CF, `ghostLight` #7CF5C8, `onGhostLight` #0E2A21, `pumpkin` #FF9B54, `bubble` #F4F0FF, `bubbleText` #14101F, `bubbleLabel` #4A3F66, `bubbleLink` #3B3155
    - Add `textPairs` with every row of the design table "SounderColors.textPairs" (Text on Raised and Text on Panel both for the released-key caption; exactly one `exempt: true` entry, the disabled Expand label as Text at 0.5 opacity on Night)
    - Add `graphicPairs` with every row of the design table, including `Control outline on Panel` and `Control outline on Night`; `panelBorder` is not in `graphicPairs`
    - Keep temporary aliases for every old constant name the current widgets still use (for example `screenBackground`, `released`, `pressed`), defined as references to the new constants with no `Color(0x` literal, each marked `// TEMP visual-identity: removed in task 9.2`
    - Doc comments cite REQ-LOOK-1, REQ-LOOK-2, REQ-LOOK-3
    - _Requirements: REQ-LOOK-1, REQ-LOOK-2, REQ-LOOK-3, REQ-LOOKAMEND-1, REQ-LOOKAMEND-10_

  - [x] 2.2 Apply test change A: rewrite `app/test/colors_test.dart` (required)
    - Move `_linear`, `relativeLuminance`, `contrastRatio` (lines 6 to 29) into new `app/test/support/contrast.dart`, add `tint(base, glow, alpha)`; import it; keep the two "WCAG formula sanity" tests as they are
    - Lines 47 to 49: replace `'REQ-A11Y-3: text colour is white'` / `expect(SounderColors.text.toARGB32(), 0xFFFFFFFF)` with `'REQ-LOOK-1: the palette has the 14 specified values'` checking each constant (for example `expect(SounderColors.text.toARGB32(), 0xFFF4F0FF)`)
    - Lines 51 to 55: remove the `backgrounds` map; lines 58 to 60: remove the luminance-at-most-0.2 test (Q1)
    - Lines 62 to 67: replace with `'REQ-A11Y-3, REQ-LOOK-2: ${p.name} has contrast at least 7:1'` for each non-exempt `textPairs` entry, `'REQ-LOOK-3: ${g.name} has contrast at least 3:1'` for each `graphicPairs` entry, and a test that exactly one pair is exempt and it is the disabled Expand label
    - Add the 5 % glow-tint pair checks: Text and Muted on tinted Night (#191B27) and tinted Panel (#242536) at 7:1 or more
    - **Property 1: Palette contrast**
    - **Validates: Requirements REQ-LOOK-1, REQ-LOOK-2, REQ-LOOK-3, REQ-LOOKAMEND-1, REQ-LOOKAMEND-10, REQ-LOOKTEST-1**

  - [x] 2.3 Create `app/lib/ui/sounder_type.dart`
    - `SounderType.serif = 'Fraunces'`, `SounderType.sans = 'Inter'`
    - `display(size, weight, color)`: Fraunces, `fontFamilyFallback: ['Inter']`, `fontVariations: [FontVariation('opsz', size.clamp(9, 144))]`, weight only through `fontWeight`
    - `body(size, weight, color)`: Inter, `opsz` clamped to 14..32
    - _Requirements: REQ-FONT-2, REQ-FONT-3, REQ-FONT-4_

  - [x] 2.4 Create `app/lib/ui/sounder_glow.dart`
    - `GlowSpec(alpha, blurRadius)` with `shadow` getter and `tintAt(distance)` using `sigma = 0.57735 × blurRadius + 0.5` and a local normal CDF
    - `SounderGlow.clearance = 32`, `keyReleased (0.30, 24)`, `keyPressed (0.50, 40)`, `speak (0.30, 20)`, `candidate (0.25, 16)`, `ghost (0.25, 16)`, and a list of all specs for tests
    - _Requirements: REQ-LOOK-4_

  - [x] 2.5 Write unit tests for glow specs in `app/test/glow_test.dart` (required)
    - For every spec: `0 < alpha <= 0.5`, `blurRadius <= 40`, `tintAt(SounderGlow.clearance) <= 0.05`
    - **Property 10: Glow clearance (unit part)**
    - **Validates: Requirements REQ-LOOK-4, REQ-LOOKTEST-6**

  - [x] 2.6 Add button style variants to `app/lib/ui/sounder_button_style.dart`
    - Add `sounderPrimaryStyle()`, `sounderOutlineStyle()`, `sounderSecondaryStyle()` (2 px `controlOutline` border), `sounderLinkStyle({required bool onBubble})`, `sounderCandidateStyle({required bool first})` and `focusRingSide(...)` as specified in the design section "Button styles"
    - All variants: no splash, transparent overlay, zero elevation, `animationDuration: Duration.zero`, minimum 48 by 48 (64 by 64 for outline and secondary); fonts from `SounderType`
    - Focus ring: 3 px, `BorderSide.strokeAlignOutside`, Ghost-light, or Bubble text when `onBubble`
    - Keep the old `sounderButtonStyle()` for now; it is removed in task 9.2
    - _Requirements: REQ-LOOK-12, REQ-LOOK-13, REQ-LOOK-14, REQ-LOOKAMEND-8_

  - [x] 2.7 Set the theme font in `app/lib/main.dart`
    - `MaterialApp(theme: ThemeData(fontFamily: SounderType.sans), ...)`; nothing else changes
    - _Requirements: REQ-FONT-2_

- [x] 3. Add the pure helpers and their property tests
  - [x] 3.1 Create `app/lib/compose/morse_geometry.dart`
    - `SymbolSpan`, `symbolGap = 1`, `letterGap = 3`, `layoutLetter`, `letterWidth`, `layoutWord`, `wordWidth`, `wrapRows` as in the design pseudocode; ignore characters other than `.` and `-`
    - Imports only `package:morse_core` or other `lib/compose/` files (REQ-COMPOSE-1)
    - _Requirements: REQ-LOOK-9, REQ-LOOK-17_

  - [x] 3.2 Write property test for letter geometry in `app/test/morse_geometry_test.dart` (required)
    - **Property 5: Letter geometry**
    - **Validates: Requirements REQ-LOOK-9, REQ-LOOKAMEND-6, REQ-LOOKTEST-4**

  - [x] 3.3 Write property test for word geometry in `app/test/morse_geometry_test.dart` (required)
    - **Property 6: Word geometry**
    - **Validates: Requirements REQ-LOOK-17, REQ-LOOKTEST-4**

  - [x] 3.4 Write property test for row wrapping in `app/test/morse_geometry_test.dart` (required)
    - For all codes and all `maxUnits >= 3`
    - **Property 7: Row wrapping**
    - **Validates: Requirements REQ-LOOK-9, REQ-LOOKTEST-4**

  - [x] 3.5 Create `app/lib/compose/sentence_word_codes.dart`
    - `WordCode(start, end, letterCodes)` and `sentenceWordCodes(items, codes)` as in the design pseudocode; `letterCodes` null for a word with an Unknown_Letter_Item or an unmapped character
    - _Requirements: REQ-LOOK-17_

  - [x] 3.6 Write property test for word codes in `app/test/sentence_word_codes_test.dart` (required)
    - Ranges equal `guideWords(items)`; `sentenceText(items).substring(start, end)` equals each word; codes from `CodeTable().codes`; null exactly for Placeholder words
    - **Property 9: Sentence shapes come from the code table**
    - **Validates: Requirements REQ-LOOK-17, REQ-LOOKTEST-5**

  - [x] 3.7 Update `app/lib/compose/guide_step.dart`
    - `guideLineText` returns the five new step texts and `Hmm, that was $word. Press Undo and try again.` exactly as in REQ-LOOKAMEND-7
    - Keep the step 2 text as adjacent literals split as in the design so no single literal equals `I want some water please` (REQ-APPTEST-4)
    - Add `guideStepLabel(GuideStep)`: the step number, or 2 for `GuideHint`
    - Do not change `guideStep` (the Step_Function)
    - _Requirements: REQ-LOOK-18, REQ-LOOKAMEND-7_

  - [x] 3.8 Apply test change C and add the step-label property in `app/test/guide_step_test.dart` (required)
    - Line 36: `'Tap Space (or the big key) quickly for a dot, hold it for a dash.'` → `"Boo! Don't worry, I'm friendly. Tap Space (or the glowing key) quickly " 'for a dot, and hold it for a dash.'`
    - Lines 40 to 41: `"Type the first letter of each word in 'I want some water please': " 'I W S W P. Wait after each letter until it appears with a space.'` → `'Spell the first letters of "I want some water please": I W S W P. ' 'Pause after each letter until it settles.'`
    - Line 45: `'Now press Expand (or the Down arrow).'` → `'All five letters! Now press Expand (or the Down arrow).'`
    - Line 49: `'Press 1 (or click a sentence) to speak it.'` → `'Your sentences have arrived! Press 1 (or click one) to say it out loud.'`
    - Line 53: `'You did it. Sounder spoke a whole sentence from 5 letters.'` → `'You did it! Sounder spoke a whole sentence from 5 letters.'`
    - Line 60: `'That was IW. Press Undo and try again.'` → `'Hmm, that was IW. Press Undo and try again.'`
    - Line 64: `'That was \u25A1. Press Undo and try again.'` → `'Hmm, that was \u25A1. Press Undo and try again.'`
    - Add a property test: for all `GuideStep` values, `guideStepLabel` is in 1..5, equals the number for steps, and is 2 for every hint
    - **Property 15: Step label**
    - **Validates: Requirements REQ-LOOK-18, REQ-LOOKAMEND-7, REQ-LOOKTEST-6, REQ-LOOKTEST-10**

  - [x] 3.9 Create `app/lib/ui/screen_metrics.dart`
    - `ScreenLayoutKind`, `ScreenMetrics`, `wideBreakpoint = 900`, pure `screenLayoutFor(width)` as in the design pseudocode (widths below 320 treated as 320)
    - _Requirements: REQ-LOOK-5_

  - [x] 3.10 Write property test for the layout switch in `app/test/screen_metrics_test.dart` (required)
    - For all widths 320 to 1920: `kind == wide` if and only if `width >= 900`; explicit cases 899 and 900; all REQ-LOOK-5 field values for wide and narrow
    - **Property 3: Layout switch (function part)**
    - **Validates: Requirements REQ-LOOK-5, REQ-LOOKTEST-2**

  - [x] 3.11 Write property test for the key size in `app/test/screen_metrics_test.dart` (required)
    - Wide: `keyDiameter == 340`; narrow: `keyDiameter <= contentWidth − 32`; always `160 <= keyDiameter <= 340`; 256 at width 320
    - **Property 4: Key size**
    - **Validates: Requirements REQ-LOOK-5, REQ-LOOKAMEND-5, REQ-LOOKTEST-2**

- [x] 4. Checkpoint: foundation and helpers
  - Run `cd app && flutter test`; all tests pass (widgets still use the old style function and the palette aliases, so the existing suite stays green)
  - Run `git status -- packages/morse_core worker` and confirm no change
  - If a test outside changes A to E fails, stop and ask the user before changing it
  - Ensure all tests pass, ask the user if questions arise.

- [x] 5. Add the shape and ghost painters
  - [x] 5.1 Create `app/lib/ui/morse_shape_painter.dart`
    - `MorseShapePainter(rows, unit, color, rowGap)`: dot = filled circle of diameter `unit`, dash = filled pill `3 × unit` by `unit`; rows centred; `shouldRepaint` true only when rows, unit or colour differ
    - `MorseCode(code, unit, color, maxWidth)` widget that sizes itself to its rows and has no semantics
    - _Requirements: REQ-LOOK-9, REQ-LOOK-19, REQ-LOOK-23, REQ-LOOK-25, REQ-LOOKAMEND-6_

  - [x] 5.2 Create `app/lib/ui/ghost_mark.dart`
    - `GhostMood`, `ghostMoodFor(GuideStep)` (happy for steps 4 and 5 only), `GhostMark(size, mood, glow)` wrapped in `ExcludeSemantics`, `GhostPainter(mood)` with the design geometry in a 100 by 100 box: Text body, Night eyes and smile, Pumpkin cheeks, oval or arc eyes; `shouldRepaint` only when mood differs
    - Optional `SounderGlow.ghost` glow behind the mark; no SVG asset, no new package
    - _Requirements: REQ-LOOK-20, REQ-LOOK-21, REQ-LOOK-25_

  - [x] 5.3 Add the ghost-mood property to `app/test/guide_step_test.dart` (required)
    - For all `GuideStep` values (steps 1 to 5 and hints for generated words), `ghostMoodFor` is `happy` exactly for steps 4 and 5
    - **Property 11: Ghost face (function part)**
    - **Validates: Requirements REQ-LOOK-20, REQ-LOOKTEST-6**

- [x] 6. Restyle the Morse key
  - [x] 6.1 Restyle `app/lib/ui/on_screen_key.dart`
    - Add `diameter` (default 340), `pressedCaption = 'Pressed'`, `releasedCaption = 'Tap for a dot\nHold for a dash'`; keep `minHeight = 160`
    - Tree: same `Semantics` (label `Morse key`, value `pressed`/`released`) → opaque square `Listener` → `SizedBox.square(diameter)` → exactly one circular `DecoratedBox` → `Align(0, 0.55)` → exactly one caption `Text` (Inter 600 22)
    - Released: `RadialGradient([raised, panel])`, 3 px Ghost-light border, `SounderGlow.keyReleased`, Text caption. Pressed: Ghost-light fill, 5 px border, `SounderGlow.keyPressed`, `onGhostLight` caption. No animation, no ink
    - _Requirements: REQ-LOOK-10, REQ-LOOK-11, REQ-LOOK-27, REQ-LOOKAMEND-3, REQ-LOOKAMEND-4_

  - [x] 6.2 Redraw `app/lib/ui/partial_display.dart` as shapes
    - Add `isPressed` and `diameter` parameters; keep `partialSequence`; `unitFor(diameter) => diameter / 12` and `unit` getter
    - No `Text`; `Semantics(container, excludeSemantics)` with label `Current letter` and value `codeWords(partialSequence)`, or label `Current letter is empty`
    - `Align(0, -0.2)` → `FittedBox(scaleDown)` limited to `0.7 × diameter` by `0.4 × diameter` → `MorseCode` rows from `wrapRows(code, 8)`, 1 unit apart; empty partial draws `.-` at 40 % opacity; Text colour released, `onGhostLight` pressed
    - _Requirements: REQ-LOOK-9, REQ-LOOK-27, REQ-LOOKAMEND-2, REQ-LOOKAMEND-5, REQ-LOOKAMEND-6_

  - [x] 6.3 Create `app/lib/ui/morse_key_area.dart`
    - Square box of `diameter`, centred, with `SounderGlow.clearance` space above and below; `Stack[OnScreenKey(...), Positioned.fill(IgnorePointer(PartialDisplay(...)))]` so `PartialDisplay` is not a descendant of `OnScreenKey`
    - _Requirements: REQ-LOOK-4, REQ-LOOK-9, REQ-LOOK-27_

  - [x] 6.4 Write widget and property tests for `PartialDisplay` in `app/test/partial_display_test.dart`
    - For partials of length 0 to 12 and both press states: the painter's rows hold one dot per `.` and one dash per `-` in order; the `.-` hint at 40 % when empty; colours per press state; semantics value `codeWords(c)` or label `Current letter is empty`
    - **Property 8: Key shapes match the partial**
    - **Validates: Requirements REQ-LOOK-9, REQ-LOOKAMEND-2, REQ-LOOKAMEND-3, REQ-LOOKAMEND-6, REQ-LOOKTEST-8**

- [x] 7. Restyle the sentence card and the guide
  - [x] 7.1 Update `app/lib/ui/sentence_display.dart`
    - Add `fontSize` (default and `defaultFontSize` 36) and `lineHeight` (default 1.0); exactly one `Text` in Fraunces 600 (`SounderType.display`), `leadingDistribution: even`, `softWrap: true`, no `maxLines`, no `overflow`; semantics unchanged
    - _Requirements: REQ-LOOK-16, REQ-LOOK-27, REQ-LOOKAMEND-5_

  - [x] 7.2 Create `app/lib/ui/sentence_card.dart` with `WordCodePainter`
    - Panel card radius 24, padding 24; `Stack[Visibility(visible: empty, maintainSize/State/Animation: true, ExcludeSemantics(Text(emptyHint, Fraunces 500 34, mutedText))), SentenceDisplay(fontSize, lineHeight: 1.9), Positioned.fill(ExcludeSemantics(CustomPaint(WordCodePainter(...))))]`
    - `emptyHint = 'Your words will appear here\u2026'`
    - `WordCodePainter` lays out a `TextPainter` with the same span, style, `MediaQuery.textScalerOf`, text direction and width as the `Text`; draws each word's codes from `sentenceWordCodes(sentence, CodeTable().codes)` with `paintWordCodes` as in the design; skips null-code and multi-line words; `shouldRepaint` only when sentence, font size, scaler or colour differ
    - _Requirements: REQ-LOOK-16, REQ-LOOK-17, REQ-LOOK-25_

  - [x] 7.3 Write widget tests for the sentence card in `app/test/sentence_card_test.dart`
    - The painter receives codes from `CodeTable().codes`; the Empty_Hint keeps its space when text appears; shapes are excluded from semantics; painter word boxes equal the `RenderParagraph` boxes
    - **Property 9: Sentence shapes come from the code table (widget part)**
    - **Validates: Requirements REQ-LOOK-16, REQ-LOOK-17, REQ-LOOKTEST-8**

  - [x] 7.4 Restyle `app/lib/ui/target_row.dart`
    - `Wrap(spacing 8, runSpacing 8)` of five tiles, radius 16, padding 12 by 10; each `Semantics(container, same label as today, excludeSemantics)` → `Column[Text(letter, Fraunces 600 32), MorseCode(code, unit 6), status row]`
    - Done: Ghost-light fill, `onGhostLight` letter and shapes, `Text(tick)` and `Text(doneText)` in Inter 700 18. Next: Panel fill, 2 px Pumpkin border, `Text(nextText)` in Pumpkin. Pending: Panel fill, 1 px `controlOutline` border, `Text('')`
    - `tick = '\u2713'` kept; add `doneText = 'DONE'`; `nextText = 'NEXT'`; `letterFontSize = 32`, `statusFontSize = 18`
    - _Requirements: REQ-LOOK-19, REQ-LOOKAMEND-9_

  - [x] 7.5 Restyle `app/lib/ui/guide_panel.dart`
    - Add `ghostSize` (default 72); `Column[Row(end)[GhostMark(ghostSize, ghostMoodFor(step), glow: true), SizedBox(12), Expanded(speech bubble)], SizedBox(16), TargetRow(matched)]`
    - Bubble: Bubble fill, radius 22 with 6 px lower-left, padding 20; `Wrap(spaceBetween)[Text('STEP ${guideStepLabel(step)} OF 5', Inter 700 16, letter spacing 1.2, bubbleLabel), FilledButton(Skip guide or Close, sounderLinkStyle(onBubble: true))]`, then `Semantics(liveRegion: true, Text(guideLineText(step), Inter 500 24, bubbleText))`
    - Keep `lineFontSize = 24`, button labels and callbacks unchanged
    - _Requirements: REQ-LOOK-14, REQ-LOOK-18, REQ-LOOK-20, REQ-LOOKAMEND-7_

  - [x] 7.6 Write widget test for the ghost in `app/test/ghost_mark_test.dart`
    - The pumped `GuidePanel` passes `ghostMoodFor(step)` to its `GhostMark` for every step and a hint; the mark has no semantics node
    - **Property 11: Ghost face (widget part)**
    - **Validates: Requirements REQ-LOOK-20, REQ-LOOK-21, REQ-LOOKTEST-8**

- [x] 8. Restyle the header, Action_Bar, Candidates, Letters_Panel and messages
  - [x] 8.1 Create `app/lib/ui/screen_header.dart`
    - `ScreenHeader(onGuide, onLetters)`: `Wrap(alignment: spaceBetween)` with `GhostMark(size: 34, mood: neutral)`, `Semantics(header: true, Text('Sounder', Fraunces 700 30, text))`, and `FilledButton`s `Guide` and `Letters` with `sounderLinkStyle(onBubble: false)` (Inter 600 22, underlined, at least 48 by 48)
    - _Requirements: REQ-LOOK-13, REQ-LOOK-15, REQ-LOOKAMEND-8_

  - [x] 8.2 Restyle `app/lib/ui/action_bar.dart`
    - Remove `onGuide` and `onLetters`; `Column(stretch)[FilledButton('Speak', sounderPrimaryStyle(), height 68, glow SounderGlow.speak), SizedBox(12), row]`; row = three `Expanded` buttons Expand, Undo, Clear with 12 px gaps at 360 px or wider, else `Wrap(spacing 12, runSpacing 12)`
    - Expand keeps `Opacity(expandEnabled ? 1 : 0.5)` and `onPressed: expandEnabled ? onExpand : null` on `sounderOutlineStyle()`; Undo and Clear use `sounderSecondaryStyle()`
    - In `app/lib/ui/key_screen.dart`, only drop the two removed arguments from the `ActionBar` call (the full layout comes in task 9.1; Guide and Letters reappear there in the header)
    - _Requirements: REQ-LOOK-12, REQ-LOOK-13, REQ-LOOKAMEND-8, REQ-LOOKAMEND-10_

  - [x] 8.3 Apply test change B to `app/test/action_bar_test.dart` (required)
    - Lines 23 to 24: remove `onGuide: () {},` and `onLetters: () {},` from `_pumpBar`
    - Line 49: `const _otherLabels = ['Speak', 'Undo', 'Clear', 'Guide', 'Letters'];` → `const _otherLabels = ['Speak', 'Undo', 'Clear'];`
    - Line 52: description `'REQ-TOKENS-4: Expand is the button after Clear'` → `'REQ-TOKENS-4, REQ-LOOK-12: Expand is the button after Speak'`
    - Line 58: `expect(labels, ['Speak', 'Undo', 'Clear', 'Expand', 'Guide', 'Letters']);` → `expect(labels, ['Speak', 'Expand', 'Undo', 'Clear']);`
    - Lines 100 to 104: `expect(_colours(tester, label), (SounderColors.released, SounderColors.text), reason: label);` → `expect(_colours(tester, label), _expectedColours[label], reason: label);` with `_expectedColours = {'Speak': (SounderColors.ghostLight, SounderColors.onGhostLight), 'Undo': (SounderColors.panel, SounderColors.text), 'Clear': (SounderColors.panel, SounderColors.text)}`
    - Leave every other test in the file unchanged
    - _Requirements: REQ-LOOK-12, REQ-LOOKAMEND-8, REQ-LOOKTEST-10_

  - [x] 8.4 Restyle `app/lib/ui/candidate_list.dart`
    - Each Candidate stays a `FilledButton` with `sounderCandidateStyle(first: i == 0)` and semantic label `n. text`; child `Row[52 px number circle, SizedBox(16), Expanded(Text(candidate, Fraunces 600 32, text, softWrap))]`
    - First: Ghost-light circle with `onGhostLight` number and `SounderGlow.candidate` behind the button; others: Text circle with 1 px `panelBorder`, number in Night, Inter 700 24
    - The list starts 32 px below the item above it
    - _Requirements: REQ-LOOK-4, REQ-LOOK-13, REQ-LOOK-22, REQ-LOOKAMEND-13_

  - [x] 8.5 Restyle `app/lib/ui/letters_panel.dart`
    - Panel card radius 24, padding 20, `Wrap(spacing 20, runSpacing 12)` of 26 entries A to Z from `CodeTable().codes` at run time
    - Each: `Semantics(container, label as today, excludeSemantics)` → `Row(min)[Text(letter, key: ValueKey('letters-$letter'), Fraunces 600 28), SizedBox(10), MorseCode(code, unit 7, key: ValueKey('letters-code-$letter'))]`
    - _Requirements: REQ-LOOK-23_

  - [x] 8.6 Apply test change E to `app/test/letters_panel_test.dart` (required)
    - Line 43: `expect(text.data, '$letter  ${codeGlyphs(codes[letter]!)}');` → `expect(text.data, letter);` and `expect(tester.widget<MorseCode>(find.byKey(ValueKey('letters-code-$letter'))).code, codes[letter]);`
    - Keep the `code_glyphs.dart` import; add `import 'package:sounder/ui/morse_shape_painter.dart';`
    - _Requirements: REQ-LOOK-23, REQ-LOOKTEST-10_

  - [x] 8.7 Restyle the messages and the Fallback_View
    - `expansion_notice.dart`, `failure_message.dart`, `thinking_indicator.dart`, `tokens_message.dart`: Text on Night, Inter 400 24; Send and Cancel use `sounderSecondaryStyle()`
    - `app/lib/speech/fallback_view.dart`: Palette and `SounderType` only; Sentence through `SentenceDisplay(sentence, fontSize: 36)` with no card and no shapes; Close uses `sounderSecondaryStyle()`; Candidate text stays 36 px
    - Keep every text and callback unchanged
    - _Requirements: REQ-LOOK-13, REQ-LOOK-24_

- [x] 9. Wire the responsive Key_Screen and add the screen-level tests
  - [x] 9.1 Rebuild `app/lib/ui/key_screen.dart` with the responsive layout
    - Keep `Focus`, `_onKeyEvent`, `Ticker`, `_closeGuide` and every controller call unchanged
    - Add a `LayoutBuilder` calling `screenLayoutFor(constraints.maxWidth)`, inside `Center(ConstrainedBox(maxWidth: 1280))` and the existing `SingleChildScrollView`
    - Build `ScreenHeader`, `SentenceCard`, `GuidePanel` (with `ghostSize`), `MorseKeyArea`, `ActionBar`, the unchanged expansion-area list and `LettersPanel` once; place them as Wide_Layout (header, then a top-aligned `Row` of a 420 px left column [key area, bar] and a flexible right column [sentence card, guide, expansion area, letters], 32 px gap) or Narrow_Layout (one column: header, sentence card, guide, key area, bar, expansion area, letters)
    - Keep the Fallback_View layer as the last `Stack` child so the Key_Screen's `SentenceDisplay` is first in tree order
    - _Requirements: REQ-LOOK-6, REQ-LOOK-7, REQ-LOOK-8, REQ-LOOK-26, REQ-LOOK-27, REQ-LOOKAMEND-11, REQ-LOOKAMEND-12_

  - [x] 9.2 Remove the temporary palette aliases and the old button style
    - Delete the `// TEMP visual-identity` aliases from `sounder_colors.dart` so it holds exactly the 14 values, and delete `sounderButtonStyle()` from `sounder_button_style.dart`
    - Replace any remaining reference under `app/lib/` with the new constants and variants; no `Color(0x` literal outside `sounder_colors.dart`
    - _Requirements: REQ-LOOK-1, REQ-LOOK-13, REQ-LOOKAMEND-8_

  - [x] 9.3 Apply test change D to `app/test/key_screen_test.dart` (required)
    - Lines 130 to 139: `partialText` getter → `String get partialText => partialGlyphs(tester.widget<PartialDisplay>(find.byType(PartialDisplay)).partialSequence);` (every `expect(h.partialText, …)` stays)
    - Line 140: doc comment → `/// The caption on the On_Screen_Key: OnScreenKey.pressedCaption or releasedCaption.` (getter body unchanged)
    - Lines 432, 492, 513, 539, 545, 838, 850: `expect(h.keyLabel, 'Released');` → `expect(h.keyLabel, OnScreenKey.releasedCaption);`
    - Lines 390, 429, 481, 487, 508, 524, 532, 842: `expect(h.keyLabel, 'Pressed');` unchanged
    - About lines 584 to 594 (REQ-KEY-9 test): the `fontSize >= 32` check on the `Text` inside `PartialDisplay` → `expect(tester.widget<PartialDisplay>(find.byType(PartialDisplay)).unit, greaterThanOrEqualTo(20));`
    - Line 861: `isSemantics(label: 'Current letter', value: '\u00B7')` → `isSemantics(label: 'Current letter', value: 'dot')`
    - Line numbers are from the current file; match by content if they have shifted. Any other needed edit: stop and ask the user
    - _Requirements: REQ-LOOKAMEND-2, REQ-LOOKAMEND-4, REQ-LOOKAMEND-5, REQ-LOOKTEST-10_

  - [x] 9.4 Write the layout arrangement tests in `app/test/layout_test.dart` (required)
    - Pump `KeyScreen` at 899, 900, 320, 1024 and 1920 px: wide puts the Sentence_Card right of the Morse_Key_Area with a 420 px left column and content at most 1280 px; narrow puts the card above the key in the REQ-LOOK-7 order
    - The key area and Action_Bar buttons keep their rects when the Expansion_Notice, Thinking_Indicator, Failure_Message, Candidate_List or Letters_Panel appear, in both layouts; the expansion area keeps the D14 order
    - **Property 3: Layout switch (widget part)**
    - **Validates: Requirements REQ-LOOK-6, REQ-LOOK-7, REQ-LOOK-8, REQ-LOOKAMEND-11, REQ-LOOKAMEND-12, REQ-LOOKTEST-3**

  - [x] 9.5 Write the no-overflow tests in `app/test/layout_test.dart` (required)
    - At 320, 1024 and 1920 px, in every audited state (empty, keyed, pressed, each guide step, hint, notice, thinking, failure, tokens message, candidates, Letters_Panel open, Fallback_View): `tester.takeException()` is null, no horizontal `Scrollable`, every control within the viewport width, the header wraps at 320 px
    - **Property 12: No overflow**
    - **Validates: Requirements REQ-LOOK-8, REQ-LOOK-15, REQ-LOOKAMEND-12, REQ-LOOKTEST-3**

  - [x] 9.6 Write source-rule tests in `app/test/look_source_rules_test.dart` (required)
    - No file under `app/lib/` except `ui/sounder_colors.dart` contains `Color(0x`
    - No file under `app/lib/` or `app/web/` contains `fonts.googleapis.com` or `fonts.gstatic.com`
    - `app/pubspec.yaml` declares families `Fraunces` and `Inter` with assets under `assets/fonts/`, and both `OFL.txt` assets
    - `app/web/flutter_bootstrap.js` sets `fontFallbackBaseUrl` to `/no-font-fallback/`
    - Reuse no private helpers from `source_rules_test.dart`, which stays unchanged (change F)
    - _Requirements: REQ-LOOK-1, REQ-FONT-1, REQ-FONT-5, REQ-FONT-6, REQ-LOOKTEST-7_

  - [x] 9.7 Write unit tests for painter stillness in `app/test/painter_repaint_test.dart` (required)
    - `MorseShapePainter`, `GhostPainter` and `WordCodePainter` return false from `shouldRepaint` for equal inputs and true when an input differs
    - **Property 14: Stillness**
    - **Validates: Requirements REQ-LOOK-25**

  - [x] 9.8 Write the contrast audit widget test in `app/test/contrast_audit_test.dart`
    - In the audited states at 1024 and 320 px, every `RenderParagraph`'s (text colour, nearest opaque background) pair is in `textPairs` (both stops for the gradient; paragraphs under `Opacity` below 1 are the exempt pair)
    - **Property 2: Used pairs are registered**
    - **Validates: Requirements REQ-LOOK-2, REQ-LOOKTEST-8**

  - [x] 9.9 Write the glow clearance widget test in `app/test/glow_test.dart`
    - At 320, 1024 and 1920 px, no `RenderParagraph` that is not inside an opaque box lies within `SounderGlow.clearance` of a glowing box's rect
    - **Property 10: Glow clearance (widget part)**
    - **Validates: Requirements REQ-LOOK-4, REQ-LOOKTEST-8**

  - [x] 9.10 Write focus ring widget tests in `app/test/focus_ring_test.dart`
    - For each focusable control (header buttons, Speak, Expand, Undo, Clear, Skip guide/Close, Candidates, Send, Cancel, Fallback Close) the focused `side` is 3 px with `strokeAlignOutside`, Bubble text inside the Speech_Bubble and Ghost-light elsewhere
    - _Requirements: REQ-LOOK-14, REQ-LOOKTEST-8_

  - [x] 9.11 Record the test changes in `.kiro/evidence/LOG.md`
    - One entry per changed test file and line for changes A to E with the before and after assertion, plus any change the user approved under the stop-and-ask rule; note change F (`source_rules_test.dart` unchanged)
    - _Requirements: REQ-LOOKTEST-10, REQ-LOOKTEST-11_

- [x] 10. Final checkpoint: full suite and scope
  - Run `cd app && flutter test`; every test passes, including the unchanged `source_rules_test.dart`, `guide_panel_test.dart` and `expansion_screen_test.dart` (Property 13)
  - Run `cd packages/morse_core && dart test` and `cd worker && npm test`; both pass
  - Run `git status -- packages/morse_core worker .github/workflows/deploy.yml` and `git diff --stat` to confirm no file under `packages/morse_core/` or `worker/` and no deploy workflow change, no new package in `app/pubspec.yaml`, and no change to `key_screen_controller.dart`, `key_screen_state.dart`, `lib/input/`, `lib/net/` or `lib/store/`
  - If any existing test outside changes A to E fails or needs an edit, stop and ask the user before changing it
  - Ensure all tests pass, ask the user if questions arise.
  - _Requirements: REQ-LOOK-26, REQ-LOOKTEST-10, REQ-LOOKTEST-11, REQ-LOOKTEST-12_

### Browser fixes (amendment after task 10)

Two bugs seen in a real browser: the Expand label wrapped to `Expan` / `d` in the 420 px left column (V17), and the Word_Code_Shapes ran together with the last word's code squeezed (V18). Extra rules for tasks 11 to 15: change no behaviour, no Guide_Step logic, nothing under `packages/morse_core/` or `worker/`, and no existing test file (change G). New tests go in new files only. If an existing test fails, stop and ask the user (REQ-LOOKTEST-11).

- [x] 11. Keep the Action_Bar and Header labels on one line (superseded by task 16, V19: not built)
  - Amendment 2 replaces the `ButtonLabel`/`FittedBox` plan with fitted label sizes, because `action_bar_test.dart` reads each label as the direct `Text` child of its button. Do not create `button_label.dart` or `button_label_test.dart`; `action_row_test.dart` (task 16.3) covers REQ-LOOK-28.
  - [x] 11.1 (superseded by task 16.1, not built) Create `app/lib/ui/button_label.dart`
    - `class ButtonLabel extends StatelessWidget` with `const ButtonLabel(this.text, {super.key})`; build returns `FittedBox(fit: BoxFit.scaleDown, child: Text(text, maxLines: 1, softWrap: false))`
    - The `Text` sets no style, so the button's `DefaultTextStyle` from its style variant applies unchanged; no change to `sounder_button_style.dart`
    - Doc comment cites REQ-LOOK-28 and V17
    - _Requirements: REQ-LOOK-28, REQ-LOOK-13_

  - [x] 11.2 (superseded by tasks 16.2 and 18.1, not built) Use `ButtonLabel` in `app/lib/ui/action_bar.dart` and `app/lib/ui/screen_header.dart`
    - `action_bar.dart`: replace `const Text('Speak')`, `const Text('Expand')`, `const Text('Undo')`, `const Text('Clear')` with `const ButtonLabel('Speak')` and so on; keep `speakHeight`, `gap`, `speakRowGap`, `equalRowMinWidth`, the `Opacity`, the styles, the callbacks and the `Row`/`Wrap` switch unchanged
    - `screen_header.dart`: replace `const Text('Guide')` and `const Text('Letters')` with `const ButtonLabel('Guide')` and `const ButtonLabel('Letters')`; nothing else changes
    - Every button stays a `FilledButton` (V1); do not change Candidates, Skip guide or Close
    - Add REQ-LOOK-28 to the doc comments of both widgets
    - _Requirements: REQ-LOOK-28, REQ-LOOK-12, REQ-LOOK-13, REQ-LOOK-15_

  - [x] 11.3 (superseded by task 16.3, not built) Write the button label widget test in new file `app/test/button_label_test.dart` (required)
    - Pump the Key_Screen with `pumpLayoutScreen` from `layout_test.dart` at 320, 1024 and 1920 px; no `pumpAndSettle`
    - For each of Speak, Expand, Undo, Clear, Guide and Letters: the `Text` inside `find.widgetWithText(FilledButton, label)` has `maxLines == 1` and `softWrap == false` and a `FittedBox` ancestor with `fit == BoxFit.scaleDown` inside the button
    - Its `RenderParagraph` is one line: `didExceedMaxLines` is false and `textSize.height` equals a `TextPainter` of the same `text` and `textScaler` laid out at infinite width (dispose it)
    - Its painted rect (paragraph rect through `getTransformTo(null)`) lies inside the button's rect; at 1024 px this covers the Expand label in the 420 px left column
    - Every description starts with its requirement IDs and a colon
    - **Property 16: Button labels stay on one line**
    - **Validates: Requirements REQ-LOOK-28, REQ-LOOKTEST-14**

- [x] 12. Add the pure Sentence word spacing
  - [x] 12.1 Create `app/lib/compose/sentence_word_spacing.dart`
    - `minCodeGap = 12`, `spacingTolerance = 1e-6`, `maxSpacingPasses = 3`, `codeUnitFor(fontSize) => 0.12 * fontSize`
    - `WordSlot(index, line, left, right, bottom, codeWidth)` with `centre`, and `CodeSlot(index, line, left, right)`
    - `placeCode`, `placeSlots`, `spacingDeficit`, `spacingBound` and `sentenceWordSpacing({slotsAt, bound})` exactly as in the design section "Computing the Sentence word spacing"; `bound` is called at most once and only after 3 passes without reaching a zero deficit
    - Imports only `dart:math` (no Flutter, no `dart:ui`), so the unchanged REQ-COMPOSE-1 source rule passes
    - Doc comments cite REQ-LOOK-29, REQ-LOOK-30 and state the postconditions, loop invariant and termination bound
    - _Requirements: REQ-LOOK-29, REQ-LOOK-30_

  - [x] 12.2 Write the property test in new file `app/test/sentence_word_spacing_test.dart` (required)
    - `kiri_check`, fixed seed, at least 100 cases; generators: word lists of 0 to 12 words with glyph widths 5 to 120 px, code widths 0 to the line width, some words without codes; space widths 5 to 40 px; line widths 120 to 900 px
    - A pure test model of start-aligned greedy line breaking (`s` added to each space) builds the `WordSlot`s for `slotsAt(s)` and for the one-line `bound`; count the `slotsAt` calls
    - Check: `s >= 0`; `s <= spacingBound(oneLine)`; at `s` every placed slot keeps its code width and lies inside `[0, lineWidth]`; consecutive same-line slots are at least `minCodeGap − spacingTolerance` apart; `s == 0` when the layout at 0 has no deficit; at most `maxSpacingPasses` calls to `slotsAt`
    - Add example tests for `placeCode` at the left edge, the right edge and the middle
    - **Property 18: Sentence word spacing postcondition**
    - **Validates: Requirements REQ-LOOK-29, REQ-LOOK-30, REQ-LOOKTEST-14**

- [x] 13. Draw the word codes at the normal size with computed spacing
  - [x] 13.1 Add `wordSpacing` to `app/lib/ui/sentence_display.dart`
    - Optional constructor parameter `this.wordSpacing = 0` and `static TextStyle textStyle(double fontSize, double lineHeight, {double wordSpacing = 0})`
    - When `wordSpacing` is 0 the style is exactly the current one (no `wordSpacing` set); otherwise `copyWith(wordSpacing: wordSpacing)`
    - Still exactly one `Text`, the same semantics, `softWrap: true`, no `maxLines`, no `overflow`; the Fallback_View call `SentenceDisplay(sentence: sentence, fontSize: textFontSize)` stays as it is
    - _Requirements: REQ-LOOK-31, REQ-LOOK-27, REQ-LOOK-24_

  - [x] 13.2 Create `app/lib/ui/sentence_code_layout.dart`
    - `WordCodeRect(word, spans, rect, unit)`, `wordSlots(painter, words, fontSize, lineWidth)`, `wordCodeRects(painter, words, fontSize, width)` and `sentenceWordSpacingFor({text, styleAt, textScaler, textDirection, textHeightBehavior, words, fontSize, width})` as in the design sections "Painting word codes under the Sentence" and "Computing the Sentence word spacing"
    - Line index from `computeLineMetrics()`: the first line whose running bottom is below the box centre; skip null codes, zero-width codes, codes wider than the line and words with more than one box
    - Every `TextPainter` created here is disposed; empty text gives spacing 0
    - _Requirements: REQ-LOOK-17, REQ-LOOK-29, REQ-LOOK-30_

  - [x] 13.3 Update `app/lib/ui/sentence_card.dart`
    - Wrap the `Stack` in a `LayoutBuilder`; `width = constraints.maxWidth`; build `styleAt(s)` exactly as the current style (DefaultTextStyle merge, bold text) with `SentenceDisplay.textStyle(fontSize, lineHeight, wordSpacing: s)`; compute `spacing = sentenceWordSpacingFor(...)`
    - Pass `wordSpacing: spacing` to `SentenceDisplay`, and `style: styleAt(spacing)` and `wordSpacing: spacing` to `WordCodePainter`
    - `WordCodePainter`: add `final double wordSpacing` (optional, default 0); `shouldRepaint` also true when `wordSpacing` differs and still false for equal inputs; keep `words` and `textPainter()`
    - `paintWordCodes`: draw the rects from `wordCodeRects(painter, words, fontSize, size.width)` with the existing `_paintSpans`; remove the `0.25 × fontSize` space estimate and the `min(maxUnit, …)` unit; update its doc comment (V18)
    - Keep the Empty_Hint, the `Visibility`, the `ExcludeSemantics` and the card decoration unchanged
    - _Requirements: REQ-LOOK-17, REQ-LOOK-25, REQ-LOOK-29, REQ-LOOK-30_

  - [x] 13.4 Write the sentence spacing widget test in new file `app/test/sentence_spacing_test.dart` (required)
    - Pump `SentenceCard` with the Sentence `I W S W P` at card width 508 px with font size 52 (Wide_Layout at 1024 px) and at card width 288 px with font size 36 (Narrow_Layout at 320 px); no `pumpAndSettle`
    - Read the `WordCodePainter`, lay out `painter.textPainter()` at the painter's width, call `wordCodeRects`: 5 rects, each `wordWidth(letterCodes) × 0.12 × fontSize` wide and inside `[0, width]`; consecutive rects with the same `top` are at least `minCodeGap − spacingTolerance` apart
    - `SentenceDisplay.wordSpacing` equals `WordCodePainter.wordSpacing`; a pumped `FallbackView` has a `SentenceDisplay` with `wordSpacing == 0`
    - Repeat the rect and gap checks for the Sentence `JQ YJ QY` and expect `wordSpacing > 0`, so the spacing path runs in the test font
    - The Sentences are synthetic test data; descriptions start with their requirement IDs
    - **Property 17: Word codes at the normal size, at least 12 px apart (widget part)**
    - **Validates: Requirements REQ-LOOK-17, REQ-LOOK-29, REQ-LOOK-30, REQ-LOOK-31, REQ-LOOKTEST-14**

- [x] 14. Record change G in `.kiro/evidence/LOG.md`
  - One entry: the browser fixes V17 and V18 changed no existing test file (change G), list the three new test files, and note any change the user approved under the stop-and-ask rule
  - _Requirements: REQ-LOOKTEST-10, REQ-LOOKTEST-11_

- [x] 15. Final checkpoint: browser fixes (done 2026-12-04: `flutter test` 603 passed, 0 failed, 0 skipped; `dart test` 278 passed; `npm test` 212 passed; no change under `packages/morse_core`, `worker`, `.github`, `app/pubspec.yaml`, `app/lib/input`, `app/lib/net`, `app/lib/store` or `guide_step.dart`; tasks 12 and 13 changed no existing test file)
  - Run `cd app && flutter test` and report the pass, fail and skip counts
  - Confirm `glow_test.dart`, `sentence_card_test.dart`, `action_bar_test.dart`, `painter_repaint_test.dart`, `layout_test.dart`, `source_rules_test.dart` and every other existing test pass, and that `action_row_test.dart` (task 16.3), `sentence_spacing_test.dart` and `sentence_word_spacing_test.dart` pass
  - Run `git status -- app/test` and `git diff --stat -- app/test` and confirm that tasks 12 and 13 changed no existing test file beyond change H of amendment 2 (`key_screen_test.dart`, `layout_test.dart`, `guide_panel_test.dart`); only `sentence_spacing_test.dart` and `sentence_word_spacing_test.dart` are new from tasks 12 and 13
  - Run `git status -- packages/morse_core worker .github/workflows/deploy.yml app/pubspec.yaml app/lib/input app/lib/net app/lib/store app/lib/compose/guide_step.dart` and confirm no change
  - If any existing test fails or seems to need an edit, stop and ask the user before changing it
  - Ensure all tests pass, ask the user if questions arise.
  - _Requirements: REQ-LOOK-26, REQ-LOOKTEST-10, REQ-LOOKTEST-11, REQ-LOOKTEST-12, REQ-LOOKTEST-14_

### Browser UI fixes, amendment 2 (V19 to V28)

Ten fixes the user asked for after a second browser check. Rules: no file under `packages/morse_core/` or `worker/` changes and no package is added; every other existing behaviour stays; existing tests change only as change H lists (design section "Change H"); any other existing-test change needs the user's approval first (REQ-LOOKTEST-11). New tests go in new files.

- [x] 16. One Action_Bar row at 1.4 : 1 : 1 with one-line labels (item 1, V19)
  - [x] 16.1 Create `app/lib/ui/label_fit.dart` with `fittedSpanSize` and `fittedLabelSize` (TextPainter measure, at most 8 tries, every painter disposed; no `Color(0x` literal)
    - _Requirements: REQ-LOOK-28, REQ-LOOK-32_
  - [x] 16.2 Rewrite `app/lib/ui/action_bar.dart`: one `Row` at every width with flex 14 : 10 : 10, 12 px gaps, 8 px horizontal padding for Expand, Undo and Clear, `equalRowMinWidth = 0`; each label `Text(label, maxLines: 1, softWrap: false)` as the button's direct child at its fitted size (24, or 28 for Speak)
    - _Requirements: REQ-LOOK-12, REQ-LOOK-13, REQ-LOOK-28, REQ-LOOK-32_
  - [x] 16.3 Write `app/test/action_row_test.dart` (required): at 320, 1024 and 1920 px, Expand enabled and disabled, row geometry and one-line, unclipped labels inside their buttons; the same with the bundled Inter loaded, with Expand at 24 px
    - **Property 19: One row, one line**
    - **Validates: Requirements REQ-LOOK-28, REQ-LOOK-32, REQ-LOOKTEST-15**

- [x] 17. Hover, pressed and focus states on every button (item 2, V20)
  - [x] 17.1 In `app/lib/ui/sounder_button_style.dart`, resolve fill, label and side per state in `_base`: hovered Raised + Text + 2 px Ghost-light outline; pressed Panel + Text + outline; focused the 3 px ring (wins); disabled the rest look
    - _Requirements: REQ-LOOK-13, REQ-LOOK-14, REQ-LOOK-33, REQ-DISABLED-3_
  - [x] 17.2 Write `app/test/button_states_test.dart` (required): every variant in every state, 7:1 and registered pairs for hovered and pressed labels, and a real mouse hover over Undo
    - **Property 20: State looks**
    - **Validates: Requirements REQ-LOOK-33, REQ-LOOKTEST-15**

- [x] 18. Guide above the card, Header_Toggles, Letters at startup (items 3 to 5, V21 to V23)
  - [x] 18.1 `app/lib/ui/screen_header.dart`: `ScreenHeader(guideOn, lettersOn)` with defaults, and `HeaderToggle` (dot, label, `ON`/`OFF`, `Semantics(toggled:)` merged into the button); `sounderToggleStyle({on})`; Ghost_Tint and the new pairs in `sounder_colors.dart`
    - _Requirements: REQ-LOOK-1, REQ-LOOK-15, REQ-LOOK-35, REQ-LOOK-39_
  - [x] 18.2 `app/lib/ui/key_screen.dart`: guide above the Sentence_Card in both layouts, 16 px after the Action_Bar in the Narrow_Layout, pass the toggle states; `KeyScreenState.initial()` sets `lettersVisible: true`
    - _Requirements: REQ-LOOK-6, REQ-LOOK-7, REQ-LOOK-34, REQ-LOOKAMEND-11, REQ-LOOKAMEND-12_
  - [x] 18.3 Apply change H to `layout_test.dart` and `guide_panel_test.dart` (only the lines listed) and write `app/test/header_toggle_test.dart` (required): toggle look and semantics ON and OFF, Letters_Panel at startup on a first and a return visit
    - **Property 21: Order and startup; Property 22: Toggles**
    - **Validates: Requirements REQ-LOOK-34, REQ-LOOK-35, REQ-LOOKTEST-15, REQ-LOOKTEST-16**

- [x] 19. Bold key actions in the Guide_Line (item 6, V24)
  - [x] 19.1 Create `app/lib/compose/guide_emphasis.dart` (pure Dart) and draw the Guide_Line as `Text.rich` of `guideLineParts(step)` in `guide_panel.dart`; `guide_step.dart` unchanged
    - _Requirements: REQ-LOOK-36, REQ-LOOKAMEND-7_
  - [x] 19.2 Write `app/test/guide_emphasis_test.dart` (required): `kiri_check` property (seed 936001, 200 cases) and widget tests of the bold spans and the semantics label
    - **Property 23: Emphasis is styling only**
    - **Validates: Requirements REQ-LOOK-36, REQ-LOOKTEST-15**

- [x] 20. Pumpkin Expand and the Key_Hint (items 7 and 8, V25, V26)
  - [x] 20.1 `sounderPumpkinStyle()`, `GlowSpec.color`, `SounderGlow.expand` (not in `SounderGlow.all`), the `Night on Pumpkin` pair; the disabled Expand unchanged
    - _Requirements: REQ-LOOK-4, REQ-LOOK-38, REQ-LOOKAMEND-10_
  - [x] 20.2 `app/lib/ui/on_screen_key.dart`: the Key_Hint as one `Text.rich` with the stroked bold keycap, fitted to `0.72 × Key_Diameter` under the inherited `DefaultTextStyle`; semantics unchanged
    - _Requirements: REQ-LOOK-10, REQ-LOOK-11, REQ-LOOK-27, REQ-LOOK-37_
  - [x] 20.3 Apply change H to `key_screen_test.dart` (only the lines listed) and write `app/test/expand_style_test.dart` and `app/test/key_hint_test.dart` (required)
    - **Property 24: Key_Hint; Property 25: Expand look**
    - **Validates: Requirements REQ-LOOK-37, REQ-LOOK-38, REQ-LOOK-39, REQ-LOOKTEST-15, REQ-LOOKTEST-16**

- [x] 21. Chosen_Candidate and Candidate keyboard use (items 9 and 10, V27, V28)
  - [x] 21.1 `KeyScreenState.chosenCandidate`; `choose(n)` sets it before speech; a changed Sentence or a new Candidate_List clears it
    - _Requirements: REQ-LOOK-26, REQ-LOOK-40_
  - [x] 21.2 `app/lib/ui/candidate_list.dart`: chosen look (`sounderCandidateStyle(chosen:)`, `✓ SPOKEN` pill, `selected` semantics), `FocusTraversalGroup` with `OrderedTraversalPolicy`, and the Enter handler above each card
    - _Requirements: REQ-LOOK-22, REQ-LOOK-40, REQ-LOOK-41, REQ-CHOICE-3_
  - [x] 21.3 Write `app/test/chosen_candidate_test.dart` (required): click, number key and Enter choices; clearing; fit at 320, 1024 and 1920 px; Tab and Shift+Tab order; Enter on a focused Candidate, on the root and on Undo; Space with a Candidate focused
    - **Property 26: One chosen card; Property 27: Candidate keys**
    - **Validates: Requirements REQ-LOOK-40, REQ-LOOK-41, REQ-LOOKTEST-15**

- [x] 23. Follow-up decisions on amendment 2 (V29, V30)
  - [x] 23.1 `SounderColors.speakHover` #B8FBE2 and `expandHover` #FFB98A with their text pairs; `hoverBackground`/`hoverForeground` in `_base`, set for `sounderPrimaryStyle()` and `sounderPumpkinStyle()`
    - _Requirements: REQ-LOOK-33, REQ-LOOK-39_
  - [x] 23.2 `key_screen.dart`: Guide while ON calls `_closeGuide` (Skip guide), else `openGuide`; change H in `guide_panel_test.dart` lines 287, 289, 290; new test in `header_toggle_test.dart`; hover expectations and two tests in `button_states_test.dart`
    - **Property 20: State looks; Property 22: Toggles**
    - _Requirements: REQ-LOOK-33, REQ-LOOK-35, REQ-LOOKTEST-16_
  - [x] 23.3 Run `flutter test`: 591 passed, 0 failed, 0 skipped; record the test changes in `.kiro/evidence/LOG.md`

- [x] 22. Checkpoint and evidence for amendment 2
  - Run `cd app && flutter test` (586 passed, 0 failed, 0 skipped on 2026-12-04), `cd packages/morse_core && dart test` (278 passed) and `cd worker && npm test` (212 passed)
  - Confirm `git status -- packages/morse_core worker .github app/pubspec.yaml app/lib/input app/lib/net app/lib/store app/lib/compose/guide_step.dart` shows no change
  - Record change H in `.kiro/evidence/LOG.md` with each file, line, and assertion before and after
  - _Requirements: REQ-LOOKTEST-10, REQ-LOOKTEST-12, REQ-LOOKTEST-16_

## Notes

- Tasks marked with `*` are widget tests and are optional (REQ-LOOKTEST-8). Every other test task is required, as the user asked.
- Between tasks 8.2 and 9.1 the Guide and Letters buttons are temporarily absent from the Key_Screen, so tests that use them may fail in that window. The suite must be green again at checkpoint 10. Checkpoint 4 runs before that window.
- REQ-LOOKTEST-13 (walkthrough of the hosted build with screenshots and a network log) needs a deploy and a browser, so it is not a coding task and is not listed here. Do it after deployment.
- Each task cites requirement IDs; property tasks name their design property number.
- Tasks 11 to 15 fix the two browser bugs (V17, V18). Their three test tasks (11.3, 12.2, 13.4) are required, not optional, as the user asked, and they add new files only (change G).
- Tasks 16 to 22 are amendment 2 (V19 to V28). Task 16 supersedes task 11, which is marked done only so it is not built. Their existing-test edits are change H; tasks 12 to 15 add no further existing-test change.

## Task Dependency Graph

```json
{
  "waves": [
    { "id": 0, "tasks": ["1.1", "1.2", "1.3", "1.4", "2.1", "2.3", "3.1", "3.5", "3.7", "3.9"] },
    { "id": 1, "tasks": ["2.2", "2.4", "2.6", "2.7", "3.2", "3.6", "3.8", "3.10"] },
    { "id": 2, "tasks": ["2.5", "3.3", "3.11"] },
    { "id": 3, "tasks": ["3.4"] },
    { "id": 4, "tasks": ["4"] },
    { "id": 5, "tasks": ["5.1", "5.2", "6.1", "7.1"] },
    { "id": 6, "tasks": ["5.3", "6.2", "7.2", "7.4", "8.1", "8.2", "8.4", "8.5", "8.7"] },
    { "id": 7, "tasks": ["6.3", "6.4", "7.3", "7.5", "8.3", "8.6"] },
    { "id": 8, "tasks": ["7.6", "9.1"] },
    { "id": 9, "tasks": ["9.2"] },
    { "id": 10, "tasks": ["9.3", "9.4", "9.6", "9.7", "9.8", "9.9", "9.10"] },
    { "id": 11, "tasks": ["9.5"] },
    { "id": 12, "tasks": ["9.11"] },
    { "id": 13, "tasks": ["10"] },
    { "id": 14, "tasks": ["11.1", "12.1", "13.1"] },
    { "id": 15, "tasks": ["11.2", "12.2", "13.2"] },
    { "id": 16, "tasks": ["11.3", "13.3"] },
    { "id": 17, "tasks": ["13.4", "14"] },
    { "id": 18, "tasks": ["15"] },
    { "id": 19, "tasks": ["16.1", "17.1", "18.1", "19.1", "20.1", "21.1"] },
    { "id": 20, "tasks": ["16.2", "18.2", "20.2", "21.2"] },
    { "id": 21, "tasks": ["16.3", "17.2", "18.3", "19.2", "20.3", "21.3"] },
    { "id": 22, "tasks": ["22"] }
  ]
}
```
