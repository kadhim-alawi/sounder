# Design Document: visual-identity

## Overview

`visual-identity` gives Sounder the "spooky but kind" look of the three mockups before the demo video is recorded. It is a visual pass after the feature freeze. It changes colours, fonts, layout and drawing in `app/lib/ui/`, `app/lib/speech/fallback_view.dart`, `app/lib/main.dart`, `app/pubspec.yaml`, `app/web/` and a few pure helpers in `app/lib/compose/`. It changes no file in `packages/morse_core/` or `worker/`, and no behaviour: every key binding, controller method, state field, semantic label of a control, stored value and network call stays as it is.

The look has five parts: a new palette in one file (`sounder_colors.dart`) with every text/background pair checked at 7:1 and every information-carrying shape and control outline checked at 3:1; two bundled OFL fonts (Fraunces for display text, Inter for everything else) loaded from app assets, never from Google; a responsive layout with a 900 px breakpoint (two columns on wide screens, one column below); a round Morse key that draws the current letter as dot and dash shapes; and a friendly ghost (header mark and guide companion) drawn in our own code.

Requirements are derived from this design in the next phase. This document names planned requirement areas `REQ-LOOK-n` (visual behaviour) and `REQ-LOOKTEST-n` (tests and scope); no existing spec uses these area names. Where this design replaces an existing requirement, the section "Replaced and amended requirements" cites it exactly.

### Sources

- Fonts in Flutter: [Use a custom font (Flutter docs)](https://docs.flutter.dev/cookbook/design/fonts) describes the `flutter: fonts:` pubspec block, `family` and `asset` keys, and the supported `.ttf`/`.otf`/`.ttc` formats.
- Variable fonts: [FontWeight also controls the weight attribute of variable fonts (Flutter breaking change, stable in 3.41)](https://docs.flutter.dev/release/breaking-changes/font-weight-variation). Setting `fontWeight` now also sets the `wght` axis of a variable font, so one variable file per family serves weights 500 to 700. The repo pins Flutter 3.47.7 (`.github/workflows/deploy.yml`, and `flutter --version` locally), so this applies.
- Web loader: [Flutter web initialization](https://docs.flutter.dev/platform-integration/web/initialization) documents `fontFallbackBaseUrl` (default `https://fonts.gstatic.com/s/`) and the custom `web/flutter_bootstrap.js` template with `{{flutter_js}}` and `{{flutter_build_config}}`.
- Font files: [google/fonts `ofl/fraunces`](https://github.com/google/fonts/tree/main/ofl/fraunces) and [google/fonts `ofl/inter`](https://github.com/google/fonts/tree/main/ofl/inter). Each folder holds only variable files plus `OFL.txt`: `Fraunces[SOFT,WONK,opsz,wght].ttf` (360,440 bytes; axes opsz 9 to 144, wght 100 to 900, SOFT 0 to 100, WONK 0 to 1) and `Inter[opsz,wght].ttf` (876,576 bytes; axes opsz 14 to 32, wght 100 to 900). Both `OFL.txt` files declare no Reserved Font Name (checked: "Copyright 2018 The Fraunces Project Authors", "Copyright 2020 The Inter Project Authors").
- Glyph coverage, checked with fontTools on the downloaded files: Inter has U+2713 `✓`, U+2026 `…`, U+25A1 `□`, U+00B7, U+2013, U+2014 and curly quotes. Fraunces has `…`, U+00B7, U+2013 and curly quotes, but **not** `✓` or the Placeholder `□`.
- Flutter APIs checked in the pinned SDK through the dart MCP server (`rip_grep_packages` on `package:flutter`): `BorderSide.strokeAlignOutside`, `TextPainter.getBoxesForSelection`, `TextStyle.leadingDistribution`, `RadialGradient`, `BoxShadow`, `SemanticsService`.

Content from these sources was rephrased for compliance with licensing restrictions.

## Decisions (flagged for review)

- **V1. Every behaviour test keeps passing unchanged, which fixes several structural choices.** The tests find buttons with `find.widgetWithText(FilledButton, label)`, read the key caption as the only `Text` inside `OnScreenKey`, read the Sentence as the first `Text` inside the first `SentenceDisplay`, and check one `DecoratedBox` inside `OnScreenKey`. So: every button, including the header links Guide and Letters, Skip guide, Close and the Candidate cards, stays a `FilledButton` restyled with a `ButtonStyle`; `OnScreenKey` keeps exactly one `Text` (the caption) and one `DecoratedBox` (the circle); `SentenceDisplay` keeps exactly one `Text` with the whole Sentence; the empty hint and the word Morse shapes live outside `SentenceDisplay`, in the new `SentenceCard`.
- **V2. `PartialDisplay` stays as a widget type, drawn as shapes.** It moves inside the key area as an overlay above `OnScreenKey` (not a descendant of it), holds no `Text`, and keeps its own semantics node: label `Current letter` with the code as words for its value (`dot dash`), or `Current letter is empty`. Keeping the type keeps `find.byType(PartialDisplay)` and the REQ-KEY-12 identity test working.
- **V3. Pressed border width.** The key border is 3 px released and 5 px pressed. The request gives only "3 px", but the REQ-A11Y-5 widget test checks that the border width differs between the two states. Pressed is also shown by the caption `Pressed` and by the shapes changing colour, so the state never depends on colour alone.
- **V4. Round key, square hit area.** The key is drawn as a circle, but its `Listener` keeps the bounding square as its hit area. This is more forgiving for a person with limited motor control and keeps the REQ-A11Y-2 hit test of the centre unchanged.
- **V5. Focus ring.** Every focusable control shows a 3 px focus ring drawn outside its shape (`BorderSide.strokeAlignOutside`) while `WidgetState.focused` is set, as in key-screen D9. The ring is Ghost-light (#7CF5C8) everywhere except inside the speech bubble, where Ghost-light on Bubble is only 1.19:1. Inside the bubble the ring uses Bubble text (#14101F, 16.69:1).
- **V6. Done tiles use Text-on-ghost-light.** "Text on ghost-light filled tiles" is 1.19:1 and fails. Every text and shape on a Ghost-light fill (done tiles, Speak, the pressed key, the first Candidate number) uses #0E2A21 (11.48:1).
- **V7. Candidate text stays at 32 px.** The request says 30 px, but shorthand-expansion REQ-CHOICE-2 requires at least 32 px and `expansion_screen_test.dart` (REQ-CHOICE-2 test, about line 834) asserts `fontSize >= 32`. That test is not in the list of tests this spec may change, so Candidate text is Fraunces 600 at 32 px. Decided by the user (Q2, resolved): keep 32 px.
- **V8. Hint label.** The bubble label for the Guide_Hint reads `STEP 2 OF 5`, because a hint appears only while the visitor is keying the target letters.
- **V9. Ghost mark in code, not an SVG asset.** The request says "SVG". Flutter cannot draw SVG without a new package such as `flutter_svg`. The ghost is a `CustomPainter` with the same simple geometry (a path, two ovals, an arc), so no dependency and no asset is added. The geometry is our own.
- **V10. Content width.** On very wide screens the content is centred with a maximum width of 1280 px, so a Sentence line never runs across a 1920 px screen. Not stated in the request.
- **V11. No runtime font requests to Google.** Bundling the fonts is not enough on the web: when a glyph is missing from the bundled fonts, the Flutter web engine downloads a Noto fallback font from `fontFallbackBaseUrl`, which defaults to `fonts.gstatic.com`. This design (a) gives every Fraunces style `fontFamilyFallback: ['Inter']`, so `□` and `✓` come from bundled Inter; (b) sets `ThemeData(fontFamily: 'Inter')`, so no Material default falls back to Roboto; and (c) adds `app/web/flutter_bootstrap.js` that passes `fontFallbackBaseUrl: '/no-font-fallback/'`, a same-origin path with no fonts, so a glyph outside both fonts (for example an emoji in a Candidate) shows as a missing-glyph box instead of contacting Google. Separately, the default web build also loads CanvasKit from a Google CDN (`flutter build web --[no-]web-resources-cdn`, default on). That is existing behaviour and stays as it is (Q5, resolved: keep the default CDN). The README "Privacy" section states this in one added line (see "README and THIRD_PARTY changes").
- **V12. Word Morse in the sentence card is decoration.** It is drawn from `CodeTable().codes` at run time, for Letter_Items only. A word containing a Placeholder, or a word the paragraph breaks across lines, gets no shapes. The shapes are excluded from semantics. (Amended by V18: a word whose code at the normal Code_Unit is wider than the line also gets no shapes.)
- **V13. The empty hint keeps its space.** "Your words will appear here…" stays in the tree with `Visibility(maintainSize: true)` once the Sentence has text, so the card does not shrink when the first letter appears. On narrow screens the card sits above the key, so this stops the key from jumping on the first letter.
- **V14. Glow clearance.** A glow is a `BoxShadow` and tints whatever lies near the glowing box, whatever the paint order. Every glow in this design keeps a tint of at most 5 % at 32 px from its box edge, and the layout keeps every text that is not on an opaque surface at least 32 px from a glowing box. With a 5 % tint the weakest text pair still measures 7.30:1 (Muted text on Panel).
- **V15. Fraunces optical size.** Browsers apply Fraunces' `opsz` axis automatically from the font size; Flutter does not. Every style sets `FontVariation('opsz', size)` clamped to the font's axis range (Fraunces 9 to 144, Inter 14 to 32). `SOFT` and `WONK` keep the font defaults. Weight comes from `fontWeight` (Flutter 3.41 and later).
- **V16. Control outline colour (from Q4).** A 14th colour, Control outline #756A99, draws the outlines of controls and of target tiles that are neither done nor next: the Undo and Clear buttons and the other buttons sharing `sounderSecondaryStyle()` (Send, Cancel, Fallback Close), and the pending tiles. It measures 3.43:1 on Panel and 3.81:1 on Night, so these boundaries meet the WCAG 1.4.11 non-text threshold of 3:1. Panel border #3A3152 stays for decoration only: card edges (sentence card, Letters_Panel, Candidate cards after the first) and the number-circle edges.

- **V17. Button labels stay on one line (browser bug 1).** In the Wide_Layout the Action_Bar is 420 px wide, so Expand, Undo and Clear are each `(420 − 2 × 12) / 3 = 132` px wide, and after the 24 px side padding of the outline and secondary styles only 84 px remain for the label. Inter 600 at 24 px needs about that much for `Expand`, so the browser wrapped it to `Expan` / `d`. Every Action_Bar and Header label is now a `ButtonLabel`: one `Text` with `maxLines: 1` and `softWrap: false` inside `FittedBox(fit: BoxFit.scaleDown)`. A label that fits is drawn at full size; a label that does not is scaled down on one line. Buttons stay `FilledButton`s with the same styles and minimum sizes (V1, REQ-LOOK-13), so `find.widgetWithText(FilledButton, label)` and every existing test still find them. Candidates keep wrapping text (REQ-CHOICE-2), and Skip guide and Close in the Speech_Bubble are not changed.
- **V18. Word codes at the normal size, spread by word spacing (browser bug 2).** The old `paintWordCodes` used `unit = min(0.12 × fontSize, (box.width + 0.8 × space) / units)` with the space estimated as `0.25 × fontSize`. Under a narrow word with a long code (P, `.--.`, 11 units) the unit shrank, and the estimate did not match Fraunces' real space, so shapes of neighbouring words ran together. Now every drawn word's code uses the Code_Unit `0.12 × fontSize`, and the room comes from the text: the Sentence_Card computes a Sentence_Word_Spacing (extra width per space, `TextStyle.wordSpacing`) so that neighbouring codes on the same line are at least 12 px apart, and applies it identically to the `SentenceDisplay` `Text` and to the `WordCodePainter` `TextPainter`, so line breaks and word boxes still match. Two consequences: a code under a word at the start or end of a line can be wider than the word, so its box is shifted sideways just enough to stay inside the `SentenceDisplay` width (it never leaves the card); and a word whose code is wider than the whole line gets no shapes, like a word broken across lines (V12). The spacing applies only inside the Sentence_Card; the Fallback_View keeps `SentenceDisplay` with word spacing 0. The user chose computed spacing over a fixed larger spacing.

- **V19. One Action_Bar row at 1.4 : 1 : 1, labels fitted by size (amendment 2, item 1; amends V17).** Expand, Undo and Clear always share one `Row` with flex 14 : 10 : 10 and 12 px gaps; the `Wrap` below 360 px is removed (`ActionBar.equalRowMinWidth` is now 0). The three use 8 px horizontal padding instead of 24. Each label stays one `Text(maxLines: 1, softWrap: false)` as the direct child of its `FilledButton`, because `action_bar_test.dart` reads `(button.child as Text).data`; so V17's `ButtonLabel`/`FittedBox` is not built. Instead the Action_Bar measures each label with a `TextPainter` (`fittedSpanSize` in `label_fit.dart`) and passes the largest size up to 24 (28 for Speak) that fits the button's content width. With Inter the full 24 px fits even at 320 px: Expand gets `(288 − 24) × 14 / 34 − 16 − 4 ≈ 89` px for a label of about 84 px.
- **V20. Hover, pressed and focus on every button (item 2).** `_base` in `sounder_button_style.dart` resolves the state: hovered gives Raised #2A2340 fill, Text label and a 2 px Ghost-light outline; pressed (with or without hover) gives Panel #1F1A2E, one step darker than Raised, with the same label and outline; focus keeps the 3 px ring and wins over hover; disabled keeps the rest look (REQ-DISABLED-3). The label is always Text in these states, because Text is 13.27:1 on Raised and 15.06:1 on Panel, while a rest label such as Text-on-ghost-light or Bubble link would fail 7:1 on Raised. Amended by V29: Speak and the enabled Expand hover to a lighter tint instead.
- **V21. Guide above the Sentence_Card (item 3).** Wide right column: Guide_Panel, Sentence_Card, expansion area, Letters_Panel. Narrow: Header, Guide_Panel, Sentence_Card, Morse_Key_Area, Action_Bar, expansion area, Letters_Panel. The narrow layout adds 16 px after the Action_Bar so text below it stays 32 px from the new Expand glow (V14, V25).
- **V22. Header_Toggles (item 4).** Guide and Letters become `HeaderToggle` widgets: a `FilledButton` in `sounderToggleStyle(on:)` holding a 12 px dot, the label and the word `ON` or `OFF`. ON: 2 px Ghost-light border, Ghost_Tint fill, filled Ghost-light dot. OFF: 2 px Control outline border, transparent, hollow Control outline dot. A `Semantics(toggled: on)` inside the button merges into the button's node, so a screen reader hears "Guide, toggle button, on"; the dot and the ON/OFF word are excluded. Pressing Letters calls `toggleLetters`; pressing Guide is amended by V30.
- **V23. Letters_Panel at startup (item 5).** `KeyScreenState.initial()` sets `lettersVisible: true`. The Guide_Panel keeps its rule (shown unless Guide_Seen is stored), so a first visit shows both.
- **V24. Bold key actions (item 6).** The pure function `guideLineParts(step)` in the new `compose/guide_emphasis.dart` cuts `guideLineText(step)` into plain and bold runs; the panel draws them as one `Text.rich`. Joining the runs gives exactly `guideLineText(step)`, so `find.text`, the live-region label and `guide_step.dart` are unchanged. For a Guide_Hint the search starts after the word, so the user's word is never bold.
- **V25. Pumpkin Expand (item 7).** Enabled: `sounderPumpkinStyle()` (Pumpkin fill, Night label, 8.96:1, no border) inside a `DecoratedBox` with `SounderGlow.expand` (Pumpkin, alpha 0.30, blur 16, `tintAt(32)` about 0.0002). `GlowSpec` gains a `color` (default Ghost-light); `SounderGlow.all` stays the five Ghost-light glows so `glow_test.dart` is unchanged. Disabled: the outline style at opacity 0.5, as before.
- **V26. Key_Hint (item 8).** The caption becomes `Press ⟨Space⟩ or tap here` / `quick = dot · hold = dash` and, pressed, `Pressed` / `Release ⟨Space⟩ to finish` / `the symbol`. The line break stands for the first `·` of the requested text, so the hint fits inside the circle. The keycap is a span of the same `Text.rich` in Inter 700 with a stroked `TextStyle.background` (2 px, round joins), so `OnScreenKey` keeps one `Text` and one `DecoratedBox` (V1). Size: up to 18 px, fitted to `0.72 × Key_Diameter` with `fittedSpanSize` under the inherited `DefaultTextStyle`. A `FittedBox` was tried first and rejected: it reports the unscaled size, so the no-overflow test saw a 524 px wide paragraph at 320 px. Key semantics (`Morse key`, `pressed`/`released`) are unchanged.
- **V27. Chosen_Candidate (item 9).** `KeyScreenState.chosenCandidate` (1-based, nullable). `choose(n)` sets it before calling speech, so the mark shows in the next frame (principle 1) whatever the speech result; `_publish` clears it when the Sentence changes and `_send` clears it when a reply sets a new Candidate_List. While Expand is pending the old list and the mark stay (shorthand-expansion D13). The card gets a Ghost_Tint fill, a 3 px Ghost-light border (kept on hover), a `✓ SPOKEN` pill (Text-on-ghost-light on Ghost-light) and `Semantics(selected: true)`; its label stays `n. text`.
- **V28. Candidate keyboard use (item 10).** The list is a `FocusTraversalGroup(policy: OrderedTraversalPolicy())` with `NumericFocusOrder(i)` per card, so Tab goes 1, 2, 3, 4 and then leaves. Each card sits under a `Focus(canRequestFocus: false, skipTraversal: true)` whose `onKeyEvent` sees keys before the Key_Screen root while that card is focused: `keyActionFor(event) == KeyAction.speak` (non-repeat Enter or Numpad Enter key-down) calls `onChoose(n)` and is handled; every other key is ignored and reaches the root, so Space stays the Morse key and number keys keep working. With focus anywhere else Enter stays a Speak_Action.
- **V29. Lighter hover on Speak and Expand (user decision after amendment 2, amends V20).** Speak hovers to Speak_Hover #B8FBE2 under its Text-on-ghost-light label (13.07:1) and the enabled Expand to Expand_Hover #FFB98A under its Night label (11.18:1); both keep the 2 px Ghost-light outline. `_base` takes `hoverBackground` and `hoverForeground` (default Raised and Text), so every other button is unchanged. Pressed stays Panel with a Text label for every button. The two colours are derived constants in `sounder_colors.dart`, like Ghost_Tint, and both pairs are in `textPairs`.
- **V30. Guide while ON closes the guide (user decision, amends V22).** The Key_Screen passes `_closeGuide` as `onGuide` while the Guide_Panel is shown, and `openGuide` otherwise. `_closeGuide` is the Skip guide action: `closeGuide()` hides the panel and stores Guide_Seen in the background, then focus returns to the root so Space keeps keying. This replaces first-run-guide REQ-GUIDE-6's "while the panel is shown it stays shown"; one assertion of `guide_panel_test.dart` changes (change H).

The user accepted V1 to V15 as listed. V16 was added afterwards to record the user's Q4 decision. V17 and V18 were added after tasks 1 to 10 for the two bugs seen in a real browser; the user chose to amend this spec with computed word spacing. V19 to V28 were added for the ten fixes the user asked for after a second browser check (amendment 2, see the section "Amendment 2: ten browser UI fixes"). V29 and V30 record the user's decisions on the two questions amendment 2 raised.

### Out of scope and mockup differences

The written request is authoritative. These mockup details are not built. Accepted by the user as listed.

| Mockup | This design |
| --- | --- |
| Pressed caption `Holding: a dash` | Caption `Pressed` |
| Step 2 text that changes with progress (`Ooh, three letters already! Next is W: …`) | The fixed step 2 text from the request |
| Step 4 text `Press 1 to say the first one out loud.` | `Your sentences have arrived! Press 1 (or click one) to say it out loud.` |
| Key caption `Add letters to narrow the list` while Candidates are shown | No extra caption; released caption stays `Tap for a dot` / `Hold for a dash` |
| Ghost-light cursor bar in the sentence card | No cursor (also a blinking cursor would break REQ-KEY-12) |

Also out of scope: any change to `packages/morse_core/`, `worker/`, controller logic, key bindings, stored data, step logic, the Expansion_Notice, Thinking…, Failure_Message, Tokens_Message and Fallback_View texts, motion of any kind, CanvasKit hosting (V11), and font subsetting.

### Resolved questions

All five questions are resolved. Each entry keeps the original question and records the user's decision.

- **Q1. REQ-A11Y-3 luminance cap.** Key-screen REQ-A11Y-3 also says every background has a WCAG relative luminance of at most 0.2. The new palette breaks that clause on purpose: Bubble #F4F0FF is 0.888, Ghost-light #7CF5C8 is 0.738, and the Text-colour number circles are 0.888. This design keeps the 7:1 rule for every text/background pair and drops the luminance cap. `colors_test.dart` checks the cap, and it is rewritten under "old palette values".
  **Resolved: approved.** The luminance cap of 0.2 is dropped. 7:1 stays for every text pair; the only exception is the disabled Expand label (first-run-guide REQ-DISABLED-3).
- **Q2. Candidate size 30 or 32 px** (V7).
  **Resolved: 32 px.** Candidate text stays at 32 px, as shorthand-expansion REQ-CHOICE-2 requires. `expansion_screen_test.dart` is not changed.
- **Q3. Letters_Panel test.** `app/test/letters_panel_test.dart` line 43 asserts each entry's text is `'$letter  ${codeGlyphs(code)}'`. Codes drawn as shapes make this assertion false, and the test is not in the allowed list. Proposed change in "Changed tests", item E.
  **Resolved: approved.** Line 43 changes as in item E.
- **Q4. Panel border contrast.** Panel border #3A3152 on Panel is 1.40:1 and on Night 1.55:1. Should control boundaries meet 3:1?
  **Resolved: add a colour.** Control outline #756A99 is added for control outlines (Undo, Clear and the other secondary buttons, pending target tiles), see V16. Panel border #3A3152 stays for card edges. Measured ratios: 3.43:1 on Panel (#1F1A2E) and 3.81:1 on Night (#14101F). Both pairs join `graphicPairs` and are checked at 3:1 in `colors_test.dart`.
- **Q5. CanvasKit CDN.** Should the build also use `--no-web-resources-cdn` so no Google request happens at all (V11)? It adds about 1.5 MB of CanvasKit to our own host.
  **Resolved: no.** The default CanvasKit CDN stays; the deploy command is not changed. The README "Privacy" section gets one added line saying so (see "README and THIRD_PARTY changes").

### Notes for the requirements and tasks phases

- Only widget tests may be marked optional in tasks.md. The contrast test (`colors_test.dart`, including `graphicPairs`), the layout and no-overflow tests (`screen_metrics_test.dart`, `layout_test.dart`) and the source-rule tests (`look_source_rules_test.dart`) are required. `layout_test.dart` is a widget test but is required because it carries the no-overflow check (P12).
- New source rules go in `app/test/look_source_rules_test.dart`. `app/test/source_rules_test.dart` is not modified (change F).

## Architecture

```mermaid
graph TD
    main[main.dart: ProviderScope, MaterialApp theme fontFamily Inter] --> KS[KeyScreen]
    KS -->|watch| C[KeyScreenController / KeyScreenState - unchanged]
    KS --> LB[LayoutBuilder: screenLayoutFor width]
    LB -->|width >= 900| WIDE[WideLayout]
    LB -->|width < 900| NARROW[NarrowLayout]
    WIDE --> H[ScreenHeader: GhostMark, Sounder, Guide, Letters]
    WIDE --> LC[Left column 420 px: MorseKeyArea, ActionBar]
    WIDE --> RC[Right column: SentenceCard, GuidePanel, expansion area, LettersPanel]
    NARROW --> H
    NARROW --> ONE[One column: SentenceCard, GuidePanel, MorseKeyArea, ActionBar, expansion area, LettersPanel]
    LC --> MKA[MorseKeyArea]
    MKA --> OSK[OnScreenKey: circle, caption, Listener]
    MKA --> PD[PartialDisplay: shapes overlay, semantics Current letter]
    RC --> SC[SentenceCard]
    SC --> SD[SentenceDisplay: one Text]
    SC --> WC[WordCodePainter: decorative shapes]
    RC --> GP[GuidePanel: GhostMark mood, SpeechBubble, TargetRow]
    PD --> MSP[MorseShapePainter]
    WC --> MSP
    GP --> MSP
    LP[LettersPanel] --> MSP
    MSP --> GEO[compose/morse_geometry.dart - pure Dart]
    WC --> SWC[compose/sentence_word_codes.dart - pure Dart, CodeTable]
    SC --> SCL[ui/sentence_code_layout.dart: word spacing and Code_Boxes, V18]
    WC --> SCL
    SCL --> SWS[compose/sentence_word_spacing.dart - pure Dart, V18]
    KS --> FV[FallbackView layer - restyled only]
    subgraph Theme
      COL[sounder_colors.dart: palette + textPairs registry]
      TYP[sounder_type.dart: Fraunces / Inter styles]
      BTN[sounder_button_style.dart: primary, outline, secondary, link, candidate]
      GLW[sounder_glow.dart: glow specs]
    end
```

Layering stays as the steering requires: `lib/compose/` holds only pure Dart (geometry, word codes, guide texts and step label), `lib/ui/` draws, and no UI code classifies timing or decodes Morse.

### Layout

```mermaid
graph LR
    subgraph "Wide (>= 900 px)"
      direction TB
      W0[Header: ghost 34 px + Sounder | Guide  Letters]
      subgraph row [ ]
        direction LR
        WL[Left 420 px<br/>Key circle 340 px<br/>Speak full width 68 px<br/>Expand Undo Clear]
        WR[Right, flexible<br/>Sentence card<br/>Guide: ghost + bubble, tiles<br/>Tokens / Notice / Thinking / Failure / Candidates<br/>Letters panel]
      end
      W0 --> row
    end
```

```mermaid
graph TB
    subgraph "Narrow (320 to 899 px)"
      N0[Header, wraps at 320 px] --> N1[Sentence card] --> N2[Guide] --> N3[Key circle] --> N4[Speak] --> N5[Expand Undo Clear] --> N6[Expansion area] --> N7[Letters panel]
    end
```

The expansion area keeps the shorthand-expansion D14 order: Tokens_Message, Expansion_Notice, Thinking_Indicator, Failure_Message, Candidate_List. The Letters_Panel moves after it (first-run-guide G8 placed it before). In both layouts nothing in the right column, and nothing below the buttons on narrow screens, can move the key or the buttons: on wide screens the two columns are independent children of a `Row` aligned to the top, and on narrow screens everything that changes in the expansion area and the Letters_Panel lies below the buttons.

## Sequence Diagrams

### A press reaches the screen

```mermaid
sequenceDiagram
    participant U as User (Space or pointer)
    participant KS as KeyScreen root Focus / Listener
    participant C as KeyScreenController (unchanged)
    participant MKA as MorseKeyArea
    participant OSK as OnScreenKey
    participant PD as PartialDisplay
    U->>KS: key-down / pointer-down
    KS->>C: press(timeStamp)
    C-->>KS: new KeyScreenState(isPressed: true)
    KS->>MKA: rebuild(isPressed, partialSequence, diameter)
    MKA->>OSK: Ghost-light fill, 5 px border, strong glow, caption "Pressed"
    MKA->>PD: shapes in Text-on-ghost-light
    Note over OSK,PD: Same frame (REQ-KEY-8, under 50 ms). No animation.
    U->>KS: key-up / pointer-up
    KS->>C: release(timeStamp)
    C-->>KS: isPressed false, partialSequence "."
    KS->>MKA: radial fill, 3 px border, soft glow, caption "Tap for a dot / Hold for a dash", one dot shape
```

### Startup and fonts

```mermaid
sequenceDiagram
    participant B as Browser
    participant W as Worker (static assets, unchanged)
    participant E as Flutter web engine
    participant A as App
    B->>W: GET index.html, flutter_bootstrap.js
    B->>E: _flutter.loader.load({config: {fontFallbackBaseUrl: "/no-font-fallback/"}})
    E->>W: GET assets/FontManifest.json
    E->>W: GET assets/assets/fonts/fraunces/Fraunces-Variable.ttf
    E->>W: GET assets/assets/fonts/inter/Inter-Variable.ttf
    E->>A: runApp
    A->>A: KeyScreen builds with Fraunces / Inter styles
    Note over E: A glyph missing from both fonts is looked up under /no-font-fallback/ on our own origin, never fonts.gstatic.com
```

### Building one frame of the layout

```mermaid
sequenceDiagram
    participant KS as KeyScreen.build
    participant LB as LayoutBuilder
    participant L as screenLayoutFor
    participant G as guideStep / ghostMoodFor / guideStepLabel
    KS->>G: step from sentence, candidate count, success (unchanged rule)
    KS->>LB: builder(constraints)
    LB->>L: constraints.maxWidth
    L-->>LB: ScreenMetrics(kind, padding, keyDiameter, sentenceFontSize, ghostSize)
    LB-->>KS: WideLayout or NarrowLayout with the same child widgets
```

## Components and Interfaces

One widget file per component, as `structure.md` requires. Files marked new are added; the others are restyled.

| File | Status | Component |
| --- | --- | --- |
| `app/lib/ui/sounder_colors.dart` | replaced | Palette, `TextPair` registry |
| `app/lib/ui/sounder_type.dart` | new | Font families and text styles |
| `app/lib/ui/sounder_glow.dart` | new | Glow specs |
| `app/lib/ui/sounder_button_style.dart` | changed | Button style variants |
| `app/lib/ui/screen_metrics.dart` | new | `screenLayoutFor`, breakpoint, sizes |
| `app/lib/ui/screen_header.dart` | new | Header row |
| `app/lib/ui/ghost_mark.dart` | new | Ghost painter and `ghostMoodFor` |
| `app/lib/ui/morse_shape_painter.dart` | new | Paints dots and pills from geometry |
| `app/lib/ui/morse_key_area.dart` | new | Stack of `OnScreenKey` and `PartialDisplay` |
| `app/lib/ui/on_screen_key.dart` | changed | Round key, caption |
| `app/lib/ui/partial_display.dart` | changed | Shapes instead of text |
| `app/lib/ui/sentence_card.dart` | new | Card, empty hint, word codes |
| `app/lib/ui/sentence_display.dart` | changed | Fraunces, size parameter |
| `app/lib/ui/guide_panel.dart` | changed | Ghost, bubble, tiles |
| `app/lib/ui/target_row.dart` | changed | Tiles with shapes |
| `app/lib/ui/action_bar.dart` | changed | Speak, Expand, Undo, Clear |
| `app/lib/ui/candidate_list.dart` | changed | Cards with number circles |
| `app/lib/ui/letters_panel.dart` | changed | Panel card, shapes |
| `app/lib/ui/expansion_notice.dart`, `failure_message.dart`, `thinking_indicator.dart`, `tokens_message.dart` | palette and fonts only | Texts unchanged |
| `app/lib/speech/fallback_view.dart` | palette and fonts only | Texts unchanged |
| `app/lib/ui/key_screen.dart` | changed | Responsive layout, same handlers |
| `app/lib/compose/morse_geometry.dart` | new | Pure shape layout |
| `app/lib/compose/sentence_word_codes.dart` | new | Pure word ranges and codes |
| `app/lib/compose/guide_step.dart` | changed | New texts, `guideStepLabel` |
| `app/lib/ui/button_label.dart` | new (V17) | `ButtonLabel`: one-line, scale-down button label |
| `app/lib/ui/sentence_code_layout.dart` | new (V18) | `sentenceWordSpacingFor` and `wordCodeRects`: TextPainter-based layout of the Code_Boxes |
| `app/lib/compose/sentence_word_spacing.dart` | new (V18) | Pure `CodeSlot`, `placeCode`, `spacingDeficit`, `spacingBound`, `sentenceWordSpacing` |
| `action_bar.dart`, `screen_header.dart` | changed (V17) | Labels through `ButtonLabel` |
| `sentence_card.dart`, `sentence_display.dart` | changed (V18) | Computed word spacing; codes at the normal Code_Unit; `SentenceDisplay.wordSpacing` |
| `app/lib/main.dart` | changed | Theme `fontFamily: 'Inter'` |
| `app/pubspec.yaml` | changed | `fonts:` and licence `assets:` |
| `app/assets/fonts/fraunces/`, `app/assets/fonts/inter/` | new | Font files and `OFL.txt` |
| `app/web/flutter_bootstrap.js` | new | `fontFallbackBaseUrl` |
| `THIRD_PARTY.md` | new | Font attribution |
| `README.md` | changed | One line added to "Privacy" (Q5) |

`key_screen_controller.dart`, `key_screen_state.dart`, everything in `lib/input/`, `lib/net/`, `lib/store/`, `lib/speech/` (other than the Fallback_View styling) and the other `lib/compose/` files are not changed.

### SounderColors (`sounder_colors.dart`)

**Purpose**: the only place colour values are written. Also lists every text/background pair the screen uses, so the contrast test checks exactly those.

```dart
/// A foreground drawn directly on a background. REQ-LOOK-1, REQ-A11Y-3.
final class TextPair {
  const TextPair(this.name, this.foreground, this.background, {this.exempt = false});
  final String name;
  final Color foreground;
  final Color background;
  /// Only the disabled Expand label (REQ-DISABLED-3).
  final bool exempt;
}

abstract final class SounderColors {
  static const Color night = Color(0xFF14101F);        // background
  static const Color panel = Color(0xFF1F1A2E);
  static const Color panelBorder = Color(0xFF3A3152);  // card edges, decoration only
  static const Color controlOutline = Color(0xFF756A99); // control and pending-tile outlines (V16)
  static const Color raised = Color(0xFF2A2340);
  static const Color text = Color(0xFFF4F0FF);
  static const Color mutedText = Color(0xFFB9B0CF);
  static const Color ghostLight = Color(0xFF7CF5C8);   // actions, focus, glow
  static const Color onGhostLight = Color(0xFF0E2A21);
  static const Color pumpkin = Color(0xFFFF9B54);      // NEXT marker, ghost cheeks only
  static const Color bubble = Color(0xFFF4F0FF);
  static const Color bubbleText = Color(0xFF14101F);
  static const Color bubbleLabel = Color(0xFF4A3F66);
  static const Color bubbleLink = Color(0xFF3B3155);

  /// Every text/background pair drawn on screen. REQ-LOOK-2.
  static const List<TextPair> textPairs = [ /* see Data Models */ ];

  /// Non-text shapes that carry information (Morse shapes, focus rings,
  /// the NEXT border, control outlines), checked at 3:1. REQ-LOOK-3.
  static const List<TextPair> graphicPairs = [ /* see Data Models */ ];
}
```

**Responsibilities**: hold the 14 palette values; be the only file under `lib/` with a `Color(0x…)` literal (a new source-rule test checks this); list every pair in use.

### SounderType (`sounder_type.dart`)

```dart
abstract final class SounderType {
  static const String serif = 'Fraunces';
  static const String sans = 'Inter';

  /// Fraunces at [size] and [weight] (500, 600 or 700), with Inter as the
  /// fallback for glyphs Fraunces lacks (□, ✓) and opsz = size (V11, V15).
  static TextStyle display(double size, FontWeight weight, Color color);

  /// Inter at [size] and [weight] (400 to 700), opsz = size clamped 14..32.
  static TextStyle body(double size, FontWeight weight, Color color);
}
```

Widgets never rely on the theme for fonts: tests pump `MaterialApp(home: KeyScreen())` with no theme, so every `TextStyle` names its family.

### Button styles (`sounder_button_style.dart`)

All keep key-screen D9: no splash, transparent overlay, zero elevation, `animationDuration: Duration.zero`, `minimumSize` at least 48 by 48.

```dart
ButtonStyle sounderPrimaryStyle();    // Speak: Ghost-light fill, Text-on-ghost-light label, height 68, Inter 700 28
ButtonStyle sounderOutlineStyle();    // Expand: transparent, 2 px Text border, Inter 600 24, min 64 x 64
ButtonStyle sounderSecondaryStyle();  // Undo, Clear, Send, Cancel, Fallback Close: Panel fill, 2 px Control outline (V16), Inter 600 24, min 64 x 64
ButtonStyle sounderLinkStyle({required bool onBubble}); // Guide, Letters, Skip guide, Close in bubble: transparent, underlined, min 48 x 48
ButtonStyle sounderCandidateStyle({required bool first}); // Panel fill, radius 22, min height 80, border Ghost-light 2 px (first) or Panel-border 1 px (card edge, decoration; the card is identified by its number and text)

/// Shared rule: while WidgetState.focused, side = 3 px ring outside the shape,
/// Ghost-light, or Bubble text when onBubble (V5). REQ-LOOK-14.
WidgetStateProperty<BorderSide> focusRingSide({required BorderSide normal, Color ring = SounderColors.ghostLight});
```

The existing `sounderButtonStyle()` is removed; its callers move to the variants above.

### ButtonLabel (`button_label.dart`, V17)

```dart
/// A button label that never wraps: one Text on one line, scaled down only
/// when it is wider than the button's content area. REQ-LOOK-28.
class ButtonLabel extends StatelessWidget {
  const ButtonLabel(this.text, {super.key});
  final String text;
  // build: FittedBox(fit: BoxFit.scaleDown,
  //          child: Text(text, maxLines: 1, softWrap: false))
}
```

The `Text` sets no style, so it keeps the button's `DefaultTextStyle` (font, size, colour, underline) from the style variant. `FittedBox` lays the `Text` out unconstrained, so the `Text` is always one line, then scales it by `min(1, available width / label width)` (and the same for height). A label that fits is drawn at scale 1, unchanged. The button's `minimumSize` and padding come from the style, not the label, so every touch target keeps at least 48 by 48 (64 by 64 for Expand, Undo and Clear; REQ-LOOK-13). Semantics come from the `Text`, so each button's label is unchanged. `ButtonLabel` is used by Speak, Expand, Undo and Clear (`action_bar.dart`) and by Guide and Letters (`screen_header.dart`), and nowhere else.

### ScreenMetrics (`screen_metrics.dart`)

```dart
enum ScreenLayoutKind { narrow, wide }

/// Sizes for one viewport width. REQ-LOOK-5.
final class ScreenMetrics {
  final ScreenLayoutKind kind;
  final double pagePadding;      // 32 wide, 16 narrow
  final double contentWidth;     // min(width, 1280) - 2 * pagePadding
  final double leftColumnWidth;  // 420 wide; contentWidth narrow
  final double columnGap;        // 32 wide
  final double keyDiameter;      // 340 wide; min(340, contentWidth - 32) narrow
  final double sentenceFontSize; // 52 wide; 36 narrow
  final double guideGhostSize;   // 72, or 48 below 480 px
}

const double wideBreakpoint = 900;
ScreenMetrics screenLayoutFor(double width);
```

### ScreenHeader (`screen_header.dart`)

**Purpose**: logo left, Guide and Letters right, in a `Wrap(alignment: WrapAlignment.spaceBetween)` so it wraps at 320 px instead of overflowing.

```dart
class ScreenHeader extends StatelessWidget {
  const ScreenHeader({super.key, required this.onGuide, required this.onLetters});
  final VoidCallback onGuide;   // REQ-GUIDE-6
  final VoidCallback onLetters; // REQ-LETTERS-1
}
```

**Responsibilities**: `GhostMark(size: 34, mood: neutral)` excluded from semantics; `Sounder` in Fraunces 700 30 px, Text on Night, `Semantics(header: true)`; `FilledButton`s labelled `Guide` and `Letters` with `sounderLinkStyle(onBubble: false)`, Inter 600 22 px, underlined, at least 48 by 48 (REQ-GUIDE-17). Each label is `ButtonLabel('Guide')` / `ButtonLabel('Letters')` (V17, REQ-LOOK-28).

### GhostMark (`ghost_mark.dart`)

```dart
enum GhostMood { neutral, happy }

/// Neutral for steps 1 to 3 and the Guide_Hint; happy for steps 4 and 5. REQ-LOOK-20.
GhostMood ghostMoodFor(GuideStep step);

class GhostMark extends StatelessWidget {
  const GhostMark({super.key, required this.size, required this.mood, this.glow = false});
  final double size;  // 34 header, 72 or 48 guide
  final GhostMood mood;
  final bool glow;    // soft Ghost-light glow in the guide only
}

class GhostPainter extends CustomPainter {
  GhostPainter(this.mood);
  final GhostMood mood;
  @override bool shouldRepaint(GhostPainter old) => old.mood != mood;
}
```

Geometry in a 100 by 100 box, scaled to `size`: body path = semicircle head of radius 38 centred at (50, 42), straight sides down to y 84, then a hem of three equal downward scallops from x 12 to x 88; fill Text colour. Neutral eyes: ovals 9 by 13 at (37, 42) and (63, 42), Night. Happy eyes: arcs (upward curves, stroke 4) over the same centres. Smile: arc from (42, 58) to (58, 58) dipping to y 64, stroke 3.5, Night. Cheeks: Pumpkin circles of radius 5 at (29, 55) and (71, 55). No other colours. The whole mark is wrapped in `ExcludeSemantics`.

### MorseShapePainter (`morse_shape_painter.dart`)

**Purpose**: the one painter that turns a geometry layout into filled circles and pills. Used by `PartialDisplay`, `SentenceCard`, `TargetRow` and `LettersPanel`.

```dart
class MorseShapePainter extends CustomPainter {
  MorseShapePainter({required this.rows, required this.unit, required this.color, this.rowGap});
  final List<List<SymbolSpan>> rows; // from morse_geometry.dart
  final double unit;                 // px per geometry unit
  final Color color;
  @override bool shouldRepaint(MorseShapePainter old); // only when rows, unit or color differ
}

/// A widget wrapper that sizes itself to the laid-out rows. Has no semantics.
class MorseCode extends StatelessWidget {
  const MorseCode({super.key, required this.code, required this.unit, required this.color, this.maxWidth});
  final String code; // '.' and '-'
}
```

A dot is a filled circle of diameter `unit`; a dash is a filled stadium (pill) `3 × unit` wide and `unit` high.

### MorseKeyArea, OnScreenKey and PartialDisplay

```dart
/// Square box of keyDiameter, centred in its column, with 32 px clear space
/// above and below for the glow (V14).
class MorseKeyArea extends StatelessWidget {
  const MorseKeyArea({super.key, required this.diameter, required this.isPressed,
      required this.partialSequence, required this.onPress, required this.onRelease});
  // build: Stack[ OnScreenKey(...), Positioned.fill(IgnorePointer(PartialDisplay(...))) ]
}

class OnScreenKey extends StatefulWidget {
  const OnScreenKey({super.key, required this.isPressed, required this.onPress,
      required this.onRelease, this.diameter = 340});
  static const double minHeight = 160;               // kept
  static const String pressedCaption = 'Pressed';
  static const String releasedCaption = 'Tap for a dot\nHold for a dash';
}

class PartialDisplay extends StatelessWidget {
  const PartialDisplay({super.key, required this.partialSequence,
      this.isPressed = false, this.diameter = 340});
  final String partialSequence;   // kept field name
  /// Dot diameter for this key size: diameter / 12. REQ-LOOK-9.
  double get unit;
  static double unitFor(double diameter) => diameter / 12;
}
```

`OnScreenKey` tree (unchanged where tests look): `Semantics(container, button, label 'Morse key', value 'pressed'/'released', excludeSemantics)` → `Listener` (opaque, square) → `SizedBox.square(diameter)` → one `DecoratedBox(BoxDecoration(shape: circle, gradient or color, border, boxShadow))` → `Align(0, 0.55)` → one `Text` caption (Inter 600 22 px, centred). Released: `RadialGradient([raised, panel])`, 3 px Ghost-light border, glow `SounderGlow.keyReleased`, caption Text colour. Pressed: `ghostLight` fill, 5 px Ghost-light border, glow `SounderGlow.keyPressed`, caption Text-on-ghost-light.

`PartialDisplay` tree: `Semantics(container, label, value, excludeSemantics)` → `Align(0, -0.2)` → `MorseCode` rows from `wrapRows(partialSequence, maxUnits)` inside a `FittedBox(fit: scaleDown)` limited to `0.7 × diameter` wide and `0.4 × diameter` high. Empty partial: one dot and one dash (`'.-'`) at 40 % opacity of the shape colour (the hint). Shape colour: Text released, Text-on-ghost-light pressed. Semantics: label `Current letter` with value `codeWords(partialSequence)`, or label `Current letter is empty`.

### SentenceCard and SentenceDisplay

```dart
class SentenceCard extends StatelessWidget {
  const SentenceCard({super.key, required this.sentence, required this.fontSize});
  static const String emptyHint = 'Your words will appear here\u2026';
}

class SentenceDisplay extends StatelessWidget {
  const SentenceDisplay({super.key, required this.sentence, this.fontSize = 36,
      this.lineHeight = 1.0, this.wordSpacing = 0});   // wordSpacing: V18, REQ-LOOK-31
  static const double defaultFontSize = 36;
  /// wordSpacing 0 returns exactly the style used before V18 (no wordSpacing set).
  static TextStyle textStyle(double fontSize, double lineHeight, {double wordSpacing = 0});
}
```

`SentenceCard`: Panel `DecoratedBox`, radius 24, padding 24 → `Stack(children: [ Visibility(visible: empty, maintainSize/State/Animation: true, child: ExcludeSemantics(Text(emptyHint, Fraunces 500 34, Muted))), SentenceDisplay(fontSize, lineHeight: 1.9), Positioned.fill(ExcludeSemantics(CustomPaint(painter: WordCodePainter(...)))) ])`.

`SentenceDisplay` keeps its semantics (`Sentence` / `Sentence is empty`) and its single `Text`: Fraunces 600, `fontSize`, `height: lineHeight`, `leadingDistribution: even`, `softWrap: true`, no `maxLines`, no `overflow`. The Fallback_View uses `SentenceDisplay(sentence, fontSize: 36)` with the default line height and no card or shapes.

`WordCodePainter` lays out a `TextPainter` with the same `TextSpan`, style, `textScaler` (from `MediaQuery.textScalerOf`), `textDirection` and `maxWidth` as the `Text`, so the line breaks are identical, then draws each word's code centred under the word's glyph box (see Algorithms).

**Word spacing in the card (V18, REQ-LOOK-30).** `SentenceCard` wraps its `Stack` in a `LayoutBuilder`; `constraints.maxWidth` is the width of the `SentenceDisplay` `Text` (the card's inner width, because `SentenceDisplay` fills it with `SizedBox(width: double.infinity)`). In `build` it computes

```dart
final width = constraints.maxWidth;
// The style the SentenceDisplay Text resolves to, built as today
// (DefaultTextStyle merged with textStyle, plus bold when
// MediaQuery.boldTextOf), with wordSpacing s.
TextStyle styleAt(double s) {
  var style = defaults.style
      .merge(SentenceDisplay.textStyle(fontSize, lineHeight, wordSpacing: s));
  if (bold) style = style.merge(const TextStyle(fontWeight: FontWeight.bold));
  return style;
}
final spacing = sentenceWordSpacingFor(
  text: sentenceText(sentence), styleAt: styleAt, textScaler: scaler,
  textDirection: direction, textHeightBehavior: defaults.textHeightBehavior,
  words: sentenceWordCodes(sentence, CodeTable().codes),
  fontSize: fontSize, width: width);
```

and passes `wordSpacing: spacing` to `SentenceDisplay` and `style: styleAt(spacing)`, `wordSpacing: spacing` to `WordCodePainter`. Both therefore lay out the same text with the same `TextStyle.wordSpacing`, and the existing test that compares the painter's word boxes with the `RenderParagraph` boxes (`sentence_card_test.dart`) keeps passing unchanged. An empty Sentence gives spacing 0. `WordCodePainter` gains `final double wordSpacing` (default 0, so `painter_repaint_test.dart` compiles unchanged) and `shouldRepaint` also returns true when `wordSpacing` differs; equal inputs still return false (REQ-LOOK-25). The painter's public `textPainter()` and `words` stay, and `paint` calls `paintWordCodes`, which now draws the rects from `wordCodeRects` (see Algorithms).

```dart
/// sentence_code_layout.dart (lib/ui, uses TextPainter)
/// One drawn word's Code_Box: the word, its spans and its rect. REQ-LOOK-29.
final class WordCodeRect {
  final WordCode word;
  final List<SymbolSpan> spans;  // layoutWord(word.letterCodes!)
  final Rect rect;               // width wordWidth × unit, height unit
  final double unit;             // codeUnitFor(fontSize) = 0.12 × fontSize
}

/// The Code_Boxes for a TextPainter already laid out at [width]. Pure apart
/// from reading the painter. REQ-LOOK-17, REQ-LOOK-29.
List<WordCodeRect> wordCodeRects(TextPainter painter, List<WordCode> words,
    double fontSize, double width);

/// The Sentence_Word_Spacing for this text at [width]. REQ-LOOK-30.
double sentenceWordSpacingFor({required String text,
    required TextStyle Function(double wordSpacing) styleAt,
    required TextScaler textScaler, required TextDirection textDirection,
    TextHeightBehavior? textHeightBehavior, required List<WordCode> words,
    required double fontSize, required double width});
```

`sentenceWordSpacingFor` builds and disposes its own `TextPainter`s and turns each layout into `CodeSlot`s; the iteration itself is the pure `sentenceWordSpacing` in `lib/compose/sentence_word_spacing.dart`, which imports no Flutter library (REQ-COMPOSE-1, checked by the unchanged `source_rules_test.dart`).

### GuidePanel and TargetRow

```dart
class GuidePanel extends StatelessWidget {
  const GuidePanel({super.key, required this.step, required this.matched,
      required this.onClose, this.ghostSize = 72});
  static const double lineFontSize = 24; // kept, REQ-GUIDE-16
}

class TargetRow extends StatelessWidget {
  const TargetRow({super.key, required this.matched});
  static const String tick = '\u2713';   // kept
  static const String doneText = 'DONE'; // new, separate Text
  static const String nextText = 'NEXT'; // was 'next'
  static const double letterFontSize = 32;
  static const double statusFontSize = 18;
}
```

`GuidePanel`: `Column[ Row(crossAxisAlignment: end)[ GhostMark(ghostSize, ghostMoodFor(step), glow: true), SizedBox(12), Expanded(SpeechBubble) ], SizedBox(16), TargetRow(matched) ]`. The same rows show in every step (first-run-guide G3). The bubble is a `DecoratedBox` with Bubble colour and `BorderRadius.only(topLeft: 22, topRight: 22, bottomRight: 22, bottomLeft: 6)`, padding 20, holding: `Wrap(spaceBetween)[ Text('STEP n OF 5', Inter 700 16, letter spacing 1.2, Bubble label), FilledButton(Skip guide or Close, sounderLinkStyle(onBubble: true), Bubble link) ]`, then `Semantics(liveRegion: true, Text(guideLineText(step), Inter 500 24, Bubble text))`. `n` is `guideStepLabel(step)`.

`TargetRow`: a `Wrap(spacing 8, runSpacing 8)` of five tiles, radius 16, padding 12 by 10. Each tile is `Semantics(container, label as today, excludeSemantics)` → `Column[ Text(letter, Fraunces 600 32), MorseCode(code, unit 6), Row[ status ] ]`.

| Tile | Fill | Border | Letter and shapes | Status line |
| --- | --- | --- | --- | --- |
| done (`index < matched`) | Ghost-light | none | Text-on-ghost-light | `Text('✓')` + `Text('DONE')`, Inter 700 18, Text-on-ghost-light |
| next (`index == matched`) | Panel | 2 px Pumpkin | Text | `Text('NEXT')`, Inter 700 18, Pumpkin |
| pending | Panel | 1 px Control outline (V16) | Text | `Text('')` (keeps tile heights equal) |

Done, next and pending differ by text and border, not only by colour (REQ-GUIDE-18).

### ActionBar (`action_bar.dart`)

```dart
class ActionBar extends StatelessWidget {
  const ActionBar({super.key, required this.onSpeak, required this.onUndo,
      required this.onClear, required this.onExpand, required this.expandEnabled});
  // onGuide and onLetters are removed; the header owns them.
}
```

Build: `Column(stretch)[ FilledButton('Speak', primary, height 68, full width, glow SounderGlow.speak), SizedBox(12), row ]`. `row` is a `Row` of three `Expanded` buttons with 12 px gaps when the bar is at least 360 px wide, otherwise a `Wrap(spacing 12, runSpacing 12)` with natural widths. Order: Expand (`Opacity(expandEnabled ? 1 : 0.5)` around a `FilledButton` with `onPressed: expandEnabled ? onExpand : null`, as first-run-guide D7), Undo, Clear. In tree order the bar's `FilledButton`s are Speak, Expand, Undo, Clear.

Labels (V17, REQ-LOOK-28): the child of each of the four `FilledButton`s is `ButtonLabel('Speak')`, `ButtonLabel('Expand')`, `ButtonLabel('Undo')` and `ButtonLabel('Clear')`. The constants `speakHeight`, `gap`, `speakRowGap` (20) and `equalRowMinWidth`, the `Opacity`, the styles and the row/`Wrap` switch stay as they are. In the 420 px left column the Expand label is now one line instead of two, so the Expand button keeps its 64 px minimum height and its label is centred in it, lower than the first line of the old two-line label. That only increases the distance between the Expand label and the Speak glow box, so the glow clearance (V14, Property 10, `glow_test.dart`) still holds with no test change.

### CandidateList (`candidate_list.dart`)

Each Candidate is a `FilledButton` with `sounderCandidateStyle(first: i == 0)` and the semantic label `n. text` (unchanged). Child: `Row(crossAxisAlignment: center)[ number circle 52 px, SizedBox(16), Expanded(Text(candidate, Fraunces 600 32, Text, softWrap)) ]`. Number circle: first = Ghost-light fill with `Text('1')` in Text-on-ghost-light; others = Text-colour fill, 1 px Panel-border, number in Night. Inter 700 24. The first card also carries `SounderGlow.candidate` through a `DecoratedBox` behind the button. The list starts 32 px below whatever is above it (V14).

### LettersPanel (`letters_panel.dart`)

Panel card, radius 24, padding 20, `Wrap(spacing 20, runSpacing 12)` of 26 entries. Each entry: `Semantics(container, label 'W: dot dash dash', excludeSemantics)` → `Row(min)[ Text(letter, key: ValueKey('letters-$letter'), Fraunces 600 28, Text), SizedBox(10), MorseCode(code, unit 7, Text, key: ValueKey('letters-code-$letter')) ]`. The panel still has exactly 26 `Text` widgets, in A to Z order, with the existing keys. The letters are still read from `CodeTable().codes` at run time.

### KeyScreen (`key_screen.dart`)

The `Focus`, `_onKeyEvent`, `Ticker`, `_closeGuide` and controller calls are unchanged. `build` adds a `LayoutBuilder` that calls `screenLayoutFor(constraints.maxWidth)` and returns the wide or narrow arrangement inside `Center(ConstrainedBox(maxWidth: 1280))` and the existing `SingleChildScrollView`. The same child widgets are built once and placed by the arrangement:

```dart
final header = ScreenHeader(onGuide: controller.openGuide, onLetters: controller.toggleLetters);
final sentence = SentenceCard(sentence: state.sentence, fontSize: m.sentenceFontSize);
final guide = state.guideVisible ? GuidePanel(step: step, matched: matchedCount(words), onClose: _closeGuide, ghostSize: m.guideGhostSize) : null;
final key = MorseKeyArea(diameter: m.keyDiameter, isPressed: state.isPressed, partialSequence: state.partialSequence, onPress: controller.press, onRelease: controller.release);
final bar = ActionBar(onSpeak: ..., onUndo: controller.undo, onClear: controller.clear, onExpand: controller.expand, expandEnabled: check is TokensReady);
final expansionArea = <Widget>[ /* unchanged list and order */ ];
final letters = state.lettersVisible ? const LettersPanel() : null;
```

The Fallback_View layer stays as the last child of the `Stack`, so the Key_Screen's `SentenceDisplay` stays first in tree order.

### Fonts and assets

```yaml
# app/pubspec.yaml (flutter section)
flutter:
  uses-material-design: true
  assets:
    - assets/fonts/fraunces/OFL.txt
    - assets/fonts/inter/OFL.txt
  fonts:
    - family: Fraunces
      fonts:
        - asset: assets/fonts/fraunces/Fraunces-Variable.ttf
    - family: Inter
      fonts:
        - asset: assets/fonts/inter/Inter-Variable.ttf
```

- The font files are the unmodified upstream files from google/fonts, renamed only to drop `[`, `]` and `,` from the asset path: `Fraunces[SOFT,WONK,opsz,wght].ttf` → `Fraunces-Variable.ttf`, `Inter[opsz,wght].ttf` → `Inter-Variable.ttf`. Neither licence declares a Reserved Font Name, and the font data is not changed. The italic files are not bundled.
- No `weight:` lines: each family has one variable file, and `fontWeight` sets its `wght` axis (Flutter 3.41 and later). Declaring a weight on a variable file would not add a weight.
- `OFL.txt` sits next to each font and is also declared as an asset, so the hosted build carries the licence with the font, as OFL condition 2 asks.
- `app/lib/main.dart`: `MaterialApp(theme: ThemeData(fontFamily: SounderType.sans), ...)`.
- `app/web/flutter_bootstrap.js`:

```js
{{flutter_js}}
{{flutter_build_config}}

// Glyphs missing from the bundled fonts are never fetched from Google
// (visual-identity V11). The path holds no fonts on our own origin.
_flutter.loader.load({
  config: { fontFallbackBaseUrl: "/no-font-fallback/" },
});
```

- `THIRD_PARTY.md` (new root file, listed in `structure.md`): one entry per font with name, upstream URL, copyright line, licence (SIL OFL 1.1), the path of the bundled copy and of its `OFL.txt`, and a note that the file name was changed and the font data was not.

### README and THIRD_PARTY changes

- `THIRD_PARTY.md` does not exist yet (checked); it is created with the two font entries above. It is already listed as a root file in `structure.md`, so that file needs no change.
- `README.md`, section `## Privacy` (line 72 today): one line is appended as the last item of the section's bullet list, after the "On the device." item. The text is exactly:

  `The Flutter web engine (CanvasKit) is loaded from Google's CDN when the page opens; Sounder's own fonts are bundled and no font is loaded from Google.`

  It is written as a list item (`- ` followed by that text) to match the section's format, with no bold lead-in and no other wording change. No other README line changes.
- The deploy workflow (`.github/workflows/deploy.yml`) is not changed: no `--no-web-resources-cdn` flag (Q5, resolved).

## Data Models

### Palette and pairs

Ratios are WCAG 2.x contrast ratios computed from the 8-bit sRGB values (formula already used in `app/test/colors_test.dart`).

| Colour | Hex | Relative luminance |
| --- | --- | --- |
| Night | #14101F | 0.0062 |
| Panel | #1F1A2E | 0.0123 |
| Panel border | #3A3152 | 0.0371 |
| Control outline | #756A99 | 0.1639 |
| Raised | #2A2340 | 0.0206 |
| Text | #F4F0FF | 0.8877 |
| Muted text | #B9B0CF | 0.4587 |
| Ghost-light | #7CF5C8 | 0.7376 |
| Text on ghost-light | #0E2A21 | 0.0186 |
| Pumpkin | #FF9B54 | 0.4534 |
| Bubble | #F4F0FF | 0.8877 |
| Bubble text | #14101F | 0.0062 |
| Bubble label | #4A3F66 | 0.0597 |
| Bubble link | #3B3155 | 0.0378 |

`SounderColors.textPairs`, every pair used for text:

| Pair | Where | Ratio | Result |
| --- | --- | --- | --- |
| Text on Night | header, Expand label, notice, Thinking…, Failure, Tokens, Fallback_View | 16.69 | pass |
| Text on Panel | sentence, cards, tiles, Undo, Clear, Send, Cancel, Letters | 15.06 | pass |
| Text on Raised | key caption (released, gradient outer stop) | 13.27 | pass |
| Muted text on Panel | empty hint in the sentence card | 8.17 | pass |
| Text-on-ghost-light on Ghost-light | Speak, pressed caption, done tiles, first number | 11.48 | pass |
| Night on Text | numbers 2 to 4 in Text-colour circles | 16.69 | pass |
| Bubble text on Bubble | step text | 16.69 | pass |
| Bubble label on Bubble | `STEP n OF 5` | 8.55 | pass |
| Bubble link on Bubble | Skip guide, Close | 10.68 | pass |
| Pumpkin on Panel | `NEXT` | 8.08 | pass |
| Text at 0.5 opacity on Night | disabled Expand label | 4.86 | exempt (REQ-DISABLED-3) |

The released key fill is a radial gradient from Raised to Panel, so the caption is checked against both stops (13.27 and 15.06). Pairs checked and rejected, so not used anywhere:

| Pair | Ratio | Fix in this design |
| --- | --- | --- |
| Text on Ghost-light (done tiles as the request literally reads) | 1.19 | Text-on-ghost-light (V6) |
| Ghost-light focus ring on Bubble | 1.19 | Bubble-text ring inside the bubble (V5) |
| Text on Pumpkin | 1.86 | Pumpkin is only a border and a text colour on Panel |
| Muted text on Raised | 7.20 | Passes, but with little margin; Muted is used only on Panel |
| Muted text on Panel under a 15 % glow tint | 6.41 | Glow clearance (V14) |

Glow tint check (V14): text on Night with a 5 % Ghost-light tint (#191B27) is 15.28 for Text and 8.29 for Muted. On Panel with a 5 % tint (#242536) it is 13.46 for Text and 7.30 for Muted. Both pass, so a 5 % tint is the limit.

`SounderColors.graphicPairs`, non-text shapes that carry information, checked at 3:1 (WCAG 1.4.11):

| Pair | Ratio |
| --- | --- |
| Text shapes on Raised (key, released) | 13.27 |
| Text-on-ghost-light shapes on Ghost-light (key, pressed; done tiles) | 11.48 |
| Text shapes on Panel (tiles, Letters, sentence) | 15.06 |
| Hint shapes: Text at 40 % on Raised | 3.37 |
| Ghost-light focus ring on Night / Panel | 14.02 / 12.65 |
| Bubble-text focus ring on Bubble | 16.69 |
| Pumpkin border on Panel (next tile) | 8.08 |
| Control outline on Panel (Undo, Clear, Send, Cancel, pending tiles) | 3.43 |
| Control outline on Night (Fallback Close and any secondary button drawn on Night) | 3.81 |

The Control outline ratios were computed with the WCAG 2.x formula from the 8-bit values: luminance of #756A99 is 0.1639, so on Panel (0.0123) the ratio is 3.4348 and on Night (0.0062) it is 3.8072. Under the 5 % glow tint of V14 the outline still measures 3.07:1 on tinted Panel (#242536) and 3.49:1 on tinted Night (#191B27). Panel border (#3A3152) is decoration only (card edges), 1.40:1 on Panel and 1.55:1 on Night, and is not in `graphicPairs` (Q4, resolved).

### Type scale

| Use | Family | Weight | Size (px) |
| --- | --- | --- | --- |
| Logo `Sounder` | Fraunces | 700 | 30 |
| Sentence | Fraunces | 600 | 52 wide, 36 narrow (REQ-KEY-9 needs at least 32) |
| Empty hint | Fraunces | 500 | 34 |
| Candidate text | Fraunces | 600 | 32 (V7) |
| Target tile letter | Fraunces | 600 | 32 (REQ-GUIDE-16) |
| Letters entry letter | Fraunces | 600 | 28 (REQ-GUIDE-16 needs at least 24) |
| Fallback Sentence and Candidate | Fraunces | 600 | 36 |
| Guide_Line | Inter | 500 | 24 (REQ-GUIDE-16) |
| Bubble label | Inter | 700 | 16, letter spacing 1.2 |
| Tile status `✓ DONE` / `NEXT` | Inter | 700 | 18 |
| Speak | Inter | 700 | 28 |
| Expand, Undo, Clear, Send, Cancel, Close | Inter | 600 | 24 |
| Header links | Inter | 600 | 22, underlined |
| Key caption | Inter | 600 | 22 |
| Notice, Thinking…, Failure, Tokens, Fallback notice | Inter | 400 | 24 |
| Candidate number | Inter | 700 | 24 |

### Glow specs (`sounder_glow.dart`)

```dart
final class GlowSpec {
  const GlowSpec(this.alpha, this.blurRadius);
  final double alpha;       // 0..1, of Ghost-light
  final double blurRadius;  // BoxShadow.blurRadius, px
  BoxShadow get shadow => BoxShadow(color: SounderColors.ghostLight.withValues(alpha: alpha), blurRadius: blurRadius);
}

abstract final class SounderGlow {
  static const double clearance = 32;                        // V14
  static const GlowSpec keyReleased = GlowSpec(0.30, 24);
  static const GlowSpec keyPressed = GlowSpec(0.50, 40);
  static const GlowSpec speak = GlowSpec(0.30, 20);
  static const GlowSpec candidate = GlowSpec(0.25, 16);
  static const GlowSpec ghost = GlowSpec(0.25, 16);
}
```

**Validation rules**: `0 < alpha <= 0.5`, `blurRadius <= 40`, and `tintAt(clearance) <= 0.05` for every spec (property P10).

### Screen metrics

| Field | Wide (width ≥ 900) | Narrow (320 ≤ width < 900) |
| --- | --- | --- |
| pagePadding | 32 | 16 |
| contentWidth | min(width, 1280) − 64 | width − 32 |
| leftColumnWidth | 420 | contentWidth |
| columnGap | 32 | n/a |
| keyDiameter | 340 | min(340, contentWidth − 32) (256 at 320 px) |
| sentenceFontSize | 52 | 36 |
| guideGhostSize | 72 | 72, or 48 when width < 480 |

**Validation rules**: `width` below 320 is treated as 320 for sizes (the screen still scrolls; REQ-A11Y-4 covers 320 to 1920); `keyDiameter ≥ 160` (`OnScreenKey.minHeight`).

### Morse geometry (`compose/morse_geometry.dart`, pure Dart)

```dart
/// One symbol in geometry units: x offset and width (1 for a dot, 3 for a dash).
final class SymbolSpan {
  const SymbolSpan({required this.x, required this.isDash});
  final int x;
  final bool isDash;
  int get width => isDash ? 3 : 1;
}

const int symbolGap = 1;   // between symbols of one letter
const int letterGap = 3;   // between letters of one word
```

**Validation rules**: input codes contain only `.` and `-`; other characters are ignored, as `codeWords` does today.

### Sentence word codes (`compose/sentence_word_codes.dart`, pure Dart)

```dart
/// One word of the Sentence: its range in sentenceText(items) and the code
/// of each of its letters, or null when the word holds an Unknown_Letter_Item
/// or a character with no Code_Table entry (V12).
final class WordCode {
  const WordCode({required this.start, required this.end, required this.letterCodes});
  final int start;                   // UTF-16 offset, inclusive
  final int end;                     // exclusive
  final List<String>? letterCodes;
}
```

Offsets are valid because `sentenceText` writes exactly one UTF-16 code unit per Decoded_Item (documented in `sentence_text.dart`).

### Sentence word spacing (`compose/sentence_word_spacing.dart`, pure Dart, V18)

```dart
/// Smallest horizontal distance between neighbouring Code_Boxes on one line.
const double minCodeGap = 12;            // Code_Gap, REQ-LOOK-30

/// Deficits at or below this count as met (floating-point rounding).
const double spacingTolerance = 1e-6;

/// Most layouts at the card width before falling back to the bound.
const int maxSpacingPasses = 3;

/// The Code_Unit for a Sentence font size. REQ-LOOK-29.
double codeUnitFor(double fontSize) => 0.12 * fontSize;

/// One codeable word as laid out: the line it is on and its glyph box
/// extent. Only words with codes whose Code_Box fits the line, and that are
/// not broken across lines, become slots.
final class WordSlot {
  const WordSlot({required this.index, required this.line, required this.left,
      required this.right, required this.bottom, required this.codeWidth});
  final int index;        // position among the Sentence's words, increasing
  final int line;         // 0-based line of the paragraph
  final double left;      // glyph box left, px
  final double right;     // glyph box right, px
  final double bottom;    // glyph box bottom, px (vertical position of the Code_Box only)
  final double codeWidth; // wordWidth(codes) × codeUnit, px
  double get centre => (left + right) / 2;
}

/// A placed Code_Box on one line: [left, right] in px.
final class CodeSlot {
  const CodeSlot({required this.index, required this.line, required this.left, required this.right});
  final int index;
  final int line;
  final double left;
  final double right;
}
```

**Validation rules**: `codeWidth <= lineWidth` for every `WordSlot` (wider codes are not slots); `index` strictly increases along the list; `line` never decreases along the list.

## Algorithmic Pseudocode

All code is Dart. Functions in `lib/compose/` import only `package:morse_core` and other `lib/compose/` files (REQ-COMPOSE-1).

### Layout choice

```dart
ScreenMetrics screenLayoutFor(double width) {
  final w = width < 320 ? 320.0 : width;
  if (w >= wideBreakpoint) {
    final content = (w > 1280 ? 1280.0 : w) - 2 * 32;
    return ScreenMetrics(kind: ScreenLayoutKind.wide, pagePadding: 32,
        contentWidth: content, leftColumnWidth: 420, columnGap: 32,
        keyDiameter: 340, sentenceFontSize: 52, guideGhostSize: 72);
  }
  final content = w - 2 * 16;
  final diameter = content - 32 < 340 ? content - 32 : 340.0;
  return ScreenMetrics(kind: ScreenLayoutKind.narrow, pagePadding: 16,
      contentWidth: content, leftColumnWidth: content, columnGap: 0,
      keyDiameter: diameter, sentenceFontSize: 36,
      guideGhostSize: w < 480 ? 48 : 72);
}
```

**Preconditions:** `width` is finite and not negative.
**Postconditions:** `kind == wide` if and only if `width >= 900`; `keyDiameter <= leftColumnWidth - 32` on narrow screens and `keyDiameter == 340` on wide; `160 <= keyDiameter <= 340`; the function is pure.

### Symbol layout for one letter

```dart
List<SymbolSpan> layoutLetter(String code, {int startX = 0}) {
  final spans = <SymbolSpan>[];
  var x = startX;
  for (final symbol in code.split('')) {
    if (symbol != '.' && symbol != '-') continue;
    if (spans.isNotEmpty) x += symbolGap;
    final span = SymbolSpan(x: x, isDash: symbol == '-');
    spans.add(span);
    x += span.width;
  }
  return spans;
}

int letterWidth(String code) {
  final n = code.split('').where((s) => s == '.' || s == '-').length;
  final dashes = code.split('').where((s) => s == '-').length;
  return n == 0 ? 0 : n + 2 * dashes + (n - 1) * symbolGap;
}
```

**Preconditions:** none (any string).
**Postconditions:** `spans.length` equals the number of `.` and `-` in `code`, in order; `spans[i].isDash == (symbol i is '-')`; `spans[i+1].x == spans[i].x + spans[i].width + 1`; the last span ends at `startX + letterWidth(code)`.
**Loop invariant:** after each kept symbol, `x` is the right edge of the last span, and spans do not overlap.

### Symbol layout for one word

```dart
List<SymbolSpan> layoutWord(List<String> letterCodes) {
  final spans = <SymbolSpan>[];
  var x = 0;
  for (final code in letterCodes) {
    if (letterWidth(code) == 0) continue;
    if (spans.isNotEmpty) x += letterGap;
    spans.addAll(layoutLetter(code, startX: x));
    x += letterWidth(code);
  }
  return spans;
}

int wordWidth(List<String> letterCodes) {
  final widths = letterCodes.map(letterWidth).where((w) => w > 0).toList();
  return widths.isEmpty ? 0 : widths.reduce((a, b) => a + b) + (widths.length - 1) * letterGap;
}
```

**Postconditions:** spans of letter `k + 1` start exactly 3 units after the end of letter `k`; total extent equals `wordWidth`.
**Loop invariant:** `x` is the right edge of the last laid-out letter.

### Wrapping the current letter inside the key

```dart
/// Splits [code] into rows of at most [maxUnits] units, never splitting a
/// symbol. A symbol wider than maxUnits gets a row of its own.
List<List<SymbolSpan>> wrapRows(String code, int maxUnits) {
  final rows = <List<SymbolSpan>>[];
  var row = <SymbolSpan>[];
  var x = 0;
  for (final symbol in code.split('')) {
    if (symbol != '.' && symbol != '-') continue;
    final width = symbol == '-' ? 3 : 1;
    final needed = row.isEmpty ? width : x + symbolGap + width;
    if (row.isNotEmpty && needed > maxUnits) {
      rows.add(row);
      row = <SymbolSpan>[];
      x = 0;
    }
    final at = row.isEmpty ? 0 : x + symbolGap;
    row.add(SymbolSpan(x: at, isDash: symbol == '-'));
    x = at + width;
  }
  if (row.isNotEmpty) rows.add(row);
  return rows;
}
```

**Preconditions:** `maxUnits >= 1`.
**Postconditions:** concatenating the rows' symbols gives the code's symbols in order; every row except one holding a single wider symbol fits in `maxUnits`; no row is empty; an empty code gives no rows.
**Loop invariant:** every closed row fits in `maxUnits`; `x` is the right edge of the open row.

`PartialDisplay` calls `wrapRows(code, maxUnits: (0.7 * diameter / unit).floor())` with `unit = diameter / 12`, so `maxUnits` is 8 (`0.7 × 12 = 8.4`) at every diameter. Rows are centred and 1 unit apart. For the longest codes in tests (`........`, 8 dits, 15 units) this gives 2 rows at full size. A longer sequence makes more rows, and the `FittedBox(scaleDown)` shrinks them to fit the 0.4 × diameter height, so nothing overflows.

### Word codes from the Sentence

```dart
List<WordCode> sentenceWordCodes(List<DecodedItem> items, Map<String, String> codes) {
  final words = <WordCode>[];
  var start = -1;
  var letterCodes = <String>[];
  var known = true;
  for (var i = 0; i <= items.length; i++) {
    final isSpace = i == items.length || items[i].kind == DecodedItemKind.wordSpace;
    if (isSpace) {
      if (start >= 0) {
        words.add(WordCode(start: start, end: i, letterCodes: known ? letterCodes : null));
      }
      start = -1;
      letterCodes = <String>[];
      known = true;
      continue;
    }
    if (start < 0) start = i;
    final item = items[i];
    final code = item.kind == DecodedItemKind.letter ? codes[item.character!] : null;
    if (code == null) {
      known = false;
    } else {
      letterCodes.add(code);
    }
  }
  return words;
}
```

Called as `sentenceWordCodes(sentence, CodeTable().codes)`.

**Preconditions:** `codes` maps characters to `.`/`-` strings.
**Postconditions:** the ranges are exactly the maximal runs of non-Word_Space items (the same words as `guideWords`), in order and not overlapping; `sentenceText(items).substring(w.start, w.end)` is the word as shown; `letterCodes` is null if and only if the word holds an Unknown_Letter_Item or a character missing from `codes`; otherwise `letterCodes[k] == codes[letter k]`.
**Loop invariant:** `start` is −1 outside a word, else the offset of the current word's first item; `letterCodes` holds the codes of the current word's letters so far.

### Painting word codes under the Sentence

Amended by V18. The old version shrank the unit to `min(0.12 × fontSize, (box.width + 0.8 × space) / units)` with an estimated space of `0.25 × fontSize`; that formula and the estimate are removed. Codes are now always drawn at the Code_Unit, and the room between them comes from the Sentence_Word_Spacing (next section).

```dart
// lib/ui/sentence_code_layout.dart

/// The codeable words of a laid-out [painter] as WordSlots: words with
/// codes, a non-zero Code_Box no wider than [lineWidth], and one glyph box
/// (not broken across lines). V12, V18.
List<WordSlot> wordSlots(TextPainter painter, List<WordCode> words,
    double fontSize, double lineWidth) {
  final unit = codeUnitFor(fontSize);
  final lineBottoms = runningSum(painter.computeLineMetrics().map((l) => l.height));
  final slots = <WordSlot>[];
  for (final (i, word) in words.indexed) {
    final codes = word.letterCodes;
    if (codes == null) continue;                        // V12: placeholder word
    final codeWidth = wordWidth(codes) * unit;
    if (codeWidth == 0 || codeWidth > lineWidth) continue; // V18: code wider than the line
    final boxes = painter.getBoxesForSelection(
        TextSelection(baseOffset: word.start, extentOffset: word.end),
        boxHeightStyle: BoxHeightStyle.tight);
    if (boxes.length != 1) continue;                    // V12: word broken across lines
    final box = boxes.single.toRect();
    final line = lineBottoms.indexWhere((bottom) => box.center.dy < bottom);
    slots.add(WordSlot(index: i, line: line, left: box.left, right: box.right,
        bottom: box.bottom, codeWidth: codeWidth));
  }
  return slots;
}

/// The Code_Boxes to draw for a [painter] already laid out at [width].
List<WordCodeRect> wordCodeRects(TextPainter painter, List<WordCode> words,
    double fontSize, double width) {
  final unit = codeUnitFor(fontSize);
  return [
    for (final s in wordSlots(painter, words, fontSize, width))
      () {
        final (left, _) = placeCode(s.centre, s.codeWidth, width);
        final word = words[s.index];
        return WordCodeRect(word: word, spans: layoutWord(word.letterCodes!),
            unit: unit,
            rect: Rect.fromLTWH(left, s.bottom + unit, s.codeWidth, unit)); // inside the lower leading
      }(),
  ];
}

void paintWordCodes(Canvas canvas, Size size, TextPainter painter,
    List<WordCode> words, double fontSize, Color color) {
  painter.layout(maxWidth: size.width);
  for (final r in wordCodeRects(painter, words, fontSize, size.width)) {
    paintSpans(canvas, r.spans, r.rect.topLeft, r.unit, color);
  }
}
```

`WordSlot.index` is the word's position in `words`, so `words[s.index]` is the slot's word. `placeCode` is the pure function in the next section. The vertical position (`box.bottom + unit`) is unchanged from the old version.

**Preconditions:** `painter` has the same text, style (Fraunces 600, `fontSize`, `height 1.9`, `leadingDistribution: even`, and `wordSpacing` equal to the Sentence_Word_Spacing), `textScaler` and `textDirection` as the `SentenceDisplay` `Text`; `size.width` is that `Text`'s width; the text is start-aligned.
**Postconditions:** every drawn Code_Box is exactly `wordWidth(codes) × 0.12 × fontSize` wide and `0.12 × fontSize` high (no word's code is drawn smaller than another's); each lies inside `[0, size.width]` horizontally, centred on its glyph box unless that would leave the width, in which case it is shifted inward by the least amount; nothing is drawn for null codes, multi-line words or codes wider than `size.width`; with the Sentence_Word_Spacing applied, every two Code_Boxes that are next to each other on the same line are at least `minCodeGap` (12 px) apart (Property 17, from the postcondition of `sentenceWordSpacing`).
**Loop invariant:** the rects produced so far belong to distinct words, in text order, each at the Code_Unit and inside `[0, size.width]`.

### Computing the Sentence word spacing

Pure part (`lib/compose/sentence_word_spacing.dart`, no Flutter import):

```dart
/// A Code_Box of [codeWidth] centred on [centre], shifted the least distance
/// needed to lie inside [0, lineWidth]. Requires codeWidth <= lineWidth.
(double, double) placeCode(double centre, double codeWidth, double lineWidth) {
  var left = centre - codeWidth / 2;
  if (left < 0) left = 0;
  if (left + codeWidth > lineWidth) left = lineWidth - codeWidth;
  return (left, left + codeWidth);
}

List<CodeSlot> placeSlots(List<WordSlot> words, double lineWidth) => [
  for (final w in words)
    () {
      final (l, r) = placeCode(w.centre, w.codeWidth, lineWidth);
      return CodeSlot(index: w.index, line: w.line, left: l, right: r);
    }(),
];

/// The extra word spacing the current layout still needs: the largest
/// shortfall below minCodeGap between consecutive slots on the same line.
double spacingDeficit(List<CodeSlot> slots) {
  var need = 0.0;
  for (var i = 0; i + 1 < slots.length; i++) {
    final a = slots[i], b = slots[i + 1];
    if (a.line != b.line) continue;
    need = max(need, minCodeGap - (b.left - a.right));
  }
  return need <= spacingTolerance ? 0 : need;
}

/// A word spacing that meets minCodeGap for every possible line breaking,
/// from the one-line layout at word spacing 0 (every slot on line 0).
double spacingBound(List<WordSlot> oneLine) {
  double overhang(WordSlot w) => max(0, w.codeWidth / 2 - (w.right - w.left) / 2);
  var bound = 0.0;
  for (var i = 0; i + 1 < oneLine.length; i++) {
    final a = oneLine[i], b = oneLine[i + 1];
    bound = max(bound, a.codeWidth / 2 + b.codeWidth / 2 + minCodeGap
        - (b.centre - a.centre) + overhang(a) + overhang(b));
  }
  return bound;
}

/// [slotsAt] lays the Sentence out at the card width with a given word
/// spacing and returns its placed slots; [bound] returns spacingBound of the
/// one-line layout and is called at most once.
double sentenceWordSpacing({required List<CodeSlot> Function(double) slotsAt,
    required double Function() bound}) {
  var spacing = 0.0;
  for (var pass = 0; pass < maxSpacingPasses; pass++) {
    final need = spacingDeficit(slotsAt(spacing));
    if (need == 0) return spacing;
    spacing += need;           // spacing only grows
  }
  return max(spacing, bound());
}
```

TextPainter part (`lib/ui/sentence_code_layout.dart`):

```dart
double sentenceWordSpacingFor({...}) {
  if (text.isEmpty) return 0;
  TextPainter painterAt(double s) => TextPainter(
      text: TextSpan(text: text, style: styleAt(s)), textDirection: textDirection,
      textScaler: textScaler, textHeightBehavior: textHeightBehavior);
  return sentenceWordSpacing(
    slotsAt: (s) {
      final p = painterAt(s)..layout(maxWidth: width);
      try { return placeSlots(wordSlots(p, words, fontSize, width), width); }
      finally { p.dispose(); }
    },
    bound: () {
      final p = painterAt(0)..layout();      // one line, infinite width
      try { return spacingBound(wordSlots(p, words, fontSize, width)); }
      finally { p.dispose(); }
    },
  );
}
```

**Why it works.** For a start-aligned line, the distance between the centres of two words on the same line is their distance in the one-line layout at spacing 0 (`d0`), plus the word spacing once for each run of spaces between them, so at least `d0 + s`. Only the first or last slot on a line can be shifted by `placeCode`, and the shift of a word is at most its overhang `max(0, codeWidth / 2 − glyphWidth / 2)`, because its glyph box lies inside `[0, width]`. So for consecutive slots `a`, `b` on one line at spacing `s`, the gap `b.left − a.right` is at least `d0 + s − a.codeWidth/2 − b.codeWidth/2 − overhang(a) − overhang(b)`. Two slots consecutive on one wrapped line are also consecutive in the one-line list: the only words dropped from the wrapped list and not from the one-line list are words broken across lines, and such a word cannot lie between two words of the same line.

**Preconditions:** start-aligned, left-to-right text (the Sentence is A to Z, digits and the Placeholder); `width > 0`; `slotsAt(s)` lays out the same text and style with `wordSpacing: s`; every `WordSlot.codeWidth <= width`.
**Postconditions:** the result `s` satisfies (1) `s >= 0`; (2) `s <= spacingBound(oneLine)`; (3) in the layout at the card width with `wordSpacing: s`, every two consecutive slots on the same line are at least `minCodeGap − spacingTolerance` apart; (4) `s == 0` when the layout at spacing 0 already has no deficit. (1) and (4) are direct. (3): the function returns either inside the loop, right after a layout at `s` measured no deficit, or after the loop with `s = max(spacing, bound)`; with `s >= bound` every same-line pair has gap at least `d0 + bound − … >= minCodeGap` by the inequality above, whatever the line breaks are. (2) follows from the loop invariant.
**Loop invariant:** `0 <= spacing <= bound`, and `spacing` never decreases. Each pass adds `need`, the largest shortfall of a pair at the current spacing, which by the inequality above is at most `bound − spacing`, so the sum stays at most `bound`.
**Termination:** the loop runs at most `maxSpacingPasses` (3) times, each pass with one `TextPainter` layout at the card width, and `bound()` adds at most one more layout at infinite width. So every call makes at most 4 layouts. Iterating is needed only because a larger spacing can move a word to the next line, where it gets a new neighbour; the bound covers that case without further passes.

### Guide texts, step label and ghost mood

```dart
String guideLineText(GuideStep step) => switch (step) {
  GuideHint(:final word) => 'Hmm, that was $word. Press Undo and try again.',
  GuideStepNumber(number: 1) =>
    "Boo! Don't worry, I'm friendly. Tap Space (or the glowing key) quickly "
    'for a dot, and hold it for a dash.',
  GuideStepNumber(number: 2) =>
    'Spell the first letters of "I want some water please": I W S W P. '
    'Pause after each letter until it settles.',
  GuideStepNumber(number: 3) => 'All five letters! Now press Expand (or the Down arrow).',
  GuideStepNumber(number: 4) =>
    'Your sentences have arrived! Press 1 (or click one) to say it out loud.',
  GuideStepNumber() => 'You did it! Sounder spoke a whole sentence from 5 letters.',
};

/// The n of "STEP n OF 5": the step number, or 2 for the Guide_Hint (V8).
int guideStepLabel(GuideStep step) => switch (step) {
  GuideHint() => 2,
  GuideStepNumber(:final number) => number,
};

GhostMood ghostMoodFor(GuideStep step) => switch (step) {
  GuideStepNumber(number: 4) || GuideStepNumber(number: 5) => GhostMood.happy,
  _ => GhostMood.neutral,
};
```

The step 2 literal must stay one adjacent-literal run in which no single literal equals `I want some water please` on its own, so the REQ-APPTEST-4 source rule still passes (first-run-guide G12). The split above keeps the sentence inside a longer first literal.

**Postconditions:** `guideStep` (the Step_Function) is unchanged; `guideStepLabel` returns 1 to 5; `ghostMoodFor` is happy exactly for steps 4 and 5.

### Contrast (test helper, `app/test/support/contrast.dart`)

```dart
double relativeLuminance(Color c); // WCAG 2.x, moved from colors_test.dart
double contrastRatio(Color a, Color b) {
  final hi = max(relativeLuminance(a), relativeLuminance(b));
  final lo = min(relativeLuminance(a), relativeLuminance(b));
  return (hi + 0.05) / (lo + 0.05);
}
Color tint(Color base, Color glow, double alpha); // sRGB channel blend
```

### Glow tint estimate (`GlowSpec.tintAt`)

```dart
/// Approximate Ghost-light coverage at [distance] px outside a glowing box:
/// alpha × (1 − Φ(distance / σ)), σ = 0.57735 × blurRadius + 0.5 (Flutter's
/// blur-radius-to-sigma conversion). A straight-edge approximation.
double tintAt(double distance) {
  final sigma = 0.57735 * blurRadius + 0.5;
  return alpha * (1 - normalCdf(distance / sigma));
}
```

At the 32 px clearance: key pressed (0.50, 40) gives about 0.044; key released (0.30, 24) about 0.004; the others are lower.

## Key Functions with Formal Specifications

### `screenLayoutFor(double width) → ScreenMetrics`

- **Preconditions:** `width >= 0`, finite.
- **Postconditions:** wide if and only if `width >= 900`; narrow `keyDiameter = min(340, width − 64)` for `width >= 320`; wide `keyDiameter = 340`, `leftColumnWidth = 420`; `sentenceFontSize >= 36`; no side effects.

### `layoutLetter`, `layoutWord`, `wrapRows`, `letterWidth`, `wordWidth`

- **Preconditions:** none beyond `maxUnits >= 1` for `wrapRows`.
- **Postconditions:** as stated with each algorithm; all pure and total.
- **Loop invariants:** spans are ordered by `x` and never overlap.

### `sentenceWordCodes(List<DecodedItem>, Map<String, String>) → List<WordCode>`

- **Preconditions:** none.
- **Postconditions:** word ranges match `guideWords(items)` one to one, and the text in each range equals that word; codes come only from the given map.

### `ghostMoodFor(GuideStep) → GhostMood`, `guideStepLabel(GuideStep) → int`, `guideLineText(GuideStep) → String`

- **Postconditions:** total over all `GuideStep` values; pure; `guideLineText` for a hint contains the hint's word exactly once.

### `placeCode`, `spacingDeficit`, `spacingBound`, `sentenceWordSpacing` (V18)

- **Preconditions:** as stated in "Computing the Sentence word spacing"; `codeWidth <= lineWidth` for `placeCode`.
- **Postconditions:** `placeCode` keeps the width and returns a box inside `[0, lineWidth]`, moved from the centred position by at most `max(0, codeWidth/2 − glyphWidth/2)` when the glyph box lies inside the line; `spacingDeficit >= 0` and is 0 exactly when every same-line consecutive pair is at least `minCodeGap − spacingTolerance` apart; `sentenceWordSpacing` meets postconditions (1) to (4); all pure, total, and free of Flutter imports.

### `wordCodeRects(TextPainter, List<WordCode>, double, double) → List<WordCodeRect>`, `sentenceWordSpacingFor(...) → double` (V18)

- **Preconditions:** the painter is laid out at `width` with the Sentence's text and style; `width > 0`.
- **Postconditions:** one rect per codeable, unbroken word whose code fits `width`, in text order, each `wordWidth × 0.12 × fontSize` wide, inside `[0, width]`; `sentenceWordSpacingFor` returns 0 for an empty text and otherwise the result of `sentenceWordSpacing`; every `TextPainter` it creates is disposed.

### `PartialDisplay.unitFor(double diameter) → double`

- **Preconditions:** `diameter >= 160`.
- **Postconditions:** `diameter / 12`, so at least 21.3 px at 256 px (320 px viewport) and 28.3 px at 340 px.

### `OnScreenKey` build

- **Preconditions:** `diameter >= 160`.
- **Postconditions:** exactly one `Text` descendant, equal to `pressedCaption` when `isPressed` and `releasedCaption` otherwise; exactly one `DecoratedBox`, a circle with border width 5 pressed and 3 released; semantics label `Morse key` with value `pressed` / `released`; no animation, no ink.

## Example Usage

```dart
// Layout choice
final m = screenLayoutFor(1024);   // wide: key 340, sentence 52 px
final n = screenLayoutFor(320);    // narrow: key 256, sentence 36 px, ghost 48

// Current letter inside the key
final rows = wrapRows('.-', 8);    // [[dot at 0, dash at 2]]
PartialDisplay(partialSequence: '.-', isPressed: false, diameter: m.keyDiameter);

// Word codes under "I W"
final words = sentenceWordCodes(sentence, CodeTable().codes);
// [WordCode(start: 0, end: 1, letterCodes: ['..']), WordCode(start: 2, end: 3, letterCodes: ['.--'])]
final spans = layoutWord(['.', '-']); // dot at 0, dash at 4 (1 + letterGap 3)

// Guide
ghostMoodFor(const GuideStepNumber(4));  // GhostMood.happy
guideStepLabel(const GuideHint('IW'));   // 2

// Styles
Text('Sounder', style: SounderType.display(30, FontWeight.w700, SounderColors.text));
FilledButton(style: sounderPrimaryStyle(), onPressed: onSpeak, child: const Text('Speak'));
```

## Correctness Properties

Each property is written as a universal statement; elsewhere in this document `Pn` means Property n. Planned test IDs are `REQ-LOOKTEST-n`; requirement IDs are fixed in requirements.md.

### Property 1: Palette contrast

For every `p` in `SounderColors.textPairs` with `!p.exempt`, `contrastRatio(p.foreground, p.background) >= 7.0`. For every `g` in `graphicPairs`, the ratio is at least 3.0. Exactly one pair is exempt, and it is the disabled Expand label.

**Validates: Requirements 1.2, 1.3, 10.1, 10.10**

Requirement IDs: REQ-LOOK-2, REQ-LOOK-3, REQ-LOOKAMEND-1, REQ-LOOKAMEND-10

### Property 2: Used pairs are registered

For every rendered `RenderParagraph` on the Key_Screen in the audited states (wide 1024 and narrow 320; empty, keyed, pressed, every guide step, hint, notice, thinking, failure, tokens message, candidates, Letters_Panel open, Fallback_View), the pair (text colour, nearest opaque background) is in `textPairs`, where the background is found by walking up to the first opaque `Material` colour or `BoxDecoration` colour (both stops for a gradient), and a paragraph under an `Opacity` below 1 is the exempt pair.

**Validates: Requirements 1.2**

Requirement IDs: REQ-LOOK-2

### Property 3: Layout switch

For all widths `w` in 320 to 1920, `screenLayoutFor(w).kind == wide` if and only if `w >= 900`; and the pumped Key_Screen places the Sentence card to the right of the key when wide and above it when narrow.

**Validates: Requirements 3.1, 3.2, 3.3**

Requirement IDs: REQ-LOOK-5, REQ-LOOK-6, REQ-LOOK-7

### Property 4: Key size

For all `w` in 320 to 1920: on narrow screens `keyDiameter <= contentWidth − 32` and on wide screens `keyDiameter == 340`; always `160 <= keyDiameter <= 340`.

**Validates: Requirements 3.1, 10.5**

Requirement IDs: REQ-LOOK-5, REQ-LOOKAMEND-5

### Property 5: Letter geometry

For all strings `c` over `{'.', '-'}`: `layoutLetter(c)` has `c.length` spans, `spans[i].isDash == (c[i] == '-')`, consecutive spans are exactly 1 unit apart, and the extent is `letterWidth(c)`.

**Validates: Requirements 4.1, 10.6**

Requirement IDs: REQ-LOOK-9, REQ-LOOKAMEND-6

### Property 6: Word geometry

For all lists of non-empty codes: letters in `layoutWord` are separated by exactly 3 units, symbols keep their order, and the extent is `wordWidth`.

**Validates: Requirements 6.2**

Requirement IDs: REQ-LOOK-17

### Property 7: Row wrapping

For all `c` and all `maxUnits >= 3`: the rows of `wrapRows(c, maxUnits)` concatenate to the symbols of `c` in order, no row is empty, and every row's extent is at most `maxUnits`.

**Validates: Requirements 4.1**

Requirement IDs: REQ-LOOK-9

### Property 8: Key shapes match the partial

For all partial sequences `c` of length 0 to 12 and both press states, the pumped `PartialDisplay` paints one circle per `.` and one pill per `-` in order (checked through the painter's `rows`), shows the `.-` hint at 40 % when `c` is empty, and its semantics value is `codeWords(c)` or its label is `Current letter is empty`.

**Validates: Requirements 4.1, 10.2, 10.3, 10.6**

Requirement IDs: REQ-LOOK-9, REQ-LOOKAMEND-2, REQ-LOOKAMEND-3, REQ-LOOKAMEND-6

### Property 9: Sentence shapes come from the code table

For all Sentences of Letter_Items, Unknown_Letter_Items and Word_Spaces: `sentenceWordCodes` ranges equal the `guideWords` words, and for every word without a Placeholder `letterCodes[k] == CodeTable().codes[letter k]`; words with a Placeholder have `null`.

**Validates: Requirements 6.2**

Requirement IDs: REQ-LOOK-17

### Property 10: Glow clearance

For every `GlowSpec` in `SounderGlow`, `tintAt(SounderGlow.clearance) <= 0.05`; and in the pumped layouts at 320, 1024 and 1920, no `RenderParagraph` that is not inside an opaque box lies within `clearance` of a glowing box's rect.

After V17 the Expand, Undo and Clear row holds single-line labels. In the 420 px column the Expand label was two lines and is now one line centred in a 64 px button, so its top edge moves down, away from the Speak glow box above it. The property and `glow_test.dart` are unchanged.

**Validates: Requirements 1.4**

Requirement IDs: REQ-LOOK-4

### Property 11: Ghost face

For every `GuideStep` value (steps 1 to 5 and hints for any word), `ghostMoodFor` is happy exactly for steps 4 and 5, and the pumped `GuidePanel` passes that mood to its `GhostMark`.

**Validates: Requirements 7.3**

Requirement IDs: REQ-LOOK-20

### Property 12: No overflow

For widths 320, 1024 and 1920, in every audited state, `tester.takeException()` is null, no horizontal `Scrollable` exists, and every control lies within the viewport width.

**Validates: Requirements 3.4, 10.12**

Requirement IDs: REQ-LOOK-8, REQ-LOOKAMEND-12

### Property 13: Behaviour unchanged

Every existing test that is not listed under "Changed tests" passes with no edit, including `source_rules_test.dart` (REQ-APPTEST-4 hardcoded-sentence rule, REQ-COMPOSE-1 for the new `lib/compose/` files).

**Validates: Requirements 9.2, 9.3, 11.10, 11.12**

Requirement IDs: REQ-LOOK-26, REQ-LOOK-27, REQ-LOOKTEST-10, REQ-LOOKTEST-12

### Property 14: Stillness

With no input, 600 frames rebuild no widget and repaint no `CustomPainter` (`shouldRepaint` false for equal inputs), keeping REQ-KEY-12.

**Validates: Requirements 9.1**

Requirement IDs: REQ-LOOK-25

### Property 15: Step label

For all `GuideStep` values, `guideStepLabel` is in 1 to 5, equals the step number for steps, and is 2 for every hint.

**Validates: Requirements 7.1**

Requirement IDs: REQ-LOOK-18

### Property 16: Button labels stay on one line

For every Action_Bar and Header button label (Speak, Expand, Undo, Clear, Guide, Letters) and every width in {320, 1024, 1920}, in the pumped Key_Screen the label is a single `Text` with `maxLines == 1` and `softWrap == false` inside a `FittedBox` with `fit == BoxFit.scaleDown`, its `RenderParagraph` is one line high (its height equals the height of the same text laid out on one line, and `didExceedMaxLines` is false), and its painted rect (after the `FittedBox` scale) lies inside its button's rect.

**Validates: Requirements 5.5**

Requirement IDs: REQ-LOOK-28

### Property 17: Word codes at the normal size, at least 12 px apart (widget part)

For the Sentence `I W S W P` at the Wide_Layout and Narrow_Layout Sentence font sizes (52 and 36) and their Sentence_Card text widths, every word has a Code_Box from `wordCodeRects`, each exactly `wordWidth(letterCodes) × 0.12 × fontSize` wide and inside `[0, width]`, and every two Code_Boxes next to each other on the same line are at least `minCodeGap` (12 px, within `spacingTolerance`) apart. The same `wordSpacing` is set on the `SentenceDisplay` and on the `WordCodePainter`; the Fallback_View's `SentenceDisplay` has `wordSpacing == 0`.

**Validates: Requirements 6.2, 6.3, 6.4, 6.5**

Requirement IDs: REQ-LOOK-17, REQ-LOOK-29, REQ-LOOK-30, REQ-LOOK-31

### Property 18: Sentence word spacing postcondition

For any list of words (glyph widths, code widths no wider than the line, and words without codes), any space width, any line width, and a pure model `slotsAt(s)` of start-aligned greedy line breaking with `s` added to each space: the result `s` of `sentenceWordSpacing` is at least 0 and at most `spacingBound` of the one-line model; in the model layout at `s`, every placed slot keeps its code width and lies inside `[0, lineWidth]`, and every two consecutive slots on the same line are at least `minCodeGap − spacingTolerance` apart; `s == 0` whenever the layout at spacing 0 has no deficit; and `slotsAt` is called at most `maxSpacingPasses` times.

**Validates: Requirements 6.3, 6.4**

Requirement IDs: REQ-LOOK-29, REQ-LOOK-30

## Error Handling

### Font file missing or fails to load

**Condition**: a font asset 404s or is corrupt in the hosted build.
**Response**: Flutter renders with the next family in `fontFamilyFallback` (Inter for Fraunces), then the engine fallback, which V11 points to our own origin. Text stays readable; only the look changes.
**Recovery**: none at run time. A build check confirms `build/web/assets/FontManifest.json` lists both families (task-level check in the deploy job is optional; the evidence walkthrough records it).

### Glyph missing from both fonts

**Condition**: a Candidate contains a character outside Inter's set (for example an emoji).
**Response**: the fallback lookup goes to `/no-font-fallback/` on our origin; the Worker's single-page-application fallback returns `index.html`, which is not a font, so the glyph shows as a missing-glyph box. No request leaves our origin.
**Recovery**: none needed; the Candidate is still selectable and spoken by the platform voice.

### Very long current letter

**Condition**: a partial sequence longer than 16 symbols.
**Response**: more rows; `FittedBox(scaleDown)` shrinks them to fit inside the circle. No overflow.

### Word wider than a line

**Condition**: a Spell-mode word that the paragraph breaks across lines.
**Response**: no shapes for that word (V12). The text itself still wraps in full (REQ-KEY-9).

### Code wider than a line (V18)

**Condition**: a word whose code at the Code_Unit is wider than the `SentenceDisplay` width (for example four long-code letters at 320 px, where the line is 240 px and the unit 4.32 px, so about 55 units fit).
**Response**: no shapes for that word, and the word is not a slot, so it adds nothing to the Sentence_Word_Spacing. The code is never drawn smaller than the others.

### Code wider than its word at a line edge (V18)

**Condition**: a short word with a long code (for example `J`, 13 units, 81 px at 52 px) at the start or end of a line.
**Response**: `placeCode` shifts the Code_Box inward by the least amount so it stays inside the `SentenceDisplay` width; the Sentence_Word_Spacing accounts for the shift (the overhang terms of `spacingBound`).

### Spacing pushes a word to the next line (V18)

**Condition**: a larger Sentence_Word_Spacing moves a word to the next line, where it gets a new neighbour.
**Response**: the next pass measures the new pair; after 3 passes the spacing falls back to `spacingBound`, which meets Code_Gap for every line breaking. The Sentence may take one more line than at spacing 0; the card grows downward, as it does today when a Sentence wraps.

### Text scaling

**Condition**: the browser or OS text scale is above 1.
**Response**: `SentenceDisplay` and `WordCodePainter` use the same `TextScaler`, so shapes stay under their words. Buttons and cards grow; layouts wrap or scroll vertically, never horizontally (REQ-A11Y-4).

## Testing Strategy

Library for properties: `kiri_check` (already in `dev_dependencies`), each property with a fixed seed and at least 100 cases, as the existing property tests do. Widget tests never use `pumpAndSettle` (key-screen D4). Every test description begins with its requirement IDs and a colon (REQ-CI-2, REQ-APPTEST-5). The bundled fonts are not loaded in `flutter test`; text there uses the test font, whose glyphs are wider than Inter's, so layout and overflow checks are conservative.

### New tests

| File | Covers | Kind |
| --- | --- | --- |
| `app/test/colors_test.dart` (rewritten, required) | P1: every `textPairs` entry ≥ 7:1 except the one exempt pair; every `graphicPairs` ≥ 3:1, including Control outline on Panel and on Night; no luminance-cap test (Q1); the 14 palette values; the 5 % glow-tint pairs | unit |
| `app/test/contrast_audit_test.dart` | P2: rendered text pairs are registered | widget |
| `app/test/screen_metrics_test.dart` (required) | P3, P4: `screenLayoutFor` over 320 to 1920 | property |
| `app/test/layout_test.dart` (required) | P3, P12: wide and narrow arrangement at 899, 900, 320, 1024, 1920; no overflow; key and buttons do not move when the notice, Thinking…, failure, candidates or Letters_Panel appear (D14 kept) | widget |
| `app/test/morse_geometry_test.dart` | P5, P6, P7 | property |
| `app/test/partial_display_test.dart` | P8: key shapes for given partials, hint, colours per press state, semantics words | widget and property |
| `app/test/sentence_word_codes_test.dart` | P9 | property |
| `app/test/sentence_card_test.dart` | P9 in the widget: painter receives codes from `CodeTable().codes`; the empty hint keeps its space; shapes excluded from semantics; painter boxes equal the `RenderParagraph` boxes for each word | widget |
| `app/test/ghost_mark_test.dart` | P11: mood per step; `GuidePanel` passes it | unit and widget |
| `app/test/glow_test.dart` | P10 | unit and widget |
| `app/test/focus_ring_test.dart` | V5: each focusable control's focused `side` is 3 px outside; colour Ghost-light, Bubble text inside the bubble | widget |
| `app/test/guide_step_test.dart` (extended) | P15: `guideStepLabel` | unit |
| `app/test/button_label_test.dart` (new, required, V17) | P16: every Action_Bar and Header label has `maxLines == 1`, `softWrap == false`, a `FittedBox(scaleDown)` parent, one line, and lies inside its button, at 320, 1024 and 1920 | widget |
| `app/test/sentence_spacing_test.dart` (new, required, V18) | P17: `I W S W P` at 52 and 36 px: normal Code_Box widths, gaps of at least 12 px, the same `wordSpacing` on `SentenceDisplay` and `WordCodePainter`, Fallback_View `wordSpacing == 0` | widget |
| `app/test/sentence_word_spacing_test.dart` (new, required, V18) | P18: `sentenceWordSpacing` postcondition against a pure line-breaking model | property |
| `app/test/look_source_rules_test.dart` (new, required) | no `Color(0x` literal under `lib/` outside `sounder_colors.dart`; no `fonts.googleapis.com` or `fonts.gstatic.com` string under `lib/` or `web/`; `pubspec.yaml` declares both families from `assets/fonts/`; `web/flutter_bootstrap.js` sets `fontFallbackBaseUrl` to `/no-font-fallback/` | source rule |

The existing source-rule test asserts `expect(ownCount, 6)`, so adding a seventh test to `source_rules_test.dart` would force that line to change. The new rules therefore go in the separate file `app/test/look_source_rules_test.dart`, which reuses no private helpers, and `source_rules_test.dart` stays untouched (change F; confirmed by the user).

**Required and optional tests.** For the tasks phase, only widget tests may be marked optional. These are required: `colors_test.dart` (the contrast test, P1), `screen_metrics_test.dart` and `layout_test.dart` (layout and no-overflow, P3, P4, P12), and `look_source_rules_test.dart`. The pure property tests (`morse_geometry_test.dart`, `sentence_word_codes_test.dart`, `guide_step_test.dart`) and the unit parts of `glow_test.dart` and `ghost_mark_test.dart` are not widget tests, so they are required too. The changed tests A to E are required, because the existing suite must pass.

**Tests for the browser fixes (V17, V18; required, new files only).**

- `button_label_test.dart` (P16) pumps the Key_Screen with `pumpLayoutScreen` from `layout_test.dart` (as `glow_test.dart` does) at 320, 1024 and 1920 px. For each label it finds the `Text` inside `find.widgetWithText(FilledButton, label)`, checks `maxLines == 1`, `softWrap == false` and a `FittedBox` ancestor with `BoxFit.scaleDown` below the button, checks the `RenderParagraph` is one line (`didExceedMaxLines` false, and `textSize.height` equals a `TextPainter` of the same `text` and `textScaler` laid out at infinite width), and checks the paragraph rect mapped through its transform (`MatrixUtils.transformRect(getTransformTo(null), Offset.zero & size)`) lies inside the button's rect. At 1024 px it also checks the case that failed in the browser: the Expand label is one line inside the 420 px left column.
- `sentence_spacing_test.dart` (P17) pumps a `SentenceCard` with `I W S W P` at the Wide_Layout card width for 1024 px (`screenLayoutFor(1024)`: right column `960 − 420 − 32 = 508` px) with font size 52, and at the Narrow_Layout card width for 320 px (`288` px) with font size 36. It reads the `WordCodePainter`, lays out `painter.textPainter()` at the painter's width and calls `wordCodeRects`. It expects 5 rects, each `wordWidth(letterCodes) × 0.12 × fontSize` wide and inside `[0, width]`, and for each two consecutive rects with the same `top` a gap `next.left − prev.right >= minCodeGap − spacingTolerance`. It checks that `SentenceDisplay.wordSpacing` equals `WordCodePainter.wordSpacing`, and that a pumped `FallbackView` has a `SentenceDisplay` with `wordSpacing == 0`. A second Sentence, `JQ YJ QY`, whose codes are much wider than its words, is checked the same way and must give `wordSpacing > 0`, so the spacing path runs in the test font too. (In `flutter test` the bundled fonts are not loaded and the test font's glyphs are wide, so `I W S W P` may need no extra spacing there; the browser case is covered by the algorithm and by P18.)
- `sentence_word_spacing_test.dart` (P18) runs `kiri_check` with a fixed seed and at least 100 cases over generated word lists (glyph widths 5 to 120 px, code widths 0 to the line width, some words without codes), space widths 5 to 40 px and line widths 120 to 900 px. Its pure model of start-aligned greedy line breaking (a word goes to the next line when it does not fit after the previous word plus one space plus `s`) produces `WordSlot`s for `slotsAt` and for the one-line `bound`, and the test checks every clause of P18, counting the calls to `slotsAt`.

### Changed tests (before and after)

Only tests that assert something this spec replaces. Line numbers are from the current files.

**A. `app/test/colors_test.dart` (old palette values; Q1 approved)**

| Line | Before | After |
| --- | --- | --- |
| 47–49 | `test('REQ-A11Y-3: text colour is white', …)` with `expect(SounderColors.text.toARGB32(), 0xFFFFFFFF)` | `test('REQ-LOOK-1: the palette has the 14 specified values', …)` checking each constant, for example `expect(SounderColors.text.toARGB32(), 0xFFF4F0FF)` |
| 51–55 | `backgrounds` map of `screenBackground`, `released`, `pressed` | removed (those constants no longer exist) |
| 58–60 | `'REQ-A11Y-3: ${entry.key} has luminance at most 0.2'` | removed (Q1 approved: the cap is dropped) |
| 62–67 | `'REQ-A11Y-3: text on ${entry.key} has contrast at least 7:1'` over the three backgrounds | `'REQ-A11Y-3, REQ-LOOK-2: ${p.name} has contrast at least 7:1'` for each non-exempt `p` in `SounderColors.textPairs`, plus `'REQ-LOOK-3: ${g.name} has contrast at least 3:1'` for each `g` in `graphicPairs` (this includes `Control outline on Panel` and `Control outline on Night`, Q4), and a test that exactly one pair is exempt |
| 6–29 | `_linear`, `relativeLuminance`, `contrastRatio` defined in the file | moved to `test/support/contrast.dart` and imported; the two "WCAG formula sanity" tests stay as they are |

**B. `app/test/action_bar_test.dart` (action bar order; old palette values)**

| Line | Before | After |
| --- | --- | --- |
| 23–24 | `onGuide: () {},` and `onLetters: () {},` in `_pumpBar` | removed (the parameters no longer exist) |
| 49 | `const _otherLabels = ['Speak', 'Undo', 'Clear', 'Guide', 'Letters'];` | `const _otherLabels = ['Speak', 'Undo', 'Clear'];` |
| 52 | description `'REQ-TOKENS-4: Expand is the button after Clear'` | `'REQ-TOKENS-4, REQ-LOOK-12: Expand is the button after Speak'` |
| 58 | `expect(labels, ['Speak', 'Undo', 'Clear', 'Expand', 'Guide', 'Letters']);` | `expect(labels, ['Speak', 'Expand', 'Undo', 'Clear']);` |
| 100–104 | `expect(_colours(tester, label), (SounderColors.released, SounderColors.text), reason: label);` for every other label | `expect(_colours(tester, label), _expectedColours[label], reason: label);` with `_expectedColours = {'Speak': (SounderColors.ghostLight, SounderColors.onGhostLight), 'Undo': (SounderColors.panel, SounderColors.text), 'Clear': (SounderColors.panel, SounderColors.text)}` |

Unchanged in this file: the size check (Expand at least 64 by 64), the enabled and disabled Expand checks, the opacity and semantics checks, and both FallbackView tests (Candidate text still 36 px).

**C. `app/test/guide_step_test.dart` (guide texts)**

| Line | Before | After |
| --- | --- | --- |
| 36 | `'Tap Space (or the big key) quickly for a dot, hold it for a dash.'` | `"Boo! Don't worry, I'm friendly. Tap Space (or the glowing key) quickly " 'for a dot, and hold it for a dash.'` |
| 40–41 | `"Type the first letter of each word in 'I want some water please': " 'I W S W P. Wait after each letter until it appears with a space.'` | `'Spell the first letters of "I want some water please": I W S W P. ' 'Pause after each letter until it settles.'` |
| 45 | `'Now press Expand (or the Down arrow).'` | `'All five letters! Now press Expand (or the Down arrow).'` |
| 49 | `'Press 1 (or click a sentence) to speak it.'` | `'Your sentences have arrived! Press 1 (or click one) to say it out loud.'` |
| 53 | `'You did it. Sounder spoke a whole sentence from 5 letters.'` | `'You did it! Sounder spoke a whole sentence from 5 letters.'` |
| 60 | `'That was IW. Press Undo and try again.'` | `'Hmm, that was IW. Press Undo and try again.'` |
| 64 | `'That was \u25A1. Press Undo and try again.'` | `'Hmm, that was \u25A1. Press Undo and try again.'` |

The test file is a test file, so the REQ-APPTEST-4 rule (which scans `lib/`) does not apply to it.

**D. `app/test/key_screen_test.dart` (visible Pressed/Released text; partial display widget)**

| Line | Before | After |
| --- | --- | --- |
| 130–139 | `partialText` getter reads the `Text` inside `PartialDisplay` | `String get partialText => partialGlyphs(tester.widget<PartialDisplay>(find.byType(PartialDisplay)).partialSequence);` (every `expect(h.partialText, …)` line stays unchanged) |
| 140 | doc comment `/// The label text on the On_Screen_Key: "Pressed" or "Released".` | `/// The caption on the On_Screen_Key: OnScreenKey.pressedCaption or releasedCaption.` (getter body unchanged) |
| 432, 492, 513, 539, 545, 838, 850 | `expect(h.keyLabel, 'Released');` | `expect(h.keyLabel, OnScreenKey.releasedCaption);` |
| 390, 429, 481, 487, 508, 524, 532, 842 | `expect(h.keyLabel, 'Pressed');` | unchanged (the caption is `Pressed`) |
| about 584–594 | `expect(<Text inside PartialDisplay>.style!.fontSize, greaterThanOrEqualTo(32));` in the REQ-KEY-9 test | `expect(tester.widget<PartialDisplay>(find.byType(PartialDisplay)).unit, greaterThanOrEqualTo(20));` |
| 861 | `isSemantics(label: 'Current letter', value: '\u00B7')` | `isSemantics(label: 'Current letter', value: 'dot')` |

Unchanged in this file: the border-width check (3 versus 5 px), all semantics of the key, the Sentence getter and every Sentence check, identity checks for `SentenceDisplay`, `PartialDisplay` and `OnScreenKey` in the REQ-KEY-12 test, and all control-fit and tap-target checks.

**E. `app/test/letters_panel_test.dart` (approved by the user, Q3)**

| Line | Before | After |
| --- | --- | --- |
| 43 | `expect(text.data, '$letter  ${codeGlyphs(codes[letter]!)}');` | `expect(text.data, letter);` and `expect(tester.widget<MorseCode>(find.byKey(ValueKey('letters-code-$letter'))).code, codes[letter]);` |
| 5 (import) | `import 'package:sounder/compose/code_glyphs.dart';` | kept (the semantics test still uses `codeWords`); adds `import 'package:sounder/ui/morse_shape_painter.dart';` |

Unchanged: the 26-entry count, the key order, and the semantic-label test.

**F. `app/test/source_rules_test.dart`**: not changed (new source rules go in `look_source_rules_test.dart`, as the user confirmed).

**G. Browser fixes V17 and V18**: no existing test changes. In particular `glow_test.dart` (Property 10; the Expand label only moves away from the Speak glow), `sentence_card_test.dart` (painter boxes still equal the `RenderParagraph` boxes, because both use the same `wordSpacing`), `action_bar_test.dart` (buttons stay `FilledButton`s with one `Text` each and the same styles), `painter_repaint_test.dart` (the new `wordSpacing` parameter is optional and defaults to 0), `layout_test.dart`, `key_screen_test.dart`, `focus_ring_test.dart` and `contrast_audit_test.dart` are not edited. If any of them fails, the stop-and-ask rule (REQ-LOOKTEST-11) applies. Change G is recorded in `.kiro/evidence/LOG.md`.

**Not changed**: `guide_panel_test.dart` (the tick stays its own `Text`; `TargetRow.nextText` is read through the constant; Skip guide, Close, Guide and Letters stay `FilledButton`s), `expansion_screen_test.dart` (Candidate text stays 32 px, Candidates stay `FilledButton`s, `SentenceDisplay` stays in the Fallback_View), and every other test file.

Every changed test file and line is recorded in `.kiro/evidence/LOG.md` with the before and after assertion, as first-run-guide did.

### Manual check

One walkthrough of the hosted build at 1024 px and at 375 px, from cleared storage through step 5, with screenshots in `.kiro/evidence/screenshots/` for the demo, and the browser network log showing no request to `fonts.googleapis.com` or `fonts.gstatic.com` (V11). Requests for CanvasKit to Google's CDN are expected and are recorded, matching the README Privacy line (Q5).

## Performance Considerations

- **First load (budget under 4 s on broadband).** The fonts add 1,237,016 bytes (Fraunces 360,440 + Inter 876,576), before compression. The Flutter web engine loads fonts from `FontManifest.json` at start-up. At 25 Mbit/s this is about 0.4 s. The deploy is measured once in `eval/` after the change. If the budget is missed, a Latin subset of Inter would cut most of the size; that modifies the font (allowed by the OFL, licence kept) and is out of scope unless needed.
- **Press to feedback (budget under 50 ms).** A press changes `isPressed`, which rebuilds `MorseKeyArea` only (the other children are rebuilt by the same `build`, but `SentenceCard`, guide and lists receive equal inputs and their painters return `shouldRepaint == false`). The key draws one gradient or fill, one shadow and at most a few shapes. No `saveLayer` is added except the `Opacity` already used for the disabled Expand.
- **Shadows.** `BoxShadow` blur is a Gaussian per frame drawn; there are at most four glowing boxes, and none animates.
- **Sentence painter.** `WordCodePainter` lays out one `TextPainter` per paint, only when the Sentence, font size or width changes. A 200-item Sentence lays out in well under a frame.
- **Word spacing (V18).** `SentenceCard.build` makes at most 4 extra `TextPainter` layouts (3 passes and the one-line bound) and usually 1, because the first pass at spacing 0 often has no deficit. Builds happen only on input (REQ-LOOK-25), and a short Sentence lays out in a fraction of a millisecond, so the 50 ms press-to-feedback budget is not at risk.

## Security Considerations

- **Privacy.** No font, glyph or style request goes to Google at run time (V11). The Flutter web engine (CanvasKit) still loads from Google's CDN, as it does today (Q5, resolved); the README "Privacy" section now says so. No new network call, storage key or log line is added. The ghost and its jokes contain no user text.
- **Licences.** Fraunces and Inter are SIL OFL 1.1, bundled unmodified with `OFL.txt`, attributed in `THIRD_PARTY.md`. The ghost geometry is original.
- **No new dependencies.** No package is added to `pubspec.yaml`.
- **No clinical claims.** The guide texts promise nothing beyond what the app does.

## Replaced and amended requirements

| Requirement | Current rule (summary) | Change |
| --- | --- | --- |
| key-screen REQ-A11Y-3 | All text at 7:1 against the background directly behind it, and every such background has WCAG relative luminance at most 0.2 | 7:1 kept for every text/background pair in `textPairs`; the luminance cap is dropped (Q1, approved). The disabled Expand stays exempt (first-run-guide REQ-DISABLED-3). Added: information-carrying shapes and control outlines (`graphicPairs`, including Control outline #756A99) at least 3:1 (Q4). |
| key-screen REQ-A11Y-1 | The Partial_Sequence has a semantic value equal to its displayed text | The value is the code as words (`dot dash`); label `Current letter`, or `Current letter is empty`. |
| key-screen REQ-A11Y-5 | Partial_Sequence cue: the `·` and `–` characters | Cue: filled circle versus pill shape (shape, not colour). Pressed versus released: caption text and border width 5 versus 3 px. |
| key-screen REQ-KEY-8 | Key shown pressed or released ("Pressed" / "Released" text) in the next frame | Same timing and semantics; drawn as the round key with caption `Pressed` or `Tap for a dot` / `Hold for a dash`. |
| key-screen REQ-KEY-9 | Sentence and Partial_Sequence each at a font size of at least 32 px | Sentence still at least 32 px (36 narrow, 52 wide). Partial_Sequence: dot diameter at least 20 px at full size (`diameter / 12`), shapes scale down only for sequences that need more than the available rows. |
| key-screen REQ-KEY-10 | Partial_Sequence shown as one dot per dit and one dash per dah, in keyed order | Same rule, drawn inside the key as shapes, not in a separate display. |
| first-run-guide REQ-GUIDE-10 | Five step texts and `That was X. Press Undo and try again.` | The five new texts and `Hmm, that was X. Press Undo and try again.` |
| first-run-guide REQ-GUIDE-15 | Action_Bar order Speak, Undo, Clear, Expand, Guide, Letters | Action_Bar: Speak, then Expand, Undo, Clear. Guide and Letters move to the header. Shared style replaced by the variants above, each at least 48 by 48. |
| first-run-guide REQ-GUIDE-18 | Tick and Current_Marker with non-colour cues; labels with letter, code words, done/next | Kept. Cues are now `✓ DONE` text, `NEXT` text with a 2 px border, and code shapes; labels unchanged. |
| first-run-guide REQ-DISABLED-1 | Disabled Expand at opacity 0.5, same size, shape and position | Kept unchanged on the new outline style. |
| first-run-guide REQ-DISABLED-3 | 7:1 for every enabled control and other text; only the disabled Expand exempt | Kept; the exemption is the single `exempt` entry in `textPairs`. |
| first-run-guide G8 | Letters_Panel below the Action_Bar, before the expansion area | Letters_Panel after the expansion area (right column on wide, bottom on narrow). |
| first-run-guide D7 | Palette unchanged, `colors_test.dart` untouched | Superseded: palette replaced, `colors_test.dart` rewritten (change A). |
| shorthand-expansion D14 | Expansion area below the action bar; nothing there moves the Sentence, Partial_Sequence or key | Kept in narrow layouts. In wide layouts the expansion area is in the right column under the guide; it still cannot move the key or the buttons. The Partial_Sequence is now inside the key. |
| shorthand-expansion E17 / REQ-CHOICE-2 | Candidate text at least 32 px | Kept at 32 px (V7; Q2 resolved: 32 px). |

## Amendment 2: ten browser UI fixes

The user looked at the app in a real browser after tasks 1 to 10 and asked for ten fixes (V19 to V28). This section is the design for them. Where it differs from an earlier section, this section wins. Scope: `app/lib/ui/`, two new files (`app/lib/compose/guide_emphasis.dart`, `app/lib/ui/label_fit.dart`), `key_screen_state.dart` and `key_screen_controller.dart` (one field, set and cleared), no file under `packages/morse_core/` or `worker/`, no new package. Not in scope: the V18 word spacing (tasks 12 to 15 stay open).

### Components and interfaces

| File | Change |
| --- | --- |
| `ui/label_fit.dart` (new) | `fittedSpanSize({spanAt, size, maxWidth, textScaler})`: lays out `spanAt(s)` with no width limit and returns the largest `s ≤ size` whose width fits `maxWidth`; the first retry scales by the measured overflow × 0.98, later ones by 0.95, at most 8 tries, never below 1, every `TextPainter` disposed. `fittedLabelSize({text, size, weight, maxWidth, textScaler})` wraps it for one Inter label. |
| `ui/action_bar.dart` | One `LayoutBuilder`. `unit = (width − 2 × 12) / 34`; Expand `14 × unit`, Undo and Clear `10 × unit`. Label room = button width − 2 × 8 padding − 4 border allowance. Each label is `Text(label, maxLines: 1, softWrap: false)` with the style's `textStyle` replaced by `SounderType.body(fitted, w600 or w700, colour)`. Expand: `sounderPumpkinStyle()` in a `DecoratedBox` with `SounderGlow.expand` while enabled; `sounderOutlineStyle()` under `Opacity(0.5)` while disabled. Constants: `expandFlex = 14`, `rowFlex = 10`, `rowPadding = 8`, `borderAllowance = 4`, `equalRowMinWidth = 0`. |
| `ui/sounder_button_style.dart` | `_base` takes `normal` and `hover` sides and resolves fill, label and side per state (V20). New `sounderPumpkinStyle()` and `sounderToggleStyle({on})`; `sounderCandidateStyle({first, chosen = false})`. Constants `hoverOutline`, `hoverFill` (Raised), `pressedFill` (Panel), `activeLabel` (Text). The link style's underline now takes the label colour in every state (no fixed `decorationColor`). |
| `ui/screen_header.dart` | `ScreenHeader({onGuide, onLetters, guideOn = false, lettersOn = false})` (the defaults keep `focus_ring_test.dart` compiling unchanged) and the public `HeaderToggle({label, on, onPressed})` with `onText = 'ON'`, `offText = 'OFF'`, `dotSize = 12`. |
| `ui/on_screen_key.dart` | Constants `keycap` (`Space` between two no-break spaces), `releasedBefore`, `releasedAfter`, `pressedBefore`, `pressedAfter`, `releasedCaption`, `pressedCaption` (the plain texts), `captionFontSize = 18`, `captionWidthFactor = 0.72`. `_caption(context, pressed)` fits and builds the one `Text.rich`. |
| `compose/guide_emphasis.dart` (new, pure Dart) | `GuideLinePart(text, {bold})`, `guideBoldPhrases(step)`, `guideLineParts(step)`. Imports only `guide_step.dart`. |
| `ui/guide_panel.dart` | The Guide_Line `Text` becomes `Text.rich` of `guideLineParts(step)`; bold runs carry only `fontWeight: w700`. |
| `ui/candidate_list.dart` | `CandidateList({candidates, onChoose, chosen})`, `spokenTag = '✓ SPOKEN'`, the traversal group, the Enter handler and the private `_SpokenTag`. |
| `ui/key_screen_state.dart` | `final int? chosenCandidate` (asserted in `1..candidates.length`), `copyWith(chosenCandidate:)` with the `_unset` sentinel; `initial()` sets `lettersVisible: true`. |
| `ui/key_screen_controller.dart` | `choose(n)`: after the range check, `state = state.copyWith(chosenCandidate: n)`; `_send` and the Sentence-changed branch of `_publish` pass `chosenCandidate: null`. |
| `ui/key_screen.dart` | Passes `guideOn`, `lettersOn` and `chosen`; puts the guide above the Sentence_Card; adds 16 px after the Action_Bar in the Narrow_Layout. |
| `ui/sounder_colors.dart`, `ui/sounder_glow.dart` | `ghostTint` and the new pairs below; `GlowSpec.color` and `SounderGlow.expand`. |

### Colours, pairs and glow

| Item | Value | Check |
| --- | --- | --- |
| Ghost_Tint | #27393D = Ghost-light 18 % over Night | `expand_style_test.dart` recomputes the blend |
| Text pair `Night on Pumpkin` | #14101F on #FF9B54 | 8.96:1 |
| Text pair `Text on Ghost tint` | #F4F0FF on #27393D | 10.79:1 |
| Graphic pair `Ghost-light border and dot on Ghost tint` | #7CF5C8 on #27393D | 9.06:1 |
| Graphic pair `Ghost-light hover outline on Raised` | #7CF5C8 on #2A2340 | 11.15:1 |
| Hover and pressed labels | Text on Raised, Text on Panel | 13.27:1, 15.06:1 (already registered) |
| Speak_Hover (V29) | #B8FBE2 under Text-on-ghost-light #0E2A21 | 13.07:1, pair `Text-on-ghost-light on Speak hover` |
| Expand_Hover (V29) | #FFB98A under Night #14101F | 11.18:1, pair `Night on Expand hover` |
| `✓ SPOKEN` tag | Text-on-ghost-light on Ghost-light | 11.48:1 (already registered) |
| `SounderGlow.expand` | Pumpkin, alpha 0.30, blur 16 | `tintAt(32)` about 0.0002 |

### Algorithms

Guide emphasis, for a step with text `t` and phrases `p1 … pk` (`guideBoldPhrases`):

```
cursor ← (step is GuideHint(word)) ? len("Hmm, that was " + word) : 0
plainFrom ← 0; parts ← []
for p in p1 … pk:
    at ← t.indexOf(p, cursor); if at < 0: continue
    if at > plainFrom: parts.add(plain t[plainFrom:at])
    parts.add(bold p); cursor ← plainFrom ← at + len(p)
if plainFrom < len(t): parts.add(plain t[plainFrom:])
```

Postcondition: joining `parts` gives `t`; the bold runs are `p1 … pk` in order; no run is empty; a hint word lies in the first, plain run.

Label fit: see `fittedSpanSize` above. Postcondition: the returned size has a measured width of at most `maxWidth`, unless it is the eighth try or 1. The Action_Bar and the key measure under the style the `Text` will use; for the key that includes the inherited `DefaultTextStyle`, which adds letter spacing 0.25.

Chosen mark (controller):

```
choose(n):  if n is out of range: return; state.chosen ← n; speak(candidates[n − 1]) …
_publish(): if the Sentence changed: state.chosen ← null (with the narrowed list)
_send(…):   on an applied reply: state.candidates ← valid; state.chosen ← null
```

Invariant: `chosen` is null or in `1..candidates.length` (asserted in `KeyScreenState`).

### Correctness properties

- **Property 19: One row, one line (V19).** At 320, 1024 and 1920 px, with Expand enabled or disabled, Expand, Undo and Clear have the same top, widths 1.4 : 1 : 1, 12 px gaps and at least 64 by 64, and every Action_Bar and Header label is one line, not clipped, inside its button; with the bundled Inter the Expand label stays 24 px. Validates REQ-LOOK-28, REQ-LOOK-32.
- **Property 20: State looks (V20).** For every style variant: rest gives its own fill and label; hovered gives Raised and Text (Speak: #B8FBE2 and Text-on-ghost-light; enabled Expand: #FFB98A and Night, V29) and a Ghost-light outline (2 px, 3 px on the Chosen_Candidate); pressed gives Panel, Text and the outline; focused gives the 3 px outside ring, also while hovered or pressed; disabled keeps rest; hovered and pressed labels are registered pairs at 7:1 or more. Validates REQ-LOOK-33.
- **Property 21: Order and startup (V21, V23).** The Guide_Panel is above the Sentence_Card in both layouts, the Letters_Panel is shown at startup, and the key and the buttons keep their rects while the expansion area and the Letters_Panel change. Validates REQ-LOOK-34, REQ-LOOKAMEND-12.
- **Property 22: Toggles (V22, V30).** Each Header_Toggle shows the ON or OFF look of its state and has one button node labelled `Guide` or `Letters` with toggled equal to the state; Guide while ON closes the Guide_Panel, stores Guide_Seen once and leaves Space keying, and Guide while OFF opens it again. Validates REQ-LOOK-35.
- **Property 23: Emphasis is styling only (V24).** For all Guide_Steps, the parts join to `guideLineText(step)`, the bold parts are exactly the step's phrases in order, and a hint word is never bold; the rendered semantics label equals `guideLineText(step)`. Validates REQ-LOOK-36.
- **Property 24: Key_Hint (V26).** At 320, 1024 and 1920 px, released and pressed, the key's caption is one `Text` whose plain text is the matching constant, with a bold stroked keycap, no wider than `0.72 × Key_Diameter` and inside the key, and the key's semantics are `Morse key` with `released` or `pressed`. Validates REQ-LOOK-37.
- **Property 25: Expand look (V25).** Enabled: Pumpkin fill, Night label, no border, exactly the `SounderGlow.expand` shadow, opacity 1. Disabled: transparent, 2 px Text border, no glow, opacity 0.5. Validates REQ-LOOK-38, REQ-LOOKAMEND-10.
- **Property 26: One chosen card (V27).** After a choice by click, number key or Enter, exactly that card has the chosen look, tag and selected state; it stays through idle frames and other controls, and is cleared by a changed Sentence or a new Candidate_List. Validates REQ-LOOK-40.
- **Property 27: Candidate keys (V28).** From Candidate 1, Tab reaches 2, 3 and 4 and then leaves the list; Shift+Tab goes back; Enter on a focused Candidate speaks exactly that Candidate once (repeat and key-up do nothing); Enter with focus on the root or on Undo speaks the typed text; Space with a Candidate focused presses the Morse key and chooses nothing. Validates REQ-LOOK-41.

### Error handling

- A label that does not fit after 8 tries is drawn at the last tried size on one line; the button keeps its minimum size. This needs a bar narrower than any supported width.
- The text scaler applies to the measurement (`MediaQuery.textScalerOf`), so a larger system text size shrinks the fitted size instead of wrapping.
- Speech failure after a choice: the Fallback_View shows the Candidate as before, and the card stays marked, because the user did choose it.

### Testing (amendment 2)

New test files, all required: `action_row_test.dart` (Property 19), `button_states_test.dart` (Property 20), `header_toggle_test.dart` (Properties 21 and 22), `guide_emphasis_test.dart` (Property 23, `kiri_check` seed 936001, 200 cases), `key_hint_test.dart` (Property 24), `expand_style_test.dart` (Property 25) and `chosen_candidate_test.dart` (Properties 26 and 27). The Property 21 layout order is checked by the changed `layout_test.dart` (change H). No `pumpAndSettle`; every description starts with its requirement IDs.

### Change H (existing tests, amendment 2)

Only lines that asserted a behaviour replaced by V21, V23 or V26. Line numbers are those of HEAD 5d4cd2d.

**`app/test/key_screen_test.dart`** (V26: the caption is now a `Text.rich` with a longer text)

| Line | Before | After |
| --- | --- | --- |
| 142 | `return text.data ?? '';` (in `keyLabel`) | `return text.data ?? text.textSpan!.toPlainText();` |
| 384, 423, 475, 481, 502, 518, 526, 830 | `expect(h.keyLabel, 'Pressed');` | `expect(h.keyLabel, OnScreenKey.pressedCaption);` |

**`app/test/layout_test.dart`** (V21: guide above the card; V23: Letters_Panel shown at startup)

| Line | Before | After |
| --- | --- | --- |
| 215–217 | doc: "… starts an Expand … and opens the Letters_Panel …" | doc: "… starts an Expand …; the Letters_Panel is shown from startup (V23) …" |
| 224 | `await h.tapButton('Letters');` before `expect(h.state.lettersVisible, isTrue);` | removed; the `expect` stays |
| 231–233 | description "… a right column (Sentence_Card, Guide_Panel, …)" | "REQ-LOOK-6, REQ-LOOK-34, … a right column (Guide_Panel, Sentence_Card, …)" |
| 266 | `expect(card.top, moreOrLessEquals(key.top));` | `final guide = h.rectOf(find.byType(GuidePanel));` and `expect(guide.top, moreOrLessEquals(key.top));` |
| 268–269 | right-column order `SentenceCard`, `GuidePanel` | `GuidePanel`, `SentenceCard` |
| 289–292 | description "… Header, Sentence_Card, Guide_Panel, …" | "REQ-LOOK-7, REQ-LOOK-34, … Header, Guide_Panel, Sentence_Card, …" |
| 298–299 | narrow order `SentenceCard`, `GuidePanel` | `GuidePanel`, `SentenceCard` |
| 426–428 | `// Letters_Panel.`, one tap, `findsOneWidget`, `expectUnmoved('when the Letters_Panel appeared')` | a first tap, `findsNothing` and `expectUnmoved('when the Letters_Panel was hidden')`, then the original tap, `findsOneWidget` and `expectUnmoved('when the Letters_Panel appeared')` |
| 458 | `await h.tapButton('Letters');` before the Failure_Message order check | removed (the panel is already shown) |
| 725 | `await h.tapButton('Letters');` in the audited state `Letters_Panel open` | removed (the panel is already shown) |

**`app/test/guide_panel_test.dart`** (V23)

| Line | Before | After |
| --- | --- | --- |
| 364 | `await h.tapButton('Letters');` before `expect(find.byType(LettersPanel), findsOneWidget);` | removed; the `expect` stays |
| 287, 289, 290 (V30) | `// While shown, the Guide_Button keeps it shown.`, `expect(h.guideShown, isTrue);`, `expect(h.guide.markSeenCalls, 1);` | `// While shown, the Guide_Button closes it like Skip guide (V30).`, `expect(h.guideShown, isFalse);`, `expect(h.guide.markSeenCalls, 2);` |

**`app/test/button_states_test.dart`** (added by amendment 2, changed by V29): the hover test now expects `(speakHover, onGhostLight)` for Speak and `(expandHover, night)` for the enabled Expand instead of `(raised, text)`; every other variant is unchanged. Two tests are added (the hover colours and pairs, and a mouse over Speak and Expand).

Not changed: `action_bar_test.dart` (labels stay the direct `Text` child and the rest colours are unchanged), `focus_ring_test.dart` (the new `ScreenHeader` parameters have defaults; the rings are unchanged), `glow_test.dart` (`SounderGlow.all` unchanged), `colors_test.dart`, `contrast_audit_test.dart`, `expansion_screen_test.dart`, `source_rules_test.dart`, `look_source_rules_test.dart` and every other file. The REQ-GUIDE-6 assertion "While shown, the Guide_Button keeps it shown" was kept by amendment 2 and is changed by V30 (row above).

### Replaced and amended requirements (amendment 2)

| Requirement | Current rule (summary) | Change |
| --- | --- | --- |
| first-run-guide REQ-GUIDE-6 | The Guide_Button shows the panel; while it is shown it stays shown | Guide while shown closes it exactly like Skip guide and stores Guide_Seen (V30). |
| first-run-guide REQ-LETTERS-1 / D6 | Letters_Panel hidden until the Letters_Button is pressed | Shown at startup; the button still toggles it and nothing is stored (V23). |
| key-screen D8 / REQ-SPEAK-1 | Enter is always a Speak_Action; no focused control activates | Kept, except that Enter on a focused Candidate chooses it (V28, requested). |
| shorthand-expansion REQ-CHOICE-3 | A Candidate is chosen by its button or its number key | Also by Enter on the focused Candidate (V28). |
| visual-identity REQ-LOOK-12, 13, 15, 22, 28 | Equal-width row that wraps below 360 px; outline Expand; link-style Guide and Letters; `FittedBox` labels | One 1.4 : 1 : 1 row; Pumpkin Expand while enabled; Header_Toggles; fitted label sizes (V19, V22, V25). |
| visual-identity REQ-LOOK-10, 11 | Captions `Tap for a dot` / `Hold for a dash` and `Pressed` | Key_Hint (V26). |
| visual-identity REQ-LOOK-26 | Controller and state files unchanged | One state field with its set and clear; `initial()` shows the Letters_Panel (V23, V27). |

## Dependencies

- Flutter 3.47.7 (pinned in `deploy.yml`); needs 3.41 or later for `fontWeight` driving the `wght` axis.
- `package:morse_core` `CodeTable` (read only, no change).
- Existing packages only: `flutter_riverpod`, `flutter_tts`, `shared_preferences`, `http`; dev: `flutter_test`, `kiri_check`, `flutter_lints`.
- Font files from google/fonts (`ofl/fraunces`, `ofl/inter`), SIL OFL 1.1.
- No new pub packages.
