/// Widget and property tests for `PartialDisplay` (visual-identity
/// Property 8: Key shapes match the partial).
///
/// The property is checked exhaustively: every Partial_Sequence of `.` and
/// `-` of length 0 to 12 (8,191 codes) in both press states, so no sample or
/// seed is involved. The codes are synthetic, not user input.
///
/// **Validates: Requirements REQ-LOOK-9, REQ-LOOKAMEND-2, REQ-LOOKAMEND-3,
/// REQ-LOOKAMEND-6, REQ-LOOKTEST-8**
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sounder/compose/code_glyphs.dart';
import 'package:sounder/compose/morse_geometry.dart';
import 'package:sounder/ui/morse_shape_painter.dart';
import 'package:sounder/ui/partial_display.dart';
import 'package:sounder/ui/sounder_colors.dart';

/// Every string of `.` and `-` of length 0 to [maxLength], shortest first.
List<String> _allCodes(int maxLength) {
  final codes = <String>[''];
  var previous = <String>[''];
  for (var n = 1; n <= maxLength; n++) {
    previous = [
      for (final prefix in previous) ...['$prefix.', '$prefix-'],
    ];
    codes.addAll(previous);
  }
  return codes;
}

/// Key diameters used in turn: the smallest key, the 320 px narrow key and
/// the wide key (screen_metrics). REQ-LOOKAMEND-5.
const List<double> _diameters = [160, 256, 340];

Future<void> _pump(
  WidgetTester tester, {
  required String code,
  required bool isPressed,
  double diameter = 340,
}) =>
    tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Center(
          child: SizedBox.square(
            dimension: diameter,
            child: PartialDisplay(
              partialSequence: code,
              isPressed: isPressed,
              diameter: diameter,
            ),
          ),
        ),
      ),
    );

Finder get _paintFinder => find.descendant(
      of: find.byType(PartialDisplay),
      matching: find.byWidgetPredicate(
        (w) => w is CustomPaint && w.painter is MorseShapePainter,
      ),
    );

MorseShapePainter _painter(WidgetTester tester) =>
    tester.widget<CustomPaint>(_paintFinder).painter! as MorseShapePainter;

/// The rows read back as `.` and `-`, checking each span's width on the way:
/// 1 unit for a dot (circle), 3 for a dash (pill). REQ-LOOKAMEND-3.
String _symbols(List<List<SymbolSpan>> rows) => rows
    .expand((row) => row)
    .map((span) {
      expect(span.width, span.isDash ? 3 : 1);
      return span.isDash ? '-' : '.';
    })
    .join();

void main() {
  // Feature: visual-identity, Property 8: Key shapes match the partial
  testWidgets(
    'REQ-LOOK-9, REQ-LOOKAMEND-2, REQ-LOOKAMEND-3, REQ-LOOKAMEND-6, '
    'REQ-LOOKTEST-8: for every partial of length 0 to 12 and both press '
    'states, the key draws one dot per . and one dash per - in order, the '
    '.- hint at 40 % when empty, in the press-state colour, with matching '
    'semantics',
    (tester) async {
      final semantics = tester.ensureSemantics();
      final codes = _allCodes(12);
      expect(codes, hasLength(8191));

      var i = 0;
      for (final code in codes) {
        for (final isPressed in const [false, true]) {
          final diameter = _diameters[i++ % _diameters.length];
          final reason = 'code "$code", pressed $isPressed, d $diameter';
          await _pump(
            tester,
            code: code,
            isPressed: isPressed,
            diameter: diameter,
          );

          final empty = code.isEmpty;
          final shown = empty ? PartialDisplay.emptyHint : code;
          final painter = _painter(tester);

          // Shapes: one per symbol, in order, wrapped at 8 units.
          expect(_symbols(painter.rows), shown, reason: reason);
          expect(painter.rows, wrapRows(shown, 8), reason: reason);
          expect(painter.unit, diameter / 12, reason: reason);

          // Colour: Text released, Text-on-ghost-light pressed; the empty
          // hint at 40 % of that colour.
          final base =
              isPressed ? SounderColors.onGhostLight : SounderColors.text;
          expect(
            painter.color,
            empty ? base.withValues(alpha: 0.4) : base,
            reason: reason,
          );

          // Semantics: code as words, or the empty label; no child nodes.
          final node = tester.getSemantics(find.byType(PartialDisplay));
          expect(
            node,
            isSemantics(
              label: empty ? 'Current letter is empty' : 'Current letter',
              value: empty ? '' : codeWords(code),
            ),
            reason: reason,
          );
          expect(node.childrenCount, 0, reason: reason);
        }
      }
      semantics.dispose();
    },
    timeout: const Timeout(Duration(minutes: 5)),
  );

  testWidgets(
    'REQ-LOOKAMEND-2: the empty key shows the .- hint at 40 % and is '
    'announced as "Current letter is empty"',
    (tester) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester, code: '', isPressed: false);

      final painter = _painter(tester);
      expect(_symbols(painter.rows), '.-');
      expect(painter.color, SounderColors.text.withValues(alpha: 0.4));
      expect(painter.color.a, closeTo(0.4, 0.001));
      expect(
        tester.getSemantics(find.byType(PartialDisplay)),
        isSemantics(label: 'Current letter is empty'),
      );
      semantics.dispose();
    },
  );

  testWidgets(
    'REQ-LOOKAMEND-2, REQ-LOOKAMEND-3: a pressed .- is announced as '
    '"dot dash" and drawn as a circle then a pill in Text-on-ghost-light',
    (tester) async {
      final semantics = tester.ensureSemantics();
      await _pump(tester, code: '.-', isPressed: true);

      final painter = _painter(tester);
      expect(painter.rows, [
        [
          const SymbolSpan(x: 0, isDash: false),
          const SymbolSpan(x: 2, isDash: true),
        ],
      ]);
      expect(painter.color, SounderColors.onGhostLight);
      expect(
        tester.getSemantics(find.byType(PartialDisplay)),
        isSemantics(label: 'Current letter', value: 'dot dash'),
      );
      semantics.dispose();
    },
  );

  testWidgets(
    'REQ-LOOK-9, REQ-LOOKAMEND-6: the display holds no Text, and a '
    '12-symbol partial wraps into rows that fit 0.7 by 0.4 of the key',
    (tester) async {
      const diameter = 340.0;
      await _pump(
        tester,
        code: '------------',
        isPressed: false,
        diameter: diameter,
      );

      expect(
        find.descendant(
          of: find.byType(PartialDisplay),
          matching: find.byType(Text),
        ),
        findsNothing,
      );
      final painter = _painter(tester);
      expect(painter.rows.length, greaterThan(1));
      final rect = tester.getRect(_paintFinder);
      expect(rect.width, lessThanOrEqualTo(0.7 * diameter + 0.001));
      expect(rect.height, lessThanOrEqualTo(0.4 * diameter + 0.001));
    },
  );
}
