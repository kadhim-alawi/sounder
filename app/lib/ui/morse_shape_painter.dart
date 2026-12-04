import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/widgets.dart';

import '../compose/morse_geometry.dart';

/// Paints Morse_Shapes from a geometry layout: a dot is a filled circle of
/// diameter [unit], a dash a filled pill `3 × unit` wide and [unit] high.
/// Each row is centred horizontally and the block of rows is centred
/// vertically in the canvas, rows [rowGap] apart (default 1 unit).
/// REQ-LOOK-9, REQ-LOOK-19, REQ-LOOK-23, REQ-LOOKAMEND-6.
///
/// [shouldRepaint] returns false for equal inputs, so nothing repaints while
/// no input arrives. REQ-LOOK-25.
class MorseShapePainter extends CustomPainter {
  MorseShapePainter({
    required this.rows,
    required this.unit,
    required this.color,
    this.rowGap,
  });

  /// Rows of symbols in geometry units, from `wrapRows` or `layoutLetter`.
  final List<List<SymbolSpan>> rows;

  /// Logical pixels per geometry unit (the Dot_Unit).
  final double unit;

  /// Fill colour of every shape; callers pass a `SounderColors` value.
  final Color color;

  /// Pixels between rows; null means one [unit]. REQ-LOOK-9.
  final double? rowGap;

  double get _gap => rowGap ?? unit;

  /// Width in pixels of the widest row.
  static double rowsWidth(List<List<SymbolSpan>> rows, double unit) {
    var maxUnits = 0;
    for (final row in rows) {
      final extent = _rowExtent(row);
      if (extent > maxUnits) maxUnits = extent;
    }
    return maxUnits * unit;
  }

  /// Height in pixels of all rows with [gap] between them.
  static double rowsHeight(
    List<List<SymbolSpan>> rows,
    double unit,
    double gap,
  ) =>
      rows.isEmpty ? 0 : rows.length * unit + (rows.length - 1) * gap;

  static int _rowExtent(List<SymbolSpan> row) =>
      row.isEmpty ? 0 : row.last.x + row.last.width;

  @override
  void paint(Canvas canvas, Size size) {
    if (rows.isEmpty || unit <= 0) return;
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    final radius = Radius.circular(unit / 2);
    var top = (size.height - rowsHeight(rows, unit, _gap)) / 2;
    for (final row in rows) {
      final left = (size.width - _rowExtent(row) * unit) / 2;
      for (final span in row) {
        final x = left + span.x * unit;
        if (span.isDash) {
          canvas.drawRRect(
            RRect.fromLTRBR(x, top, x + 3 * unit, top + unit, radius),
            paint,
          );
        } else {
          canvas.drawCircle(
            Offset(x + unit / 2, top + unit / 2),
            unit / 2,
            paint,
          );
        }
      }
      top += unit + _gap;
    }
  }

  /// True only when the rows, unit, colour or row gap differ. REQ-LOOK-25.
  @override
  bool shouldRepaint(MorseShapePainter oldDelegate) {
    if (oldDelegate.unit != unit ||
        oldDelegate.color != color ||
        oldDelegate._gap != _gap ||
        oldDelegate.rows.length != rows.length) {
      return true;
    }
    for (var i = 0; i < rows.length; i++) {
      if (!listEquals(oldDelegate.rows[i], rows[i])) return true;
    }
    return false;
  }
}

/// Draws a Morse [code] (`.` and `-`) as Morse_Shapes, sized to its rows.
/// With [maxWidth], the code wraps into rows of at most
/// `floor(maxWidth / unit)` units (at least 3, so a dash always fits);
/// otherwise it is one row. Excluded from semantics: the enclosing widget
/// owns the label. REQ-LOOK-9, REQ-LOOK-19, REQ-LOOK-23, REQ-LOOKAMEND-6.
class MorseCode extends StatelessWidget {
  const MorseCode({
    super.key,
    required this.code,
    required this.unit,
    required this.color,
    this.maxWidth,
  });

  /// The code to draw, `.` for a dot and `-` for a dash.
  final String code;

  /// Logical pixels per geometry unit (the Dot_Unit).
  final double unit;

  /// Shape colour, from `SounderColors`.
  final Color color;

  /// Widest the rows may be, in logical pixels; null means one row.
  final double? maxWidth;

  List<List<SymbolSpan>> _rows() {
    if (maxWidth == null) {
      final row = layoutLetter(code);
      return row.isEmpty ? const [] : [row];
    }
    final units = (maxWidth! / unit).floor();
    return wrapRows(code, units < 3 ? 3 : units);
  }

  @override
  Widget build(BuildContext context) {
    final rows = _rows();
    return ExcludeSemantics(
      child: CustomPaint(
        size: Size(
          MorseShapePainter.rowsWidth(rows, unit),
          MorseShapePainter.rowsHeight(rows, unit, unit),
        ),
        painter: MorseShapePainter(rows: rows, unit: unit, color: color),
      ),
    );
  }
}
