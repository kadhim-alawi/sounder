// Tests for the hover, pressed and focus states of every Sounder button
// style (visual-identity V20, item 2 of the browser UI fixes): hover is the
// Raised fill #2A2340 with a 2 px Ghost-light outline, pressed is the
// darker Panel fill, focus is the existing 3 px ring, the label is at least
// 7:1 on its fill in every state, and a disabled button keeps its rest
// look. The candidates and labels are synthetic test data.
import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sounder/ui/action_bar.dart';
import 'package:sounder/ui/sounder_button_style.dart';
import 'package:sounder/ui/sounder_colors.dart';

import 'support/contrast.dart';

/// Every style variant with the fill and label it has at rest.
final Map<String, (ButtonStyle, Color, Color)> variants = {
  'primary (Speak)': (
    sounderPrimaryStyle(),
    SounderColors.ghostLight,
    SounderColors.onGhostLight,
  ),
  'pumpkin (enabled Expand)': (
    sounderPumpkinStyle(),
    SounderColors.pumpkin,
    SounderColors.night,
  ),
  'outline (disabled Expand)': (
    sounderOutlineStyle(),
    Colors.transparent,
    SounderColors.text,
  ),
  'secondary (Undo, Clear, Send, Cancel, Close)': (
    sounderSecondaryStyle(),
    SounderColors.panel,
    SounderColors.text,
  ),
  'link on Night': (
    sounderLinkStyle(onBubble: false),
    Colors.transparent,
    SounderColors.text,
  ),
  'link in the Speech_Bubble': (
    sounderLinkStyle(onBubble: true),
    Colors.transparent,
    SounderColors.bubbleLink,
  ),
  'toggle ON': (
    sounderToggleStyle(on: true),
    SounderColors.ghostTint,
    SounderColors.text,
  ),
  'toggle OFF': (
    sounderToggleStyle(on: false),
    Colors.transparent,
    SounderColors.text,
  ),
  'first Candidate': (
    sounderCandidateStyle(first: true),
    SounderColors.panel,
    SounderColors.text,
  ),
  'other Candidate': (
    sounderCandidateStyle(first: false),
    SounderColors.panel,
    SounderColors.text,
  ),
  'chosen Candidate': (
    sounderCandidateStyle(first: false, chosen: true),
    SounderColors.ghostTint,
    SounderColors.text,
  ),
};

/// The variants whose hover is a lighter tint under their dark label (V29);
/// every other variant hovers to Raised with a Text label.
const Map<String, (Color, Color)> hoverLook = {
  'primary (Speak)': (SounderColors.speakHover, SounderColors.onGhostLight),
  'pumpkin (enabled Expand)': (SounderColors.expandHover, SounderColors.night),
};

const hovered = {WidgetState.hovered};
const pressed = {WidgetState.hovered, WidgetState.pressed};
const touchPressed = {WidgetState.pressed};

void main() {
  for (final MapEntry(key: name, value: (style, rest, label))
      in variants.entries) {
    group('REQ-LOOK-33: $name', () {
      test('REQ-LOOK-33, REQ-LOOKTEST-15: at rest it keeps its own fill and '
          'label', () {
        expect(style.backgroundColor!.resolve({}), rest);
        expect(style.foregroundColor!.resolve({}), label);
      });

      test('REQ-LOOK-33, REQ-LOOKTEST-15: hovered it has the Raised fill and '
          'a Text label (Speak and Expand: a lighter tint under their dark '
          'label) and a 2 px Ghost-light outline (3 px kept on the chosen '
          'Candidate)', () {
        final (fill, text) =
            hoverLook[name] ?? (SounderColors.raised, SounderColors.text);
        expect(style.backgroundColor!.resolve(hovered), fill);
        expect(style.foregroundColor!.resolve(hovered), text);
        final side = style.side!.resolve(hovered)!;
        expect(side.color, SounderColors.ghostLight);
        expect(side.width, name == 'chosen Candidate' ? 3 : 2);
      });

      test('REQ-LOOK-33, REQ-LOOKTEST-15: pressed, with or without hover, it '
          'has the darker Panel fill and the Ghost-light outline', () {
        for (final states in [pressed, touchPressed]) {
          expect(style.backgroundColor!.resolve(states), SounderColors.panel);
          expect(style.foregroundColor!.resolve(states), SounderColors.text);
          expect(style.side!.resolve(states)!.color, SounderColors.ghostLight);
        }
        expect(
          relativeLuminance(SounderColors.panel),
          lessThan(relativeLuminance(SounderColors.raised)),
        );
      });

      test('REQ-LOOK-14, REQ-LOOK-33, REQ-LOOKTEST-15: focus keeps the 3 px '
          'ring outside, also while hovered or pressed', () {
        for (final states in [
          {WidgetState.focused},
          {WidgetState.focused, ...hovered},
          {WidgetState.focused, ...pressed},
        ]) {
          final side = style.side!.resolve(states)!;
          expect(side.width, 3);
          expect(side.strokeAlign, BorderSide.strokeAlignOutside);
        }
      });

      test('REQ-LOOK-2, REQ-LOOK-33, REQ-LOOKTEST-15: the hovered and pressed '
          'labels are at least 7:1 on their fills and registered pairs', () {
        for (final states in [hovered, pressed]) {
          final fg = style.foregroundColor!.resolve(states)!;
          final bg = style.backgroundColor!.resolve(states)!;
          expect(contrastRatio(fg, bg), greaterThanOrEqualTo(7));
          expect(
            SounderColors.textPairs.any(
              (p) => !p.exempt && p.foreground == fg && p.background == bg,
            ),
            isTrue,
          );
        }
      });

      test('REQ-DISABLED-3, REQ-LOOK-33: a disabled button keeps its rest '
          'look while hovered or pressed', () {
        for (final states in [hovered, pressed]) {
          final s = {WidgetState.disabled, ...states};
          expect(style.backgroundColor!.resolve(s), rest);
          expect(style.foregroundColor!.resolve(s), label);
          expect(style.side!.resolve(s), style.side!.resolve({}));
        }
      });
    });
  }

  test('REQ-LOOK-2, REQ-LOOK-33, REQ-LOOKTEST-15: Speak hover is #B8FBE2 '
      'and Expand hover is #FFB98A, each registered under its dark label at '
      '7:1 or more', () {
    expect(SounderColors.speakHover.toARGB32(), 0xFFB8FBE2);
    expect(SounderColors.expandHover.toARGB32(), 0xFFFFB98A);
    for (final (fg, bg) in [
      (SounderColors.onGhostLight, SounderColors.speakHover),
      (SounderColors.night, SounderColors.expandHover),
    ]) {
      expect(contrastRatio(fg, bg), greaterThanOrEqualTo(7));
      expect(
        SounderColors.textPairs.any(
          (p) => !p.exempt && p.foreground == fg && p.background == bg,
        ),
        isTrue,
      );
    }
  });

  testWidgets('REQ-LOOK-33, REQ-LOOKTEST-15: a mouse over Speak and over the '
      'enabled Expand gives each its lighter tint and keeps the dark label', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ActionBar(
            onSpeak: () {},
            onUndo: () {},
            onClear: () {},
            onExpand: () {},
            expandEnabled: true,
          ),
        ),
      ),
    );
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    for (final (label, fill, text) in [
      ('Speak', SounderColors.speakHover, SounderColors.onGhostLight),
      ('Expand', SounderColors.expandHover, SounderColors.night),
    ]) {
      final button = find.widgetWithText(FilledButton, label);
      await mouse.moveTo(tester.getCenter(button));
      await tester.pump();
      final material = tester.widget<Material>(
        find.descendant(of: button, matching: find.byType(Material)),
      );
      expect(material.color, fill, reason: label);
      expect(material.textStyle!.color, text, reason: label);
    }
  });

  testWidgets('REQ-LOOK-33, REQ-LOOKTEST-15: a mouse over Undo gives it the '
      'Raised fill, a Text label and the 2 px Ghost-light outline; moving '
      'away restores the Panel fill', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ActionBar(
            onSpeak: () {},
            onUndo: () {},
            onClear: () {},
            onExpand: () {},
            expandEnabled: true,
          ),
        ),
      ),
    );
    final undo = find.widgetWithText(FilledButton, 'Undo');
    Material material() => tester.widget<Material>(
      find.descendant(of: undo, matching: find.byType(Material)),
    );
    expect(material().color, SounderColors.panel);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(undo));
    await tester.pump();
    expect(material().color, SounderColors.raised);
    expect(material().textStyle!.color, SounderColors.text);
    final side = (material().shape! as OutlinedBorder).side;
    expect(side.color, SounderColors.ghostLight);
    expect(side.width, 2);

    await mouse.moveTo(const Offset(1, 1));
    await tester.pump();
    expect(material().color, SounderColors.panel);
  });
}
