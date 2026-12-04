import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sounder/ui/sounder_colors.dart';
import 'package:sounder/ui/sounder_type.dart';

void main() {
  group('REQ-FONT-2, REQ-FONT-3, REQ-FONT-4: SounderType', () {
    test(
      'REQ-FONT-2, REQ-FONT-3: display uses Fraunces with Inter fallback',
      () {
        final style = SounderType.display(
          30,
          FontWeight.w700,
          SounderColors.text,
        );
        expect(style.fontFamily, 'Fraunces');
        expect(style.fontFamilyFallback, ['Inter']);
        expect(style.fontSize, 30);
        expect(style.fontWeight, FontWeight.w700);
        expect(style.color, SounderColors.text);
      },
    );

    test('REQ-FONT-2: body uses Inter', () {
      final style = SounderType.body(18, FontWeight.w400, SounderColors.text);
      expect(style.fontFamily, 'Inter');
      expect(style.fontSize, 18);
      expect(style.fontWeight, FontWeight.w400);
    });

    test('REQ-FONT-4: opsz follows size, clamped per font, and no wght', () {
      double opsz(TextStyle s) =>
          s.fontVariations!.singleWhere((v) => v.axis == 'opsz').value;
      const c = SounderColors.text;
      const w = FontWeight.w600;

      expect(opsz(SounderType.display(4, w, c)), 9);
      expect(opsz(SounderType.display(36, w, c)), 36);
      expect(opsz(SounderType.display(200, w, c)), 144);
      expect(opsz(SounderType.body(10, w, c)), 14);
      expect(opsz(SounderType.body(18, w, c)), 18);
      expect(opsz(SounderType.body(40, w, c)), 32);

      for (final s in [
        SounderType.display(36, w, c),
        SounderType.body(18, w, c),
      ]) {
        expect(s.fontVariations!.where((v) => v.axis == 'wght'), isEmpty);
      }
    });
  });
}
