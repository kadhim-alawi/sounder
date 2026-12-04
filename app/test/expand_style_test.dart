// Tests for the enabled Expand look (visual-identity V25, item 7 of the
// browser UI fixes) and the derived Ghost_Tint colour: Pumpkin fill, Night
// label at 7:1 or more, a soft orange glow; the disabled Expand unchanged.
// No pumpAndSettle (REQ-LOOKTEST-9).
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sounder/ui/action_bar.dart';
import 'package:sounder/ui/sounder_colors.dart';
import 'package:sounder/ui/sounder_glow.dart';

import 'support/contrast.dart';

Finder _expand() => find.widgetWithText(FilledButton, 'Expand');

Future<void> _pumpBar(WidgetTester tester, {required bool enabled}) =>
    tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ActionBar(
            onSpeak: () {},
            onUndo: () {},
            onClear: () {},
            onExpand: () {},
            expandEnabled: enabled,
          ),
        ),
      ),
    );

/// The glow boxes around the Expand button.
List<BoxShadow> _expandGlows(WidgetTester tester) => [
  for (final box in tester.widgetList<DecoratedBox>(
    find.ancestor(of: _expand(), matching: find.byType(DecoratedBox)),
  ))
    ...?(box.decoration as BoxDecoration).boxShadow,
];

double _opacity(WidgetTester tester) => tester
    .widgetList<Opacity>(
      find.ancestor(of: _expand(), matching: find.byType(Opacity)),
    )
    .fold(1.0, (product, o) => product * o.opacity);

void main() {
  test('REQ-LOOK-2, REQ-LOOK-38, REQ-LOOKTEST-15: Night (#14101F) on Pumpkin '
      '(#FF9B54) is registered and at least 7:1', () {
    expect(SounderColors.night.toARGB32(), 0xFF14101F);
    expect(SounderColors.pumpkin.toARGB32(), 0xFFFF9B54);
    final pair = SounderColors.textPairs.singleWhere(
      (p) => p.name == 'Night on Pumpkin',
    );
    expect(pair.foreground, SounderColors.night);
    expect(pair.background, SounderColors.pumpkin);
    expect(pair.exempt, isFalse);
    expect(
      contrastRatio(SounderColors.night, SounderColors.pumpkin),
      greaterThanOrEqualTo(7),
    );
  });

  test('REQ-LOOK-1, REQ-LOOK-35, REQ-LOOK-40: Ghost_Tint is Ghost-light at '
      '18 % over Night, and Text and Ghost-light on it are registered', () {
    expect(
      SounderColors.ghostTint.toARGB32(),
      tint(SounderColors.night, SounderColors.ghostLight, 0.18).toARGB32(),
    );
    expect(SounderColors.ghostTint.toARGB32(), 0xFF27393D);
    expect(
      SounderColors.textPairs.any(
        (p) =>
            p.foreground == SounderColors.text &&
            p.background == SounderColors.ghostTint,
      ),
      isTrue,
    );
    expect(
      SounderColors.graphicPairs.any(
        (p) =>
            p.foreground == SounderColors.ghostLight &&
            p.background == SounderColors.ghostTint,
      ),
      isTrue,
    );
  });

  test('REQ-LOOK-4, REQ-LOOK-38, REQ-LOOKTEST-15: the Expand glow is a soft '
      'Pumpkin glow within the glow limits', () {
    const g = SounderGlow.expand;
    expect(g.color, SounderColors.pumpkin);
    expect(g.alpha, greaterThan(0));
    expect(g.alpha, lessThanOrEqualTo(0.5));
    expect(g.blurRadius, lessThanOrEqualTo(40));
    expect(g.tintAt(SounderGlow.clearance), lessThanOrEqualTo(0.05));
    expect(g.shadow.color, SounderColors.pumpkin.withValues(alpha: g.alpha));
    expect(SounderGlow.all, isNot(contains(g)));
  });

  testWidgets(
    'REQ-LOOK-38, REQ-TOKENS-4, REQ-LOOKTEST-15: an enabled Expand has the '
    'Pumpkin fill, a Night label, no border and the orange glow, at full '
    'opacity',
    (tester) async {
      await _pumpBar(tester, enabled: true);
      final material = tester.widget<Material>(
        find.descendant(of: _expand(), matching: find.byType(Material)),
      );
      expect(material.color, SounderColors.pumpkin);
      expect(material.textStyle!.color, SounderColors.night);
      expect((material.shape! as OutlinedBorder).side, BorderSide.none);
      expect(_expandGlows(tester), [SounderGlow.expand.shadow]);
      expect(_opacity(tester), 1.0);
    },
  );

  testWidgets(
    'REQ-LOOKAMEND-10, REQ-DISABLED-1, REQ-DISABLED-3, REQ-LOOKTEST-15: a '
    'disabled Expand stays as it was: transparent, 2 px Text border, Text '
    'label, opacity 0.5 and no glow',
    (tester) async {
      await _pumpBar(tester, enabled: false);
      final material = tester.widget<Material>(
        find.descendant(of: _expand(), matching: find.byType(Material)),
      );
      expect(material.color, Colors.transparent);
      expect(material.textStyle!.color, SounderColors.text);
      final side = (material.shape! as OutlinedBorder).side;
      expect(side.color, SounderColors.text);
      expect(side.width, 2);
      expect(_expandGlows(tester), isEmpty);
      expect(_opacity(tester), 0.5);
    },
  );
}
