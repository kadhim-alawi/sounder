import 'dart:ui' show Color;

import 'package:flutter_test/flutter_test.dart';
import 'package:sounder/ui/sounder_colors.dart';

import 'support/contrast.dart';

void main() {
  group('REQ-A11Y-3: WCAG formula sanity', () {
    test('REQ-A11Y-3: white has luminance 1.0 and black 0.0', () {
      expect(relativeLuminance(const Color(0xFFFFFFFF)), closeTo(1.0, 1e-9));
      expect(relativeLuminance(const Color(0xFF000000)), closeTo(0.0, 1e-9));
    });

    test('REQ-A11Y-3: white on black is 21:1', () {
      expect(
        contrastRatio(const Color(0xFFFFFFFF), const Color(0xFF000000)),
        closeTo(21.0, 1e-9),
      );
    });
  });

  test('REQ-LOOK-1: the palette has the 14 specified values', () {
    final expected = <String, (Color, int)>{
      'night': (SounderColors.night, 0xFF14101F),
      'panel': (SounderColors.panel, 0xFF1F1A2E),
      'panelBorder': (SounderColors.panelBorder, 0xFF3A3152),
      'controlOutline': (SounderColors.controlOutline, 0xFF756A99),
      'raised': (SounderColors.raised, 0xFF2A2340),
      'text': (SounderColors.text, 0xFFF4F0FF),
      'mutedText': (SounderColors.mutedText, 0xFFB9B0CF),
      'ghostLight': (SounderColors.ghostLight, 0xFF7CF5C8),
      'onGhostLight': (SounderColors.onGhostLight, 0xFF0E2A21),
      'pumpkin': (SounderColors.pumpkin, 0xFFFF9B54),
      'bubble': (SounderColors.bubble, 0xFFF4F0FF),
      'bubbleText': (SounderColors.bubbleText, 0xFF14101F),
      'bubbleLabel': (SounderColors.bubbleLabel, 0xFF4A3F66),
      'bubbleLink': (SounderColors.bubbleLink, 0xFF3B3155),
    };
    expect(expected, hasLength(14));
    for (final MapEntry(key: name, value: (colour, argb)) in expected.entries) {
      expect(colour.toARGB32(), argb, reason: name);
    }
  });

  // Property 1: Palette contrast. Validates REQ-LOOK-1, REQ-LOOK-2,
  // REQ-LOOK-3, REQ-LOOKAMEND-1, REQ-LOOKAMEND-10, REQ-LOOKTEST-1.
  for (final p in SounderColors.textPairs.where((p) => !p.exempt)) {
    test('REQ-A11Y-3, REQ-LOOK-2: ${p.name} has contrast at least 7:1', () {
      expect(
        contrastRatio(p.foreground, p.background),
        greaterThanOrEqualTo(7.0),
      );
    });
  }

  for (final g in SounderColors.graphicPairs) {
    test('REQ-LOOK-3: ${g.name} has contrast at least 3:1', () {
      expect(
        contrastRatio(g.foreground, g.background),
        greaterThanOrEqualTo(3.0),
      );
    });
  }

  test('REQ-LOOK-2, REQ-LOOKAMEND-10: exactly one pair is exempt and it is the '
      'disabled Expand label', () {
    final exempt = SounderColors.textPairs.where((p) => p.exempt).toList();
    expect(exempt, hasLength(1));
    expect(exempt.single.name, 'Text at 0.5 opacity on Night');
    expect(exempt.single.background, SounderColors.night);
  });

  group('REQ-LOOK-4, REQ-LOOK-2: text under a 5 % glow tint', () {
    final tintedNight = tint(
      SounderColors.night,
      SounderColors.ghostLight,
      0.05,
    );
    final tintedPanel = tint(
      SounderColors.panel,
      SounderColors.ghostLight,
      0.05,
    );

    test('REQ-LOOK-4: the tinted backgrounds are #191B27 and #242536', () {
      expect(tintedNight.toARGB32(), 0xFF191B27);
      expect(tintedPanel.toARGB32(), 0xFF242536);
    });

    final cases = <String, (Color, Color)>{
      'Text on tinted Night': (SounderColors.text, tintedNight),
      'Muted text on tinted Night': (SounderColors.mutedText, tintedNight),
      'Text on tinted Panel': (SounderColors.text, tintedPanel),
      'Muted text on tinted Panel': (SounderColors.mutedText, tintedPanel),
    };
    for (final MapEntry(key: name, value: (fg, bg)) in cases.entries) {
      test('REQ-LOOK-4, REQ-LOOK-2: $name has contrast at least 7:1', () {
        expect(contrastRatio(fg, bg), greaterThanOrEqualTo(7.0));
      });
    }
  });
}
