import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:morse_core/morse_core.dart';
import 'package:sounder/speech/fallback_view.dart';
import 'package:sounder/ui/action_bar.dart';
import 'package:sounder/ui/sentence_display.dart';
import 'package:sounder/ui/sounder_colors.dart';

Finder _button(String label) => find.widgetWithText(FilledButton, label);

/// Pumps an [ActionBar] and returns how many times Expand was called.
Future<List<int>> _pumpBar(WidgetTester tester, {required bool enabled}) async {
  final calls = <int>[0];
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: ActionBar(
          onSpeak: () {},
          onUndo: () {},
          onClear: () {},
          onExpand: () => calls[0]++,
          expandEnabled: enabled,
        ),
      ),
    ),
  );
  return calls;
}

/// The resolved background and text colours of the Material inside [label].
(Color?, Color?) _colours(WidgetTester tester, String label) {
  final material = tester.widget<Material>(
    find.descendant(of: _button(label), matching: find.byType(Material)),
  );
  return (material.color, material.textStyle?.color);
}

/// The combined opacity of every [Opacity] above the button labelled
/// [label]; 1.0 when there is none. REQ-DISABLED-1, REQ-DISABLED-3.
double _opacity(WidgetTester tester, String label) => tester
    .widgetList<Opacity>(
      find.ancestor(of: _button(label), matching: find.byType(Opacity)),
    )
    .fold(1.0, (product, o) => product * o.opacity);

/// The Action_Bar labels other than Expand. REQ-DISABLED-3.
const _otherLabels = ['Speak', 'Undo', 'Clear'];

/// The background and text colours of each label in [_otherLabels].
/// REQ-LOOK-12, REQ-LOOKAMEND-8.
const _expectedColours = {
  'Speak': (SounderColors.ghostLight, SounderColors.onGhostLight),
  'Undo': (SounderColors.panel, SounderColors.text),
  'Clear': (SounderColors.panel, SounderColors.text),
};

void main() {
  testWidgets('REQ-TOKENS-4, REQ-LOOK-12: Expand is the button after Speak', (
    tester,
  ) async {
    await _pumpBar(tester, enabled: true);
    final labels = tester
        .widgetList<FilledButton>(find.byType(FilledButton))
        .map((b) => ((b.child! as Text).data))
        .toList();
    expect(labels, ['Speak', 'Expand', 'Undo', 'Clear']);
    final size = tester.getSize(_button('Expand'));
    expect(size.width, greaterThanOrEqualTo(64));
    expect(size.height, greaterThanOrEqualTo(64));
  });

  testWidgets('REQ-TOKENS-4: an enabled Expand calls onExpand once', (
    tester,
  ) async {
    final calls = await _pumpBar(tester, enabled: true);
    await tester.tap(_button('Expand'));
    await tester.pump();
    expect(calls[0], 1);
  });

  testWidgets(
    'REQ-TOKENS-2, REQ-DISABLED-1, REQ-DISABLED-2, REQ-DISABLED-3: a disabled '
    'Expand ignores taps',
    (tester) async {
      final calls = await _pumpBar(tester, enabled: false);
      expect(tester.widget<FilledButton>(_button('Expand')).enabled, isFalse);
      await tester.tap(_button('Expand'));
      await tester.pump();
      expect(calls[0], 0);
      // REQ-DISABLED-1: drawn at opacity 0.5.
      expect(_opacity(tester, 'Expand'), 0.5);
      // REQ-DISABLED-2: exposed as a disabled button labelled Expand.
      final handle = tester.ensureSemantics();
      expect(
        tester.getSemantics(_button('Expand')),
        containsSemantics(
          label: 'Expand',
          isButton: true,
          hasEnabledState: true,
          isEnabled: false,
        ),
      );
      handle.dispose();
      // REQ-DISABLED-3: the contrast exemption covers only the disabled
      // Expand; every other button keeps the shared colours at full opacity.
      for (final label in _otherLabels) {
        expect(_opacity(tester, label), 1.0, reason: label);
        expect(_colours(tester, label), _expectedColours[label], reason: label);
      }
    },
  );

  testWidgets(
    'REQ-GUIDETEST-3, REQ-DISABLED-1, REQ-DISABLED-2: Expand fades and reads '
    'as disabled only while disabled',
    (tester) async {
      final handle = tester.ensureSemantics();
      for (final enabled in [false, true]) {
        await _pumpBar(tester, enabled: enabled);
        expect(_opacity(tester, 'Expand'), enabled ? 1.0 : 0.5);
        expect(
          tester.getSemantics(_button('Expand')),
          containsSemantics(
            label: 'Expand',
            isButton: true,
            hasEnabledState: true,
            isEnabled: enabled,
          ),
        );
      }
      handle.dispose();
    },
  );

  group('REQ-CHOICE-5: FallbackView candidate text', () {
    const sentence = <DecodedItem>[];

    Future<void> pumpView(WidgetTester tester, String? candidate) =>
        tester.pumpWidget(
          MaterialApp(
            home: FallbackView(
              sentence: sentence,
              onClose: () {},
              candidateText: candidate,
            ),
          ),
        );

    testWidgets('REQ-CHOICE-5: candidate text at 36 px replaces the Sentence', (
      tester,
    ) async {
      await pumpView(tester, 'I need water');
      expect(find.byType(SentenceDisplay), findsNothing);
      final text = tester.widget<Text>(find.text('I need water'));
      expect(text.style?.fontSize, 36);
      expect(find.text(FallbackView.notice), findsOneWidget);
      expect(_button('Close'), findsOneWidget);
    });

    testWidgets('REQ-CHOICE-5: no candidate text shows the Sentence', (
      tester,
    ) async {
      await pumpView(tester, null);
      expect(find.byType(SentenceDisplay), findsOneWidget);
    });
  });
}
