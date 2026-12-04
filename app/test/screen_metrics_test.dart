/// Tests for `screenLayoutFor` in `lib/ui/screen_metrics.dart`, one
/// `property(...)` per correctness property in the visual-identity design.
/// Each uses a single `forAll` with `maxExamples: 200` and the fixed seed
/// `(900 + N) * 1000 + 3` for Property N (REQ-LOOKTEST-2).
library;

import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:kiri_check/kiri_check.dart';
import 'package:sounder/ui/screen_metrics.dart';

/// Records the counterexample and seed so a failure can be reproduced
/// (REQ-LOOKTEST-2).
void Function(Object?) report(int seed) =>
    (x) => printOnFailure('Falsifying example: $x, seed: $seed');

/// Viewport widths from 320 to 1920 in steps of 0.01 logical pixels, so
/// fractional widths just below the breakpoint (such as 899.99) are covered
/// (REQ-LOOK-5).
Arbitrary<double> viewportWidth() =>
    integer(min: 32000, max: 192000).map((hundredths) => hundredths / 100);

/// Checks every REQ-LOOK-5 field of [m] for viewport [width].
void expectLook5Fields(ScreenMetrics m, double width) {
  if (width >= 900) {
    expect(m.kind, ScreenLayoutKind.wide, reason: 'kind at $width');
    expect(m.pagePadding, 32);
    expect(m.contentWidth, math.min(width, 1280) - 64);
    expect(m.leftColumnWidth, 420);
    expect(m.columnGap, 32);
    expect(m.keyDiameter, 340);
    expect(m.sentenceFontSize, 52);
    expect(m.guideGhostSize, 72);
  } else {
    final w = math.max(width, 320.0);
    final content = w - 32;
    expect(m.kind, ScreenLayoutKind.narrow, reason: 'kind at $width');
    expect(m.pagePadding, 16);
    expect(m.contentWidth, content);
    expect(m.leftColumnWidth, content);
    expect(m.columnGap, 0);
    expect(m.keyDiameter, math.min(340.0, content - 32));
    expect(m.sentenceFontSize, 36);
    expect(m.guideGhostSize, w < 480 ? 48 : 72);
  }
}

void main() {
  // Feature: visual-identity, Property 3: Layout switch (function part)
  property('REQ-LOOK-5, REQ-LOOKTEST-2: for all widths 320 to 1920 the '
      'layout is wide exactly when the width is at least 900, with the '
      'REQ-LOOK-5 sizes', () {
    forAll(
      viewportWidth(),
      (width) {
        final m = screenLayoutFor(width);
        expect(m.kind == ScreenLayoutKind.wide, width >= 900);
        expectLook5Fields(m, width);
        // Pure: the same width gives the same sizes.
        final again = screenLayoutFor(width);
        expect(again.kind, m.kind);
        expect(again.contentWidth, m.contentWidth);
        expect(again.keyDiameter, m.keyDiameter);
      },
      maxExamples: 200,
      seed: 903003,
      onFalsify: report(903003),
    );
  });

  group('REQ-LOOK-5, REQ-LOOKTEST-2: explicit widths', () {
    test('REQ-LOOK-5, REQ-LOOKTEST-2: 899 is narrow', () {
      final m = screenLayoutFor(899);
      expect(m.kind, ScreenLayoutKind.narrow);
      expectLook5Fields(m, 899);
      expect(m.contentWidth, 867);
      expect(m.keyDiameter, 340);
      expect(m.guideGhostSize, 72);
    });

    test('REQ-LOOK-5, REQ-LOOKTEST-2: 900 is wide', () {
      final m = screenLayoutFor(900);
      expect(m.kind, ScreenLayoutKind.wide);
      expectLook5Fields(m, 900);
      expect(m.contentWidth, 836);
    });

    test('REQ-LOOK-5, REQ-LOOKTEST-2: content width is capped at 1280', () {
      expect(screenLayoutFor(1920).contentWidth, 1216);
      expect(screenLayoutFor(1280).contentWidth, 1216);
    });

    test('REQ-LOOK-5, REQ-LOOKTEST-2: the guide ghost is 48 below 480', () {
      expect(screenLayoutFor(479).guideGhostSize, 48);
      expect(screenLayoutFor(480).guideGhostSize, 72);
    });

    test('REQ-LOOK-5, REQ-LOOKTEST-2: widths below 320 are treated as 320', () {
      for (final width in [0.0, 100.0, 319.99]) {
        final m = screenLayoutFor(width);
        final at320 = screenLayoutFor(320);
        expect(m.kind, ScreenLayoutKind.narrow, reason: '$width');
        expect(m.contentWidth, at320.contentWidth, reason: '$width');
        expect(m.keyDiameter, at320.keyDiameter, reason: '$width');
        expect(m.guideGhostSize, at320.guideGhostSize, reason: '$width');
      }
      expect(screenLayoutFor(320).contentWidth, 288);
    });
  });

  // Feature: visual-identity, Property 4: Key size
  // **Validates: Requirements REQ-LOOK-5, REQ-LOOKAMEND-5, REQ-LOOKTEST-2**
  property('REQ-LOOK-5, REQ-LOOKAMEND-5, REQ-LOOKTEST-2: for all widths 320 '
      'to 1920 the Key_Diameter is 340 when wide, at most content width - 32 '
      'when narrow, and always from 160 to 340', () {
    forAll(
      viewportWidth(),
      (width) {
        final m = screenLayoutFor(width);
        if (m.kind == ScreenLayoutKind.wide) {
          expect(m.keyDiameter, 340, reason: 'wide key at $width');
        } else {
          expect(
            m.keyDiameter,
            lessThanOrEqualTo(m.contentWidth - 32),
            reason: 'narrow key at $width',
          );
        }
        expect(
          m.keyDiameter,
          inInclusiveRange(160, 340),
          reason: 'key range at $width',
        );
      },
      maxExamples: 200,
      seed: 904003,
      onFalsify: report(904003),
    );
  });

  test('REQ-LOOK-5, REQ-LOOKAMEND-5, REQ-LOOKTEST-2: the Key_Diameter is 256 '
      'at width 320', () {
    expect(screenLayoutFor(320).keyDiameter, 256);
  });
}
