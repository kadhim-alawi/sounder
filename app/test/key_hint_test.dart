// Tests for the Key_Hint inside the On_Screen_Key (visual-identity V26,
// item 8 of the browser UI fixes): `Press`, a keycap-style `Space`, then
// `or tap here · quick = dot · hold = dash`; while pressed, `Pressed` and
// `Release Space to finish the symbol`. The key's semantics do not change.
// The harness and mocks come from layout_test.dart; nothing is stored, sent
// or spoken. No pumpAndSettle (REQ-LOOKTEST-9).
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sounder/ui/on_screen_key.dart';
import 'package:sounder/ui/sounder_colors.dart';

import 'layout_test.dart' show pumpLayoutScreen;

/// The widths named for the key tests.
const List<double> hintWidths = [320, 1024, 1920];

Finder _caption() =>
    find.descendant(of: find.byType(OnScreenKey), matching: find.byType(Text));

/// The words of [s] with every run of whitespace (no-break spaces and line
/// breaks included) made one space.
String _words(String s) => s.replaceAll(RegExp(r'[\s\u00A0]+'), ' ').trim();

/// The keycap span: the one span whose text is the keycap.
TextSpan _keycap(InlineSpan root) {
  TextSpan? found;
  root.visitChildren((span) {
    if (span is TextSpan && span.text == OnScreenKey.keycap) found = span;
    return true;
  });
  return found!;
}

void main() {
  test('REQ-LOOK-37, REQ-LOOKTEST-15: the hint texts read as item 8 asks', () {
    expect(
      _words(OnScreenKey.releasedCaption),
      'Press Space or tap here quick = dot \u00B7 hold = dash',
    );
    expect(
      _words(OnScreenKey.pressedCaption),
      'Pressed Release Space to finish the symbol',
    );
    expect(OnScreenKey.releasedCaption, startsWith('Press '));
    expect(OnScreenKey.pressedCaption, startsWith('Pressed\n'));
  });

  for (final width in hintWidths) {
    testWidgets('REQ-LOOK-37, REQ-LOOK-10, REQ-LOOK-11, REQ-LOOKAMEND-4, '
        'REQ-LOOKTEST-15: at $width px the key always shows the hint with a '
        'bold, outlined Space keycap, inside the circle, and its semantics stay '
        'Morse key / released or pressed', (tester) async {
      final semantics = tester.ensureSemantics();
      final h = await pumpLayoutScreen(tester, width: width);
      final key = find.byType(OnScreenKey);
      final diameter = tester.widget<OnScreenKey>(key).diameter;

      for (final pressed in [false, true]) {
        if (pressed) {
          h.clock.now += 100000;
          await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
          await h.frame();
        }
        expect(_caption(), findsOneWidget);
        final text = tester.widget<Text>(_caption());
        expect(
          text.textSpan!.toPlainText(),
          pressed ? OnScreenKey.pressedCaption : OnScreenKey.releasedCaption,
        );

        final paragraph = tester.renderObject<RenderParagraph>(
          find.descendant(of: _caption(), matching: find.byType(RichText)),
        );
        final keycap = _keycap(paragraph.text);
        expect(keycap.style!.fontWeight, FontWeight.w700);
        final paint = keycap.style!.background!;
        expect(paint.style, PaintingStyle.stroke);
        expect(paint.strokeWidth, 2);
        expect(
          paint.color.toARGB32(),
          (pressed ? SounderColors.onGhostLight : SounderColors.text)
              .toARGB32(),
        );

        // The hint fits the 0.72 × diameter box and the key square, and
        // no glyph is clipped.
        expect(paragraph.didExceedMaxLines, isFalse);
        expect(
          paragraph.size.width,
          lessThanOrEqualTo(OnScreenKey.captionWidthFactor * diameter + 0.01),
        );
        final keyRect = tester.getRect(key);
        final hintRect = tester.getRect(_caption());
        expect(keyRect.contains(hintRect.topLeft), isTrue);
        expect(keyRect.contains(hintRect.bottomRight), isTrue);

        expect(
          tester.getSemantics(key),
          isSemantics(
            label: 'Morse key',
            value: pressed ? 'pressed' : 'released',
            isButton: true,
          ),
        );
      }
      h.clock.now += 100000;
      await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
      await h.frame();
      expect(
        tester.widget<Text>(_caption()).textSpan!.toPlainText(),
        OnScreenKey.releasedCaption,
      );
      expect(tester.takeException(), isNull);
      semantics.dispose();
    });
  }
}
