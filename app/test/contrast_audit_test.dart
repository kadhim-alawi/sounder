// Contrast audit of the rendered Key_Screen (visual-identity task 9.8,
// Property 2: Used pairs are registered). For every RenderParagraph drawn in
// each audited state at 1024 and 320 px, the pair (text colour, nearest
// opaque background) must be an entry of SounderColors.textPairs. The
// background is the first opaque colour found walking up from the
// paragraph: a ColoredBox, a background BoxDecoration colour (every stop of
// a gradient, so text on the released key is checked against Raised and
// Panel), a PhysicalShape or PhysicalModel colour (what Material paints) or
// an opaque Material colour. A paragraph under an Opacity below 1 must be
// the single exempt pair (the disabled Expand label, REQ-DISABLED-3).
// Paragraphs that paint nothing (hidden by Visibility or Offstage, under
// Opacity 0, or with no text) are skipped.
//
// The audited states, the harness and the mocks come from layout_test.dart
// (task 9.5) so both tests cover the same states; nothing is stored, sent
// or spoken (REQ-APPTEST-4). No pumpAndSettle (REQ-LOOKTEST-9).
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sounder/speech/speech_service.dart';
import 'package:sounder/ui/sounder_colors.dart';

import 'layout_test.dart' show LayoutHarness, auditedStates, pumpLayoutScreen;
import 'support/expansion_mocks.dart';
import 'support/mock_speech_service.dart';

/// The widths Property 2 names: a laptop (Wide_Layout) and the narrowest
/// supported width (Narrow_Layout).
const List<double> auditWidths = [1024, 320];

/// What lies behind one paragraph.
final class _Backdrop {
  const _Backdrop(this.colors, this.opacity, {this.hidden = false});

  /// The opaque colour or colours (gradient stops) behind the text; empty
  /// when none was found.
  final List<Color> colors;

  /// The product of every Opacity between the paragraph and [colors].
  final double opacity;

  /// Whether the paragraph paints nothing.
  final bool hidden;
}

bool _opaque(Color c) => c.a >= 1.0;

/// Walks up from [element] to the nearest opaque background.
_Backdrop _backdropOf(Element element) {
  var opacity = 1.0;
  var hidden = false;
  List<Color>? found;
  element.visitAncestorElements((ancestor) {
    final w = ancestor.widget;
    if (w is Visibility && !w.visible) {
      hidden = true;
      return false;
    }
    if (w is Offstage && w.offstage) {
      hidden = true;
      return false;
    }
    if (w is Opacity) {
      if (w.opacity == 0) {
        hidden = true;
        return false;
      }
      opacity *= w.opacity;
      return true;
    }
    if (w is ColoredBox && _opaque(w.color)) {
      found = [w.color];
      return false;
    }
    if (w is DecoratedBox &&
        w.position == DecorationPosition.background &&
        w.decoration is BoxDecoration) {
      final d = w.decoration as BoxDecoration;
      final gradient = d.gradient;
      if (gradient != null && gradient.colors.every(_opaque)) {
        found = List.of(gradient.colors);
        return false;
      }
      if (d.color != null && _opaque(d.color!)) {
        found = [d.color!];
        return false;
      }
      return true;
    }
    if (w is PhysicalShape && _opaque(w.color)) {
      found = [w.color];
      return false;
    }
    if (w is PhysicalModel && _opaque(w.color)) {
      found = [w.color];
      return false;
    }
    if (w is Material &&
        w.type != MaterialType.transparency &&
        w.color != null &&
        _opaque(w.color!)) {
      found = [w.color!];
      return false;
    }
    return true;
  });
  return _Backdrop(found ?? const [], opacity, hidden: hidden);
}

/// The colour of every non-empty run of text in [span], with inherited
/// styles applied.
void _textColors(InlineSpan span, Color? inherited, Set<Color> out) {
  if (span is! TextSpan) return;
  final color = span.style?.color ?? inherited;
  if ((span.text ?? '').trim().isNotEmpty && color != null) out.add(color);
  for (final child in span.children ?? const <InlineSpan>[]) {
    _textColors(child, color, out);
  }
}

String _hex(Color c) =>
    '#${c.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase()}';

bool _sameColor(Color a, Color b) => a.toARGB32() == b.toARGB32();

/// [fg] at [opacity] composited over the opaque [bg], as the screen shows it.
Color _composite(Color fg, double opacity, Color bg) =>
    Color.alphaBlend(fg.withValues(alpha: fg.a * opacity), bg);

/// Whether two opaque colours differ by at most 1 in every 8-bit channel.
bool _near(Color a, Color b) {
  int ch(double v) => (v * 255).round();
  return (ch(a.r) - ch(b.r)).abs() <= 1 &&
      (ch(a.g) - ch(b.g)).abs() <= 1 &&
      (ch(a.b) - ch(b.b)).abs() <= 1;
}

/// Property 2 for the current frame. Returns the number of paragraphs
/// audited and a description of every unregistered pair.
(int, List<String>) auditTextPairs(WidgetTester tester) {
  final registered = SounderColors.textPairs.where((p) => !p.exempt).toList();
  final exempt = SounderColors.textPairs.singleWhere((p) => p.exempt);
  final problems = <String>[];
  var audited = 0;

  for (final element in tester.allElements) {
    final render = element.renderObject;
    if (element is! RenderObjectElement || render is! RenderParagraph) {
      continue;
    }
    final text = render.text.toPlainText();
    if (text.trim().isEmpty) continue;
    final backdrop = _backdropOf(element);
    if (backdrop.hidden) continue;
    audited++;

    final where = '"$text"';
    if (backdrop.colors.isEmpty) {
      problems.add('$where has no opaque background');
      continue;
    }
    final colors = <Color>{};
    _textColors(render.text, null, colors);
    if (colors.isEmpty) {
      problems.add('$where has no text colour');
      continue;
    }

    for (final fg in colors) {
      for (final bg in backdrop.colors) {
        if (backdrop.opacity < 1) {
          final seen = _composite(fg, backdrop.opacity, bg);
          final ok =
              _sameColor(bg, exempt.background) &&
              _near(seen, exempt.foreground);
          if (!ok) {
            problems.add(
              '$where: ${_hex(fg)} at opacity ${backdrop.opacity} on '
              '${_hex(bg)} (seen as ${_hex(seen)}) is not the exempt pair '
              '"${exempt.name}"',
            );
          }
        } else {
          final ok = registered.any(
            (p) => _sameColor(p.foreground, fg) && _sameColor(p.background, bg),
          );
          if (!ok) {
            problems.add(
              '$where: ${_hex(fg)} on ${_hex(bg)} is not in textPairs',
            );
          }
        }
      }
    }
  }
  return (audited, problems);
}

void main() {
  for (final width in auditWidths) {
    for (final audited in auditedStates) {
      testWidgets(
        'REQ-LOOK-2, REQ-LOOKTEST-8: at $width px in the ${audited.name} '
        'state every rendered text pair (text colour, nearest opaque '
        'background) is registered in SounderColors.textPairs',
        (tester) async {
          final LayoutHarness h = await pumpLayoutScreen(
            tester,
            width: width,
            guideSeen: !audited.guide,
            store: MockNoticeStore(accepted: audited.noticeAccepted),
            speech: MockSpeechService(
              result: audited.speechFails
                  ? SpeechResult.failed
                  : SpeechResult.completed,
            ),
          );
          await audited.reach(h);

          final (count, problems) = auditTextPairs(tester);
          expect(count, greaterThan(0), reason: 'no paragraph was audited');
          expect(
            problems,
            isEmpty,
            reason:
                'unregistered text pairs at $width px in the '
                '${audited.name} state',
          );

          await audited.cleanUp?.call(h);
        },
      );
    }
  }
}
