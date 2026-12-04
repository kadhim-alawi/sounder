import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../compose/guide_step.dart';
import 'sounder_colors.dart';
import 'sounder_glow.dart';

/// The Ghost_Mood: the face the Ghost_Mark shows. REQ-LOOK-20.
enum GhostMood {
  /// Oval eyes. Steps 1 to 3 and every Guide_Hint. REQ-LOOK-20.
  neutral,

  /// Arc eyes. Steps 4 and 5. REQ-LOOK-20.
  happy,
}

/// Neutral for steps 1 to 3 and every Guide_Hint; happy for steps 4 and 5.
/// Pure Dart. REQ-LOOK-20.
GhostMood ghostMoodFor(GuideStep step) => switch (step) {
  GuideStepNumber(number: 4) || GuideStepNumber(number: 5) => GhostMood.happy,
  _ => GhostMood.neutral,
};

/// The friendly ghost: a square [size] by [size] mark drawn by
/// [GhostPainter], with an optional [SounderGlow.ghost] glow behind it
/// ([glow], used in the guide only). Excluded from semantics: it is
/// decoration. No SVG asset and no package (V9). REQ-LOOK-20, REQ-LOOK-21,
/// REQ-LOOK-25.
class GhostMark extends StatelessWidget {
  /// A ghost of [size] logical pixels showing [mood]. REQ-LOOK-21.
  const GhostMark({
    super.key,
    required this.size,
    required this.mood,
    this.glow = false,
  });

  /// Side of the square mark in logical pixels: 34 header, 72 or 48 guide.
  final double size;

  /// The face to draw. REQ-LOOK-20.
  final GhostMood mood;

  /// Whether a soft Ghost-light glow sits behind the mark (guide only).
  /// REQ-LOOK-4.
  final bool glow;

  @override
  Widget build(BuildContext context) {
    Widget mark = CustomPaint(
      size: Size.square(size),
      painter: GhostPainter(mood),
    );
    if (glow) {
      mark = DecoratedBox(
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          boxShadow: [SounderGlow.ghost.shadow],
        ),
        child: mark,
      );
    }
    return ExcludeSemantics(child: mark);
  }
}

/// Paints the ghost in a 100 by 100 box scaled to the canvas: a Text body
/// (semicircle head of radius 38 at (50, 42), straight sides to y 84, a hem
/// of three equal downward scallops from x 12 to x 88), Night eyes (ovals
/// 9 by 13 when neutral, upward arcs of stroke 4 when happy) at (37, 42)
/// and (63, 42), a Night smile from (42, 58) to (58, 58) dipping to y 64
/// (stroke 3.5) and Pumpkin cheeks of radius 5 at (29, 55) and (71, 55).
/// No other colours. REQ-LOOK-21.
///
/// [shouldRepaint] is true only when the mood differs. REQ-LOOK-25.
class GhostPainter extends CustomPainter {
  /// A painter for [mood]. REQ-LOOK-21.
  GhostPainter(this.mood);

  /// The face to draw. REQ-LOOK-20.
  final GhostMood mood;

  static const double _left = 12;
  static const double _right = 88;
  static const double _headY = 42;
  static const double _headRadius = 38;
  static const double _hemY = 84;
  static const int _scallops = 3;
  static const List<Offset> _eyes = [Offset(37, 42), Offset(63, 42)];
  static const List<Offset> _cheeks = [Offset(29, 55), Offset(71, 55)];

  /// The body outline in the 100 by 100 box. REQ-LOOK-21.
  static Path bodyPath() {
    final path = Path()..moveTo(_left, _headY);
    path.arcTo(
      Rect.fromCircle(center: const Offset(50, _headY), radius: _headRadius),
      math.pi,
      math.pi,
      false,
    );
    path.lineTo(_right, _hemY);
    const width = (_right - _left) / _scallops;
    for (var i = 1; i <= _scallops; i++) {
      path.arcToPoint(
        Offset(_right - i * width, _hemY),
        radius: const Radius.circular(width / 2),
        clockwise: true,
      );
    }
    path.close();
    return path;
  }

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    canvas.save();
    canvas.scale(size.width / 100, size.height / 100);

    canvas.drawPath(
      bodyPath(),
      Paint()
        ..color = SounderColors.text
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );

    final nightFill = Paint()
      ..color = SounderColors.night
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    Paint nightStroke(double width) => Paint()
      ..color = SounderColors.night
      ..style = PaintingStyle.stroke
      ..strokeWidth = width
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;

    for (final eye in _eyes) {
      switch (mood) {
        case GhostMood.neutral:
          canvas.drawOval(
            Rect.fromCenter(center: eye, width: 9, height: 13),
            nightFill,
          );
        case GhostMood.happy:
          // Upper half of a circle: an upward curve over the eye centre.
          canvas.drawArc(
            Rect.fromCenter(center: eye.translate(0, 3), width: 10, height: 10),
            math.pi,
            math.pi,
            false,
            nightStroke(4),
          );
      }
    }

    // Quadratic curve whose midpoint is at y 64 (control point y 70).
    final smile = Path()
      ..moveTo(42, 58)
      ..quadraticBezierTo(50, 70, 58, 58);
    canvas.drawPath(smile, nightStroke(3.5));

    final cheek = Paint()
      ..color = SounderColors.pumpkin
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    for (final c in _cheeks) {
      canvas.drawCircle(c, 5, cheek);
    }

    canvas.restore();
  }

  /// True only when the mood differs. REQ-LOOK-25.
  @override
  bool shouldRepaint(GhostPainter oldDelegate) => oldDelegate.mood != mood;
}
