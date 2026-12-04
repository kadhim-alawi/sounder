import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:morse_core/morse_core.dart';
import 'package:sounder/compose/code_glyphs.dart';
import 'package:sounder/ui/letters_panel.dart';
import 'package:sounder/ui/morse_shape_painter.dart';

/// `A` to `Z`, built from character codes so the expected list does not
/// depend on the Code_Table. REQ-LETTERS-2.
final List<String> _alphabet = [
  for (var c = 0x41; c <= 0x5A; c++) String.fromCharCode(c),
];

Future<void> _pumpPanel(WidgetTester tester) =>
    tester.pumpWidget(const MaterialApp(home: Scaffold(body: LettersPanel())));

void main() {
  testWidgets(
    'REQ-GUIDETEST-2, REQ-LETTERS-2: the Letters_Panel shows exactly 26 '
    'entries, A to Z in order, each with its Code_Table code as glyphs',
    (tester) async {
      await _pumpPanel(tester);
      final codes = CodeTable().codes;

      final entries = tester
          .widgetList<Text>(
            find.descendant(
              of: find.byType(LettersPanel),
              matching: find.byType(Text),
            ),
          )
          .toList();
      expect(entries, hasLength(26));
      expect(
        [for (final t in entries) t.key],
        [for (final letter in _alphabet) ValueKey('letters-$letter')],
      );

      for (final letter in _alphabet) {
        final text = tester.widget<Text>(
          find.byKey(ValueKey('letters-$letter')),
        );
        expect(text.data, letter);
        expect(
          tester
              .widget<MorseCode>(find.byKey(ValueKey('letters-code-$letter')))
              .code,
          codes[letter],
        );
      }
    },
  );

  testWidgets(
    'REQ-GUIDETEST-2, REQ-LETTERS-4: each Letters_Panel entry has the '
    'semantic label "<letter>: <code words>"',
    (tester) async {
      final semantics = tester.ensureSemantics();
      await _pumpPanel(tester);
      final codes = CodeTable().codes;

      for (final letter in _alphabet) {
        expect(
          tester.getSemantics(find.byKey(ValueKey('letters-$letter'))),
          containsSemantics(label: '$letter: ${codeWords(codes[letter]!)}'),
        );
      }
      // The requirement's own example, written out in full.
      expect(
        tester.getSemantics(find.byKey(const ValueKey('letters-W'))),
        containsSemantics(label: 'W: dot dash dash'),
      );
      semantics.dispose();
    },
  );
}
