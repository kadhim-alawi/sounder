import 'package:flutter/painting.dart';

/// A foreground drawn directly on a background, listed so the contrast test
/// checks exactly the pairs the screen uses. REQ-LOOK-1, REQ-LOOK-2,
/// REQ-LOOK-3, REQ-A11Y-3.
final class TextPair {
  /// Creates a pair named [name] of [foreground] on [background].
  const TextPair(
    this.name,
    this.foreground,
    this.background, {
    this.exempt = false,
  });

  /// Human-readable name, used in test descriptions.
  final String name;

  /// The colour of the text or shape.
  final Color foreground;

  /// The opaque colour directly behind it.
  final Color background;

  /// True only for the disabled Expand label (REQ-DISABLED-3), which is
  /// excused from the 7:1 check.
  final bool exempt;
}

/// The Sounder palette: the only place colour values are written, plus the
/// registry of every text/background pair ([textPairs], at least 7:1) and
/// every information-carrying shape pair ([graphicPairs], at least 3:1).
/// REQ-LOOK-1, REQ-LOOK-2, REQ-LOOK-3.
abstract final class SounderColors {
  /// Screen background. REQ-LOOK-1.
  static const Color night = Color(0xFF14101F);

  /// Cards, tiles and secondary buttons. REQ-LOOK-1.
  static const Color panel = Color(0xFF1F1A2E);

  /// Card edges; decoration only, so not in [graphicPairs]. REQ-LOOK-1.
  static const Color panelBorder = Color(0xFF3A3152);

  /// Control and pending-tile outlines (V16). REQ-LOOK-1, REQ-LOOK-3.
  static const Color controlOutline = Color(0xFF756A99);

  /// Released key, inner gradient stop. REQ-LOOK-1.
  static const Color raised = Color(0xFF2A2340);

  /// Main text. REQ-LOOK-1.
  static const Color text = Color(0xFFF4F0FF);

  /// Secondary text, used only on [panel]. REQ-LOOK-1.
  static const Color mutedText = Color(0xFFB9B0CF);

  /// Actions, focus rings and glow. REQ-LOOK-1.
  static const Color ghostLight = Color(0xFF7CF5C8);

  /// Text and shapes on [ghostLight]. REQ-LOOK-1.
  static const Color onGhostLight = Color(0xFF0E2A21);

  /// The NEXT marker, the ghost cheeks, and the enabled Expand fill and
  /// glow. REQ-LOOK-1, REQ-LOOK-38.
  static const Color pumpkin = Color(0xFFFF9B54);

  /// Guide speech bubble. REQ-LOOK-1.
  static const Color bubble = Color(0xFFF4F0FF);

  /// Step text in the bubble. REQ-LOOK-1.
  static const Color bubbleText = Color(0xFF14101F);

  /// `STEP n OF 5` label in the bubble. REQ-LOOK-1.
  static const Color bubbleLabel = Color(0xFF4A3F66);

  /// Skip guide and Close links in the bubble. REQ-LOOK-1.
  static const Color bubbleLink = Color(0xFF3B3155);

  /// Ghost_Tint: [ghostLight] at 18 % blended over [night] (#27393D), the
  /// tinted fill of a Header toggle that is ON and of the chosen Candidate.
  /// A derived colour, not a 15th Palette value; `colors_test.dart` checks
  /// the blend. REQ-LOOK-1, REQ-LOOK-35, REQ-LOOK-39.
  static const Color ghostTint = Color(0xFF27393D);

  /// Speak_Hover: the lighter mint fill of Speak while hovered (#B8FBE2),
  /// under the unchanged [onGhostLight] label (13.07:1). A derived colour
  /// chosen by the user, not a Palette value. REQ-LOOK-33.
  static const Color speakHover = Color(0xFFB8FBE2);

  /// Expand_Hover: the lighter orange fill of the enabled Expand while
  /// hovered (#FFB98A), under the unchanged [night] label (11.18:1). A
  /// derived colour chosen by the user, not a Palette value. REQ-LOOK-33.
  static const Color expandHover = Color(0xFFFFB98A);

  /// [text] at 0.5 opacity composited over [night] (#84808F, 4.86:1), as
  /// the disabled Expand label is drawn under `Opacity(0.5)`. Stored opaque
  /// so the WCAG formula gives the as-seen ratio. Used only by the exempt
  /// entry in [textPairs]; widgets draw [text] inside an `Opacity`, never
  /// this colour. REQ-LOOK-2, REQ-DISABLED-3.
  static const Color _textHalfOnNight = Color(0xFF84808F);

  /// [text] at 40 % composited over [raised] (#7B758C, 3.37:1), the hint
  /// shapes on the released key. Stored opaque for the same reason; widgets
  /// draw [text] at 40 % alpha. REQ-LOOK-3.
  static const Color _textHintOnRaised = Color(0xFF7B758C);

  /// Every text/background pair drawn on screen, each at least 7:1 except
  /// the single exempt pair (the disabled Expand label). REQ-LOOK-2.
  static const List<TextPair> textPairs = [
    TextPair('Text on Night', text, night),
    TextPair('Text on Panel', text, panel),
    TextPair('Text on Raised', text, raised),
    TextPair('Muted text on Panel', mutedText, panel),
    TextPair('Text-on-ghost-light on Ghost-light', onGhostLight, ghostLight),
    TextPair('Night on Text', night, text),
    TextPair('Bubble text on Bubble', bubbleText, bubble),
    TextPair('Bubble label on Bubble', bubbleLabel, bubble),
    TextPair('Bubble link on Bubble', bubbleLink, bubble),
    TextPair('Pumpkin on Panel', pumpkin, panel),
    TextPair('Night on Pumpkin', night, pumpkin),
    TextPair('Text on Ghost tint', text, ghostTint),
    TextPair('Text-on-ghost-light on Speak hover', onGhostLight, speakHover),
    TextPair('Night on Expand hover', night, expandHover),
    TextPair(
      'Text at 0.5 opacity on Night',
      _textHalfOnNight,
      night,
      exempt: true,
    ),
  ];

  /// Non-text shapes that carry information (Morse shapes, focus rings,
  /// the NEXT border, control outlines), each at least 3:1 (WCAG 1.4.11).
  /// [panelBorder] is decoration and is not listed. REQ-LOOK-3.
  static const List<TextPair> graphicPairs = [
    TextPair('Text shapes on Raised', text, raised),
    TextPair(
      'Text-on-ghost-light shapes on Ghost-light',
      onGhostLight,
      ghostLight,
    ),
    TextPair('Text shapes on Panel', text, panel),
    TextPair('Hint shapes: Text at 40% on Raised', _textHintOnRaised, raised),
    TextPair('Ghost-light focus ring on Night', ghostLight, night),
    TextPair('Ghost-light focus ring on Panel', ghostLight, panel),
    TextPair('Bubble-text focus ring on Bubble', bubbleText, bubble),
    TextPair('Pumpkin border on Panel', pumpkin, panel),
    TextPair('Control outline on Panel', controlOutline, panel),
    TextPair('Control outline on Night', controlOutline, night),
    TextPair('Ghost-light border and dot on Ghost tint', ghostLight, ghostTint),
    TextPair('Ghost-light hover outline on Raised', ghostLight, raised),
  ];
}
