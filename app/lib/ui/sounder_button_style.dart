import 'package:flutter/material.dart';

import 'sounder_colors.dart';
import 'sounder_type.dart';

/// The shared focus rule: [normal] at rest, and while the control has
/// keyboard focus a 3 px ring in [ring] drawn outside the control's shape
/// (`BorderSide.strokeAlignOutside`). [ring] is Ghost-light, or Bubble text
/// for a control inside the Speech_Bubble (V5). REQ-LOOK-14.
///
/// While the control is hovered or pressed and not focused, the side is the
/// [hover] outline instead (V20). REQ-LOOK-33.
WidgetStateProperty<BorderSide> focusRingSide({
  required BorderSide normal,
  Color ring = SounderColors.ghostLight,
  BorderSide? hover,
}) => WidgetStateProperty.resolveWith((states) {
  if (states.contains(WidgetState.focused)) {
    return BorderSide(
      color: ring,
      width: 3,
      strokeAlign: BorderSide.strokeAlignOutside,
    );
  }
  if (hover != null && _isActive(states)) return hover;
  return normal;
});

/// The 2 px Ghost-light hover and pressed outline (V20). REQ-LOOK-33.
const BorderSide hoverOutline = BorderSide(
  color: SounderColors.ghostLight,
  width: 2,
);

/// Fill of every button while hovered (V20). REQ-LOOK-33.
const Color hoverFill = SounderColors.raised;

/// Fill of every button while pressed: one step darker than [hoverFill]
/// (V20). REQ-LOOK-33.
const Color pressedFill = SounderColors.panel;

/// Label colour of every button while hovered or pressed: Text, which is
/// at least 7:1 on both [hoverFill] and [pressedFill] (V20). REQ-LOOK-33.
const Color activeLabel = SounderColors.text;

/// Hovered or pressed, and not disabled. A disabled button keeps its rest
/// look (REQ-DISABLED-3). REQ-LOOK-33.
bool _isActive(Set<WidgetState> states) =>
    !states.contains(WidgetState.disabled) &&
    (states.contains(WidgetState.hovered) ||
        states.contains(WidgetState.pressed));

/// The parts every Sounder variant shares (key-screen D9): no splash, a
/// transparent overlay, no shadow, zero elevation and no animation.
///
/// State look (V20): at rest and while disabled the variant's own
/// [background] and [foreground], so a disabled button keeps its look and
/// only the caller's `Opacity` changes it (REQ-DISABLED-3); while hovered
/// [hoverBackground] with [hoverForeground] ([hoverFill] with
/// [activeLabel] unless the variant gives a lighter tint, V29); while
/// pressed [pressedFill] with
/// [activeLabel]; and the [hoverOutline] (or [hover] when given) unless the
/// button has focus, when the Focus_Ring wins.
/// REQ-LOOK-13, REQ-LOOK-33, REQ-LOOKAMEND-8.
ButtonStyle _base({
  required Size minimumSize,
  required EdgeInsetsGeometry padding,
  required Color background,
  required Color foreground,
  required TextStyle textStyle,
  required BorderSide normal,
  Color ring = SounderColors.ghostLight,
  BorderSide hover = hoverOutline,
  Color hoverBackground = hoverFill,
  Color hoverForeground = activeLabel,
  OutlinedBorder? shape,
}) => ButtonStyle(
  minimumSize: WidgetStatePropertyAll(minimumSize),
  padding: WidgetStatePropertyAll(padding),
  backgroundColor: WidgetStateProperty.resolveWith((states) {
    if (!_isActive(states)) return background;
    return states.contains(WidgetState.pressed) ? pressedFill : hoverBackground;
  }),
  foregroundColor: WidgetStateProperty.resolveWith((states) {
    if (!_isActive(states)) return foreground;
    return states.contains(WidgetState.pressed) ? activeLabel : hoverForeground;
  }),
  overlayColor: const WidgetStatePropertyAll(Colors.transparent),
  shadowColor: const WidgetStatePropertyAll(Colors.transparent),
  surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
  elevation: const WidgetStatePropertyAll(0),
  splashFactory: NoSplash.splashFactory,
  animationDuration: Duration.zero,
  textStyle: WidgetStatePropertyAll(textStyle),
  side: focusRingSide(normal: normal, ring: ring, hover: hover),
  shape: shape == null ? null : WidgetStatePropertyAll(shape),
);

/// Speak: Ghost-light fill, Text-on-ghost-light label in Inter 700 at 28,
/// 68 logical pixels high (the Action_Bar makes it full width), with a
/// Ghost-light focus ring. REQ-LOOK-12, REQ-LOOK-13, REQ-LOOK-14,
/// REQ-LOOK-33, REQ-LOOKAMEND-8.
ButtonStyle sounderPrimaryStyle() => _base(
  minimumSize: const Size(48, 68),
  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
  background: SounderColors.ghostLight,
  foreground: SounderColors.onGhostLight,
  textStyle: SounderType.body(28, FontWeight.w700, SounderColors.onGhostLight),
  normal: BorderSide.none,
  // Hover lightens to Speak_Hover and keeps the dark label (V29).
  hoverBackground: SounderColors.speakHover,
  hoverForeground: SounderColors.onGhostLight,
);

/// The disabled Expand: transparent, 2 px Text border, Text label in Inter
/// 600 at 24, at least 64 by 64, drawn under `Opacity(0.5)` by the
/// Action_Bar. REQ-LOOK-13, REQ-LOOK-14, REQ-LOOKAMEND-8,
/// REQ-LOOKAMEND-10.
ButtonStyle sounderOutlineStyle() => _base(
  minimumSize: const Size(64, 64),
  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
  background: Colors.transparent,
  foreground: SounderColors.text,
  textStyle: SounderType.body(24, FontWeight.w600, SounderColors.text),
  normal: const BorderSide(color: SounderColors.text, width: 2),
);

/// The enabled Expand (V25): Pumpkin fill, Night label (8.96:1) in Inter
/// 600 at 24, no border, at least 64 by 64. The Action_Bar adds the
/// `SounderGlow.expand` glow. REQ-LOOK-13, REQ-LOOK-14, REQ-LOOK-33,
/// REQ-LOOK-38.
ButtonStyle sounderPumpkinStyle() => _base(
  minimumSize: const Size(64, 64),
  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
  background: SounderColors.pumpkin,
  foreground: SounderColors.night,
  textStyle: SounderType.body(24, FontWeight.w600, SounderColors.night),
  normal: BorderSide.none,
  // Hover lightens to Expand_Hover and keeps the dark label (V29).
  hoverBackground: SounderColors.expandHover,
  hoverForeground: SounderColors.night,
);

/// Undo, Clear, Send, Cancel and the Fallback_View Close: Panel fill, 2 px
/// Control-outline border (V16), Text label in Inter 600 at 24, at least 64
/// by 64. REQ-LOOK-13, REQ-LOOK-14, REQ-LOOK-33, REQ-LOOKAMEND-8.
ButtonStyle sounderSecondaryStyle() => _base(
  minimumSize: const Size(64, 64),
  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
  background: SounderColors.panel,
  foreground: SounderColors.text,
  textStyle: SounderType.body(24, FontWeight.w600, SounderColors.text),
  normal: const BorderSide(color: SounderColors.controlOutline, width: 2),
);

/// Skip guide and the bubble's Close (and any link on Night): transparent,
/// underlined Inter 600 at 22, at least 48 by 48. The label is Text on
/// Night, or Bubble link with a Bubble-text focus ring when [onBubble].
/// The underline takes the label colour in every state. REQ-LOOK-13,
/// REQ-LOOK-14, REQ-LOOK-33, REQ-LOOKAMEND-8.
ButtonStyle sounderLinkStyle({required bool onBubble}) {
  final label = onBubble ? SounderColors.bubbleLink : SounderColors.text;
  return _base(
    minimumSize: const Size(48, 48),
    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    background: Colors.transparent,
    foreground: label,
    textStyle: SounderType.body(
      22,
      FontWeight.w600,
      label,
    ).copyWith(decoration: TextDecoration.underline),
    normal: BorderSide.none,
    ring: onBubble ? SounderColors.bubbleText : SounderColors.ghostLight,
  );
}

/// A Header_Toggle (Guide, Letters; V22): Inter 600 at 22 in Text, at
/// least 48 by 48. ON: Ghost_Tint fill and a 2 px Ghost-light border; OFF:
/// transparent with a 2 px Control-outline border. REQ-LOOK-13,
/// REQ-LOOK-14, REQ-LOOK-33, REQ-LOOK-35.
ButtonStyle sounderToggleStyle({required bool on}) => _base(
  minimumSize: const Size(48, 48),
  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
  background: on ? SounderColors.ghostTint : Colors.transparent,
  foreground: SounderColors.text,
  textStyle: SounderType.body(22, FontWeight.w600, SounderColors.text),
  normal: BorderSide(
    color: on ? SounderColors.ghostLight : SounderColors.controlOutline,
    width: 2,
  ),
);

/// A Candidate card: Panel fill, radius 22, at least 80 high, with a 2 px
/// Ghost-light border when [first] and a 1 px Panel-border edge otherwise
/// (decoration; the card is identified by its number and text). The
/// Chosen_Candidate (V27) has a Ghost_Tint fill and a 3 px Ghost-light
/// border, kept while hovered. REQ-LOOK-13, REQ-LOOK-14, REQ-LOOK-22,
/// REQ-LOOK-33, REQ-LOOK-40.
ButtonStyle sounderCandidateStyle({required bool first, bool chosen = false}) {
  const chosenSide = BorderSide(color: SounderColors.ghostLight, width: 3);
  return _base(
    minimumSize: const Size(48, 80),
    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
    background: chosen ? SounderColors.ghostTint : SounderColors.panel,
    foreground: SounderColors.text,
    textStyle: SounderType.body(24, FontWeight.w500, SounderColors.text),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.all(Radius.circular(22)),
    ),
    normal: chosen
        ? chosenSide
        : first
        ? const BorderSide(color: SounderColors.ghostLight, width: 2)
        : const BorderSide(color: SounderColors.panelBorder, width: 1),
    hover: chosen ? chosenSide : hoverOutline,
  );
}
