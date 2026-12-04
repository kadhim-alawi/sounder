// Widget tests for the Action_Bar row and one-line labels (visual-identity
// V19, item 1 of the browser UI fixes). Expand, Undo and Clear share one row
// at widths 1.4 : 1 : 1 at every window width, and every Action_Bar and
// Header label is one `Text` laid out on one line inside its button, with
// no overflow. The first group uses the test font (every glyph one em wide,
// wider than Inter); the second loads the bundled Inter so the label sizes
// match the browser. The harness and mocks come from layout_test.dart;
// nothing is stored, sent or spoken. No pumpAndSettle (REQ-LOOKTEST-9).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sounder/ui/action_bar.dart';

import 'layout_test.dart' show LayoutHarness, pumpLayoutScreen;

/// The widths item 1 names: the narrowest supported width, a laptop and a
/// full HD screen.
const List<double> rowWidths = [320, 1024, 1920];

/// Every Action_Bar and Header label. REQ-LOOK-28.
const List<String> allLabels = [
  'Speak',
  'Expand',
  'Undo',
  'Clear',
  'Guide',
  'Letters',
];

Finder _button(String label) => find.widgetWithText(FilledButton, label);

Finder _labelText(String label) =>
    find.descendant(of: _button(label), matching: find.text(label));

/// Checks that the label [label] is one `Text` with `maxLines: 1` and
/// `softWrap: false`, laid out on one line at its full width (not clipped)
/// and inside its button. Returns the label's font size.
double expectOneLine(WidgetTester tester, String label, double width) {
  final reason = '$label at $width px';
  final text = tester.widget<Text>(_labelText(label));
  expect(text.maxLines, 1, reason: reason);
  expect(text.softWrap, isFalse, reason: reason);

  final paragraph = tester.renderObject<RenderParagraph>(
    find.descendant(of: _labelText(label), matching: find.byType(RichText)),
  );
  expect(paragraph.didExceedMaxLines, isFalse, reason: reason);
  // One line: the same height as the text laid out with no width limit,
  // and the text is no wider than the box it was given (nothing clipped).
  final probe = TextPainter(
    text: paragraph.text,
    textDirection: TextDirection.ltr,
    textScaler: paragraph.textScaler,
  )..layout();
  expect(paragraph.size.height, moreOrLessEquals(probe.height), reason: reason);
  expect(
    probe.width,
    lessThanOrEqualTo(paragraph.size.width + 0.01),
    reason: '$reason: the label is clipped',
  );
  probe.dispose();

  final labelRect = tester.getRect(_labelText(label));
  final buttonRect = tester.getRect(_button(label));
  expect(labelRect.left, greaterThanOrEqualTo(buttonRect.left - 0.01));
  expect(labelRect.right, lessThanOrEqualTo(buttonRect.right + 0.01));
  expect(labelRect.top, greaterThanOrEqualTo(buttonRect.top - 0.01));
  expect(labelRect.bottom, lessThanOrEqualTo(buttonRect.bottom + 0.01));
  return paragraph.text.style!.fontSize!;
}

/// Checks the Expand, Undo and Clear row: one line, in that order, with
/// widths 1.4 : 1 : 1 and 12 px gaps, each at least 64 by 64.
void expectRow(WidgetTester tester, double width) {
  final rects = [
    for (final label in ['Expand', 'Undo', 'Clear'])
      tester.getRect(_button(label)),
  ];
  final reason = 'row at $width px';
  expect(rects.map((r) => r.top).toSet(), hasLength(1), reason: reason);
  expect(rects[0].right, lessThanOrEqualTo(rects[1].left), reason: reason);
  expect(rects[1].right, lessThanOrEqualTo(rects[2].left), reason: reason);
  expect(rects[1].left - rects[0].right, moreOrLessEquals(ActionBar.gap));
  expect(rects[2].left - rects[1].right, moreOrLessEquals(ActionBar.gap));
  expect(
    rects[0].width / rects[1].width,
    moreOrLessEquals(1.4),
    reason: reason,
  );
  expect(rects[2].width, moreOrLessEquals(rects[1].width), reason: reason);
  for (final r in rects) {
    expect(r.width, greaterThanOrEqualTo(64), reason: reason);
    expect(r.height, greaterThanOrEqualTo(64), reason: reason);
    expect(r.right, lessThanOrEqualTo(width + 0.01), reason: reason);
  }
}

/// Keys `E T` so Expand is enabled (Pumpkin style).
Future<void> enableExpand(LayoutHarness h) async {
  await h.keyET();
  expect(h.tester.widget<FilledButton>(_button('Expand')).onPressed, isNotNull);
}

void main() {
  group('test font', () {
    for (final width in rowWidths) {
      for (final enabled in [false, true]) {
        final state = enabled ? 'enabled' : 'disabled';
        testWidgets(
          'REQ-LOOK-12, REQ-LOOK-28, REQ-LOOK-32, REQ-LOOKTEST-15: at $width '
          'px with Expand $state, Expand, Undo and Clear share one row at '
          '1.4 : 1 : 1 and every Action_Bar and Header label is one line '
          'inside its button',
          (tester) async {
            final h = await pumpLayoutScreen(tester, width: width);
            if (enabled) await enableExpand(h);
            expect(tester.takeException(), isNull);
            expectRow(tester, width);
            for (final label in allLabels) {
              expectOneLine(tester, label, width);
            }
          },
        );
      }
    }
  });

  group('bundled Inter', () {
    setUpAll(() async {
      // The bundled font file, unchanged (REQ-FONT-1), so label widths
      // match the browser.
      final bytes = File('assets/fonts/inter/Inter-Variable.ttf')
          .readAsBytesSync();
      final loader = FontLoader('Inter')
        ..addFont(Future.value(ByteData.sublistView(bytes)));
      await loader.load();
    });

    for (final width in rowWidths) {
      testWidgets(
        'REQ-LOOK-28, REQ-LOOK-32, REQ-LOOKTEST-15: with the bundled Inter '
        'at $width px every Action_Bar and Header label is one line inside '
        'its button, and Expand keeps its full 24 px size',
        (tester) async {
          final h = await pumpLayoutScreen(tester, width: width);
          await enableExpand(h);
          expect(tester.takeException(), isNull);
          expectRow(tester, width);
          for (final label in allLabels) {
            final size = expectOneLine(tester, label, width);
            if (label == 'Expand') {
              expect(size, 24, reason: 'Expand scaled down at $width px');
            }
          }
          // Holding Space must not change the row either.
          await tester.sendKeyDownEvent(LogicalKeyboardKey.space);
          await h.frame();
          expectRow(tester, width);
          h.clock.now += 100000;
          await tester.sendKeyUpEvent(LogicalKeyboardKey.space);
          await h.frame();
        },
      );
    }
  });
}
