import 'package:flutter/material.dart';

import 'sounder_colors.dart';
import 'sounder_type.dart';

/// The shared focus rule: [normal] at rest, and while the control has
/// keyboard focus a 3 px ring in [ring] drawn outside the control's shape
/// (`BorderSide.strokeAlignOutside`). [ring] is Ghost-light, or Bubble text
/// for a control inside the Speech_Bubble (V5). REQ-LOOK-14.
WidgetStateProperty<BorderSide> focusRingSide({
  required BorderSide normal,
  Color ring = SounderColors.ghostLight,
}) => WidgetStateProperty.resolveWith(
  (states) => states.contains(WidgetState.focused)
      ? BorderSide(
          color: ring,
          width: 3,
          strokeAlign: BorderSide.strokeAlignOutside,
        )
      : normal,
);

/// The parts every Sounder variant shares (key-screen D9): no splash, a
/// transparent overlay, no shadow, zero elevation and no animation.
/// Colours use [WidgetStatePropertyAll] so a disabled button keeps the same
/// look and only the caller's `Opacity` changes it (REQ-DISABLED-3).
/// REQ-LOOK-13, REQ-LOOKAMEND-8.
ButtonStyle _base({
  required Size minimumSize,
  required EdgeInsetsGeometry padding,
  required Color background,
  required Color foreground,
  required TextStyle textStyle,
  required WidgetStateProperty<BorderSide> side,
  OutlinedBorder? shape,
}) => ButtonStyle(
  minimumSize: WidgetStatePropertyAll(minimumSize),
  padding: WidgetStatePropertyAll(padding),
  backgroundColor: WidgetStatePropertyAll(background),
  foregroundColor: WidgetStatePropertyAll(foreground),
  overlayColor: const WidgetStatePropertyAll(Colors.transparent),
  shadowColor: const WidgetStatePropertyAll(Colors.transparent),
  surfaceTintColor: const WidgetStatePropertyAll(Colors.transparent),
  elevation: const WidgetStatePropertyAll(0),
  splashFactory: NoSplash.splashFactory,
  animationDuration: Duration.zero,
  textStyle: WidgetStatePropertyAll(textStyle),
  side: side,
  shape: shape == null ? null : WidgetStatePropertyAll(shape),
);

/// Speak: Ghost-light fill, Text-on-ghost-light label in Inter 700 at 28,
/// 68 logical pixels high (the Action_Bar makes it full width), with a
/// Ghost-light focus ring. REQ-LOOK-12, REQ-LOOK-13, REQ-LOOK-14,
/// REQ-LOOKAMEND-8.
ButtonStyle sounderPrimaryStyle() => _base(
  minimumSize: const Size(48, 68),
  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
  background: SounderColors.ghostLight,
  foreground: SounderColors.onGhostLight,
  textStyle: SounderType.body(28, FontWeight.w700, SounderColors.onGhostLight),
  side: focusRingSide(normal: BorderSide.none),
);

/// Expand: transparent, 2 px Text border, Text label in Inter 600 at 24, at
/// least 64 by 64. REQ-LOOK-13, REQ-LOOK-14, REQ-LOOKAMEND-8,
/// REQ-LOOKAMEND-10.
ButtonStyle sounderOutlineStyle() => _base(
  minimumSize: const Size(64, 64),
  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
  background: Colors.transparent,
  foreground: SounderColors.text,
  textStyle: SounderType.body(24, FontWeight.w600, SounderColors.text),
  side: focusRingSide(
    normal: const BorderSide(color: SounderColors.text, width: 2),
  ),
);

/// Undo, Clear, Send, Cancel and the Fallback_View Close: Panel fill, 2 px
/// Control-outline border (V16), Text label in Inter 600 at 24, at least 64
/// by 64. REQ-LOOK-13, REQ-LOOK-14, REQ-LOOKAMEND-8.
ButtonStyle sounderSecondaryStyle() => _base(
  minimumSize: const Size(64, 64),
  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
  background: SounderColors.panel,
  foreground: SounderColors.text,
  textStyle: SounderType.body(24, FontWeight.w600, SounderColors.text),
  side: focusRingSide(
    normal: const BorderSide(color: SounderColors.controlOutline, width: 2),
  ),
);

/// Guide, Letters, Skip guide and the bubble's Close: transparent,
/// underlined Inter 600 at 22, at least 48 by 48. The label is Text on
/// Night, or Bubble link with a Bubble-text focus ring when [onBubble].
/// REQ-LOOK-13, REQ-LOOK-14, REQ-LOOK-15, REQ-LOOKAMEND-8.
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
    ).copyWith(decoration: TextDecoration.underline, decorationColor: label),
    side: focusRingSide(
      normal: BorderSide.none,
      ring: onBubble ? SounderColors.bubbleText : SounderColors.ghostLight,
    ),
  );
}

/// A Candidate card: Panel fill, radius 22, at least 80 high, with a 2 px
/// Ghost-light border when [first] and a 1 px Panel-border edge otherwise
/// (decoration; the card is identified by its number and text).
/// REQ-LOOK-13, REQ-LOOK-14, REQ-LOOK-22.
ButtonStyle sounderCandidateStyle({required bool first}) => _base(
  minimumSize: const Size(48, 80),
  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
  background: SounderColors.panel,
  foreground: SounderColors.text,
  textStyle: SounderType.body(24, FontWeight.w500, SounderColors.text),
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.all(Radius.circular(22)),
  ),
  side: focusRingSide(
    normal: first
        ? const BorderSide(color: SounderColors.ghostLight, width: 2)
        : const BorderSide(color: SounderColors.panelBorder, width: 1),
  ),
);
