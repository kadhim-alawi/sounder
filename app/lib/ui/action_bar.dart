import 'package:flutter/material.dart';

import 'label_fit.dart';
import 'sounder_button_style.dart';
import 'sounder_glow.dart';
import 'sounder_type.dart';

/// The Action_Bar: Speak first as a full-width primary button 68 logical
/// pixels high with the speak glow, then one row of Expand, Undo and Clear
/// in that order at widths 1.4 : 1 : 1 with [gap] between them, at every
/// bar width (V19). Guide and Letters live in the Header (REQ-LOOK-15).
///
/// Every label is one `Text` with `maxLines: 1` and `softWrap: false`, the
/// direct child of its `FilledButton`. Its font size is the largest size up
/// to the style's own (28 for Speak, 24 for the row) at which the label
/// fits the button's content width, measured with `fittedLabelSize`, so a
/// label never wraps and never overflows at any window width (V19).
///
/// Every button is a `FilledButton` with a Sounder style variant: no
/// splash, transparent overlay, zero elevation, no animation and at least
/// 64 by 64 logical pixels for Expand, Undo and Clear (key-screen D9,
/// visual-identity V1, V16). Expand is always present, so the layout does
/// not move. While enabled it has the Pumpkin style and the orange
/// `SounderGlow.expand` glow (V25). While Expand is not offered it is
/// disabled, exposed as disabled to assistive technology, and drawn in the
/// outline style at opacity 0.5 with the same size, shape and position;
/// only that disabled label is exempt from the 7:1 contrast rule.
///
/// REQ-LOOK-12, REQ-LOOK-13, REQ-LOOK-14, REQ-LOOK-28, REQ-LOOK-32,
/// REQ-LOOK-38, REQ-LOOKAMEND-8, REQ-LOOKAMEND-10, REQ-COMPOSE-3,
/// REQ-COMPOSE-4, REQ-COMPOSE-5, REQ-A11Y-1, REQ-A11Y-2, REQ-A11Y-4,
/// REQ-KEY-12, REQ-TOKENS-2, REQ-TOKENS-4, REQ-DISABLED-1, REQ-DISABLED-2,
/// REQ-DISABLED-3.
class ActionBar extends StatelessWidget {
  /// Creates the action bar. REQ-COMPOSE-5, REQ-TOKENS-4, REQ-LOOK-12.
  const ActionBar({
    super.key,
    required this.onSpeak,
    required this.onUndo,
    required this.onClear,
    required this.onExpand,
    required this.expandEnabled,
  });

  /// Height of the Speak button in logical pixels. REQ-LOOK-12.
  static const double speakHeight = 68;

  /// Gap between buttons in logical pixels. REQ-LOOK-12.
  static const double gap = 12;

  /// Vertical gap between Speak and the Expand, Undo and Clear row, in
  /// logical pixels. Wider than [gap] so the disabled, transparent Expand
  /// label stays [SounderGlow.clearance] away from the Speak glow box.
  /// REQ-LOOK-4, REQ-LOOK-12.
  static const double speakRowGap = 20;

  /// Narrowest bar width at which Expand, Undo and Clear share one row.
  /// Since V19 the row is used at every width, so this is 0. REQ-LOOK-12,
  /// REQ-LOOK-32.
  static const double equalRowMinWidth = 0;

  /// Flex of Expand in the row; Undo and Clear have [rowFlex] each, giving
  /// 1.4 : 1 : 1. REQ-LOOK-32.
  static const int expandFlex = 14;

  /// Flex of Undo and of Clear in the row. REQ-LOOK-32.
  static const int rowFlex = 10;

  /// Horizontal padding inside Expand, Undo and Clear, in logical pixels,
  /// so the labels keep their full size in the narrowest bar. REQ-LOOK-32.
  static const double rowPadding = 8;

  /// Room kept free beside each label for the 2 px border on each side,
  /// in logical pixels. REQ-LOOK-32.
  static const double borderAllowance = 4;

  /// Called when Speak is activated (a Speak_Action). REQ-SPEAK-1.
  final VoidCallback onSpeak;

  /// Called when Undo is activated. REQ-COMPOSE-3.
  final VoidCallback onUndo;

  /// Called when Clear is activated. REQ-COMPOSE-4.
  final VoidCallback onClear;

  /// Called when Expand is activated (an Expand_Action), only while
  /// [expandEnabled] is true. REQ-TOKENS-4.
  final VoidCallback onExpand;

  /// Whether Expand is offered. When false the Expand button is disabled,
  /// drawn at opacity 0.5, and activating it does nothing. REQ-TOKENS-2,
  /// REQ-DISABLED-1, REQ-DISABLED-2, REQ-LOOKAMEND-10.
  final bool expandEnabled;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final unit = (width - 2 * gap) / (expandFlex + 2 * rowFlex);
        final rowAvailable = [
          unit * expandFlex,
          unit * rowFlex,
          unit * rowFlex,
        ].map((w) => w - 2 * rowPadding - borderAllowance).toList();

        // A row button's style with its label size fitted to [available].
        // REQ-LOOK-28, REQ-LOOK-32.
        ButtonStyle rowStyle(ButtonStyle base, String label, double available) {
          final size = fittedLabelSize(
            text: label,
            size: 24,
            weight: FontWeight.w600,
            maxWidth: available,
            textScaler: scaler,
          );
          final textStyle = base.textStyle!.resolve(<WidgetState>{})!;
          return base.copyWith(
            padding: const WidgetStatePropertyAll(
              EdgeInsets.symmetric(horizontal: rowPadding, vertical: 12),
            ),
            textStyle: WidgetStatePropertyAll(
              SounderType.body(size, FontWeight.w600, textStyle.color!),
            ),
          );
        }

        Text label(String text) => Text(text, maxLines: 1, softWrap: false);

        // The glow sits on a box behind the button with the button's
        // stadium shape, so it follows the pill outline. REQ-LOOK-4,
        // REQ-LOOK-12.
        final speakSize = fittedLabelSize(
          text: 'Speak',
          size: 28,
          weight: FontWeight.w700,
          maxWidth: width - 48 - borderAllowance,
          textScaler: scaler,
        );
        final primary = sounderPrimaryStyle();
        final speak = DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: const BorderRadius.all(
              Radius.circular(speakHeight / 2),
            ),
            boxShadow: [SounderGlow.speak.shadow],
          ),
          child: SizedBox(
            height: speakHeight,
            child: FilledButton(
              style: primary.copyWith(
                textStyle: WidgetStatePropertyAll(
                  SounderType.body(
                    speakSize,
                    FontWeight.w700,
                    primary.textStyle!.resolve(<WidgetState>{})!.color!,
                  ),
                ),
              ),
              onPressed: onSpeak,
              child: label('Speak'),
            ),
          ),
        );

        // Enabled: Pumpkin fill with the orange glow (V25). Disabled: the
        // outline style under Opacity 0.5, which fades background, border
        // and label together and keeps the size and position; onPressed:
        // null exposes the button as disabled. REQ-DISABLED-1,
        // REQ-DISABLED-2, REQ-LOOK-38, REQ-LOOKAMEND-10.
        final expandButton = FilledButton(
          style: rowStyle(
            expandEnabled ? sounderPumpkinStyle() : sounderOutlineStyle(),
            'Expand',
            rowAvailable[0],
          ),
          onPressed: expandEnabled ? onExpand : null,
          child: label('Expand'),
        );
        final expand = Opacity(
          opacity: expandEnabled ? 1.0 : 0.5,
          child: expandEnabled
              ? DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.all(Radius.circular(32)),
                    boxShadow: [SounderGlow.expand.shadow],
                  ),
                  child: expandButton,
                )
              : expandButton,
        );
        final secondary = sounderSecondaryStyle();
        final undo = FilledButton(
          style: rowStyle(secondary, 'Undo', rowAvailable[1]),
          onPressed: onUndo,
          child: label('Undo'),
        );
        final clear = FilledButton(
          style: rowStyle(secondary, 'Clear', rowAvailable[2]),
          onPressed: onClear,
          child: label('Clear'),
        );

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            speak,
            const SizedBox(height: speakRowGap),
            Row(
              children: [
                Expanded(flex: expandFlex, child: expand),
                const SizedBox(width: gap),
                Expanded(flex: rowFlex, child: undo),
                const SizedBox(width: gap),
                Expanded(flex: rowFlex, child: clear),
              ],
            ),
          ],
        );
      },
    );
  }
}
