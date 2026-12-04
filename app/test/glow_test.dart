import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sounder/speech/speech_service.dart';
import 'package:sounder/ui/candidate_list.dart';
import 'package:sounder/ui/ghost_mark.dart';
import 'package:sounder/ui/key_screen.dart';
import 'package:sounder/ui/sounder_colors.dart';
import 'package:sounder/ui/sounder_glow.dart';

import 'layout_test.dart' show auditedStates, pumpLayoutScreen;
import 'support/expansion_mocks.dart';
import 'support/mock_speech_service.dart';

/// Property 10: Glow clearance (unit part). REQ-LOOK-4, REQ-LOOKTEST-6.
/// The widget part (task 9.9) is [glowClearanceTests], called at the end.
void main() {
  group('REQ-LOOK-4, REQ-LOOKTEST-6: SounderGlow specs', () {
    test('REQ-LOOK-4: the list of all specs holds the five named glows', () {
      expect(SounderGlow.all, [
        SounderGlow.keyReleased,
        SounderGlow.keyPressed,
        SounderGlow.speak,
        SounderGlow.candidate,
        SounderGlow.ghost,
      ]);
      expect(SounderGlow.clearance, 32);
    });

    test(
      'REQ-LOOK-4: tintAt is alpha / 2 at the edge and falls with distance',
      () {
        const g = GlowSpec(0.4, 20);
        expect(g.tintAt(0), closeTo(0.2, 1e-6));
        expect(g.tintAt(10), lessThan(g.tintAt(5)));
        expect(g.tintAt(1000), closeTo(0, 1e-6));
      },
    );

    for (final (i, g) in SounderGlow.all.indexed) {
      final name = 'spec $i (alpha ${g.alpha}, blur ${g.blurRadius})';

      test('REQ-LOOK-4, REQ-LOOKTEST-6: $name has 0 < alpha <= 0.5', () {
        expect(g.alpha, greaterThan(0));
        expect(g.alpha, lessThanOrEqualTo(0.5));
      });

      test('REQ-LOOK-4, REQ-LOOKTEST-6: $name has blurRadius <= 40', () {
        expect(g.blurRadius, lessThanOrEqualTo(40));
      });

      test(
        'REQ-LOOK-4, REQ-LOOKTEST-6: $name has tintAt(clearance) <= 0.05',
        () {
          expect(g.tintAt(SounderGlow.clearance), lessThanOrEqualTo(0.05));
        },
      );

      test(
        'REQ-LOOK-4: $name shadow is Ghost-light at alpha with its blur',
        () {
          final s = g.shadow;
          expect(s.blurRadius, g.blurRadius);
          expect(s.color, SounderColors.ghostLight.withValues(alpha: g.alpha));
        },
      );
    }
  });

  glowClearanceTests();
}

// ---------------------------------------------------------------------------
// Widget part (task 9.9, Property 10)
// ---------------------------------------------------------------------------
//
// A glowing box is a `DecoratedBox` whose `BoxDecoration` has a non-empty
// `boxShadow` (how the key, Speak, the first Candidate and the guide ghost
// apply their `SounderGlow`). A text is exempt from a glowing box when it is
// inside that box, or when it sits on an opaque surface: walking up from the
// paragraph, a `ColoredBox`, background `BoxDecoration` colour or gradient,
// `PhysicalShape`, `PhysicalModel` or `Material` with an opaque fill, other
// than the page background (the Night fill covering the whole Key_Screen).
// Paragraphs that paint nothing (no text, Visibility or Offstage hidden,
// Opacity 0) are skipped. The audited states and the harness come from
// layout_test.dart; the mocks store, send and speak nothing
// (REQ-APPTEST-4). No pumpAndSettle (REQ-LOOKTEST-9).

/// The widths Property 10 names.
const List<double> glowWidths = [320, 1024, 1920];

/// Allowed rounding in logical pixels.
const double _epsilon = 0.01;

/// The global rect of [element]'s render box.
Rect _rectOf(Element element) {
  final box = element.renderObject! as RenderBox;
  return box.localToGlobal(Offset.zero) & box.size;
}

/// The shortest distance between two rects; 0 when they touch or overlap.
double _distance(Rect a, Rect b) {
  final dx = math.max(0.0, math.max(a.left - b.right, b.left - a.right));
  final dy = math.max(0.0, math.max(a.top - b.bottom, b.top - a.bottom));
  return math.sqrt(dx * dx + dy * dy);
}

bool _opaque(Color c) => c.a >= 1.0;

/// Whether [w] is a `DecoratedBox` drawing a glow.
bool _isGlow(Widget w) =>
    w is DecoratedBox &&
    w.decoration is BoxDecoration &&
    ((w.decoration as BoxDecoration).boxShadow?.isNotEmpty ?? false);

/// Whether [w] paints an opaque fill behind its child.
bool _isOpaqueFill(Widget w) {
  if (w is ColoredBox) return _opaque(w.color);
  if (w is DecoratedBox &&
      w.position == DecorationPosition.background &&
      w.decoration is BoxDecoration) {
    final d = w.decoration as BoxDecoration;
    final gradient = d.gradient;
    if (gradient != null) return gradient.colors.every(_opaque);
    return d.color != null && _opaque(d.color!);
  }
  if (w is PhysicalShape) return _opaque(w.color);
  if (w is PhysicalModel) return _opaque(w.color);
  if (w is Material) {
    return w.type != MaterialType.transparency &&
        w.color != null &&
        _opaque(w.color!);
  }
  return false;
}

/// One glowing box on screen.
final class _Glow {
  _Glow(this.element, this.rect, this.shadows);
  final Element element;
  final Rect rect;
  final List<BoxShadow> shadows;
}

/// What a paragraph sits on.
final class _Placement {
  _Placement(this.hidden, this.onOpaque, this.insideGlows);
  final bool hidden;
  final bool onOpaque;
  final Set<Element> insideGlows;
}

/// Walks up from [element] to the Key_Screen. [page] is the rect of the
/// page background, which does not count as an opaque surface.
_Placement _placementOf(Element element, Rect page) {
  var hidden = false;
  var onOpaque = false;
  final inside = <Element>{};
  element.visitAncestorElements((ancestor) {
    final w = ancestor.widget;
    if (w is KeyScreen) return false;
    if ((w is Visibility && !w.visible) ||
        (w is Offstage && w.offstage) ||
        (w is Opacity && w.opacity == 0)) {
      hidden = true;
      return false;
    }
    if (_isGlow(w)) inside.add(ancestor);
    if (!onOpaque && _isOpaqueFill(w)) {
      final r = _rectOf(ancestor);
      final isPage =
          (r.left - page.left).abs() < _epsilon &&
          (r.top - page.top).abs() < _epsilon &&
          (r.width - page.width).abs() < _epsilon &&
          (r.height - page.height).abs() < _epsilon;
      if (!isPage) onOpaque = true;
    }
    return true;
  });
  return _Placement(hidden, onOpaque, inside);
}

/// Property 10 (widget part) for the current frame. Returns the glowing
/// boxes found and a description of every text too close to one.
(List<_Glow>, List<String>) auditGlowClearance(WidgetTester tester) {
  final screen = find.byType(KeyScreen);
  final page = tester.getRect(
    find.descendant(of: screen, matching: find.byType(Material)).first,
  );

  final glows = <_Glow>[
    for (final e
        in find
            .descendant(of: screen, matching: find.byWidgetPredicate(_isGlow))
            .evaluate())
      _Glow(
        e,
        _rectOf(e),
        ((e.widget as DecoratedBox).decoration as BoxDecoration).boxShadow!,
      ),
  ];

  final problems = <String>[];
  for (final element
      in find
          .descendant(of: screen, matching: find.byType(RichText))
          .evaluate()) {
    final render = element.renderObject;
    if (render is! RenderParagraph) continue;
    final text = render.text.toPlainText();
    if (text.trim().isEmpty) continue;
    final placement = _placementOf(element, page);
    if (placement.hidden || placement.onOpaque) continue;
    final rect = _rectOf(element);
    for (final glow in glows) {
      if (placement.insideGlows.contains(glow.element)) continue;
      final d = _distance(rect, glow.rect);
      if (d < SounderGlow.clearance - _epsilon) {
        problems.add(
          '"$text" at $rect is ${d.toStringAsFixed(2)} px from the glowing '
          'box at ${glow.rect} (blur ${glow.shadows.first.blurRadius}), '
          'less than ${SounderGlow.clearance}',
        );
      }
    }
  }
  return (glows, problems);
}

/// Whether [glows] holds a box drawing exactly [spec].
bool _hasGlow(List<_Glow> glows, GlowSpec spec) =>
    glows.any((g) => g.shadows.length == 1 && g.shadows.single == spec.shadow);

/// The number of glowing boxes drawing [spec] inside widgets of type [T].
int _glowsIn<T extends Widget>(WidgetTester tester, GlowSpec spec) => find
    .descendant(
      of: find.byType(T),
      matching: find.byWidgetPredicate(
        (w) =>
            _isGlow(w) &&
            listEquals(
              ((w as DecoratedBox).decoration as BoxDecoration).boxShadow,
              [spec.shadow],
            ),
      ),
    )
    .evaluate()
    .length;

/// Property 10: Glow clearance (widget part). REQ-LOOK-4, REQ-LOOKTEST-8.
void glowClearanceTests() {
  // The Fallback_View covers the whole screen, glows included, so its
  // states are left out.
  final states = auditedStates.where((s) => !s.speechFails);
  for (final width in glowWidths) {
    for (final audited in states) {
      testWidgets(
        'REQ-LOOK-4, REQ-LOOKTEST-8: at $width px in the ${audited.name} '
        'state no text off an opaque surface lies within '
        'SounderGlow.clearance of a glowing box',
        (tester) async {
          final h = await pumpLayoutScreen(
            tester,
            width: width,
            guideSeen: !audited.guide,
            store: MockNoticeStore(accepted: audited.noticeAccepted),
            speech: MockSpeechService(result: SpeechResult.completed),
          );
          await audited.reach(h);

          final (glows, problems) = auditGlowClearance(tester);

          // The glows this state shows are all found.
          expect(
            _hasGlow(
              glows,
              h.state.isPressed
                  ? SounderGlow.keyPressed
                  : SounderGlow.keyReleased,
            ),
            isTrue,
            reason: 'key glow',
          );
          expect(_hasGlow(glows, SounderGlow.speak), isTrue, reason: 'Speak');
          // The ghost and candidate specs draw the same shadow, so these
          // two are told apart by their widget.
          expect(
            _glowsIn<GhostMark>(tester, SounderGlow.ghost),
            audited.guide ? 1 : 0,
            reason: 'guide ghost glow',
          );
          expect(
            _glowsIn<CandidateList>(tester, SounderGlow.candidate),
            h.state.candidates.isEmpty ? 0 : 1,
            reason: 'first Candidate glow',
          );

          expect(
            problems,
            isEmpty,
            reason:
                'text within the glow clearance at $width px in the '
                '${audited.name} state',
          );

          await audited.cleanUp?.call(h);
        },
      );
    }
  }
}
