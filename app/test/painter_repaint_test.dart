// Painter stillness: every CustomPainter of the visual identity returns
// false from shouldRepaint for equal inputs (separately constructed, equal
// values) and true when any single compared input differs.
// Property 14: Stillness. Validates: Requirements REQ-LOOK-25.
import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:morse_core/morse_core.dart';
import 'package:sounder/compose/morse_geometry.dart';
import 'package:sounder/ui/ghost_mark.dart';
import 'package:sounder/ui/morse_shape_painter.dart';
import 'package:sounder/ui/sentence_card.dart';

void main() {
  group('MorseShapePainter', () {
    // Fresh lists on every call, so equality is by value, not identity.
    List<List<SymbolSpan>> rows() => [
      layoutLetter('.-'),
      wrapRows('-..', 7).single,
    ];

    MorseShapePainter painter({
      List<List<SymbolSpan>>? rows_,
      double unit = 8,
      Color color = const Color(0xFF112233),
      double? rowGap,
    }) => MorseShapePainter(
      rows: rows_ ?? rows(),
      unit: unit,
      color: color,
      rowGap: rowGap,
    );

    test('REQ-LOOK-25: equal inputs do not repaint', () {
      expect(painter().shouldRepaint(painter()), isFalse);
      expect(painter(rowGap: 4).shouldRepaint(painter(rowGap: 4)), isFalse);
      // A null gap means one unit, so it equals an explicit gap of `unit`.
      expect(painter(rowGap: 8).shouldRepaint(painter()), isFalse);
      expect(
        painter(rows_: const []).shouldRepaint(painter(rows_: [])),
        isFalse,
      );
    });

    test('REQ-LOOK-25: a different symbol in a row repaints', () {
      final changed = rows()..[0] = layoutLetter('..');
      expect(painter(rows_: changed).shouldRepaint(painter()), isTrue);
    });

    test('REQ-LOOK-25: a different number of rows repaints', () {
      final fewer = rows()..removeLast();
      expect(painter(rows_: fewer).shouldRepaint(painter()), isTrue);
      expect(painter().shouldRepaint(painter(rows_: fewer)), isTrue);
    });

    test('REQ-LOOK-25: a different unit repaints', () {
      expect(painter(unit: 9).shouldRepaint(painter()), isTrue);
    });

    test('REQ-LOOK-25: a different colour repaints', () {
      expect(
        painter(color: const Color(0xFF112234)).shouldRepaint(painter()),
        isTrue,
      );
    });

    test('REQ-LOOK-25: a different row gap repaints', () {
      expect(painter(rowGap: 3).shouldRepaint(painter()), isTrue);
    });
  });

  group('GhostPainter', () {
    test('REQ-LOOK-25: equal moods do not repaint', () {
      for (final mood in GhostMood.values) {
        expect(GhostPainter(mood).shouldRepaint(GhostPainter(mood)), isFalse);
      }
    });

    test('REQ-LOOK-25: a different mood repaints', () {
      expect(
        GhostPainter(GhostMood.happy)
            .shouldRepaint(GhostPainter(GhostMood.neutral)),
        isTrue,
      );
      expect(
        GhostPainter(GhostMood.neutral)
            .shouldRepaint(GhostPainter(GhostMood.happy)),
        isTrue,
      );
    });
  });

  group('WordCodePainter', () {
    // Fresh list on every call: "HI ?" with an unknown letter.
    List<DecodedItem> sentence() => [
      const DecodedItem.letter('H'),
      const DecodedItem.letter('I'),
      const DecodedItem.wordSpace(),
      const DecodedItem.unknownLetter('........'),
    ];

    WordCodePainter painter({
      List<DecodedItem>? sentence_,
      double fontSize = 40,
      TextScaler textScaler = TextScaler.noScaling,
      Color color = const Color(0xFFEEEEEE),
    }) => WordCodePainter(
      sentence: sentence_ ?? sentence(),
      fontSize: fontSize,
      style: TextStyle(fontSize: fontSize, height: 1.9),
      textScaler: textScaler,
      textDirection: TextDirection.ltr,
      color: color,
    );

    test('REQ-LOOK-25: equal inputs do not repaint', () {
      expect(painter().shouldRepaint(painter()), isFalse);
      expect(
        painter(textScaler: const TextScaler.linear(1.5))
            .shouldRepaint(painter(textScaler: const TextScaler.linear(1.5))),
        isFalse,
      );
      expect(
        painter(sentence_: const []).shouldRepaint(painter(sentence_: [])),
        isFalse,
      );
    });

    test('REQ-LOOK-25: a different sentence repaints', () {
      final changed = sentence()..[1] = const DecodedItem.letter('E');
      expect(painter(sentence_: changed).shouldRepaint(painter()), isTrue);
      final longer = sentence()..add(const DecodedItem.letter('A'));
      expect(painter(sentence_: longer).shouldRepaint(painter()), isTrue);
    });

    test('REQ-LOOK-25: a different font size repaints', () {
      expect(painter(fontSize: 41).shouldRepaint(painter()), isTrue);
    });

    test('REQ-LOOK-25: a different text scaler repaints', () {
      expect(
        painter(textScaler: const TextScaler.linear(1.3))
            .shouldRepaint(painter()),
        isTrue,
      );
    });

    test('REQ-LOOK-25: a different colour repaints', () {
      expect(
        painter(color: const Color(0xFFEEEEEF)).shouldRepaint(painter()),
        isTrue,
      );
    });
  });
}
