/// Morse symbol geometry in abstract units, shared by the shape painters.
///
/// A dot is 1 unit wide, a dash 3 units; symbols of one letter are
/// [symbolGap] (1) unit apart and letters of one word [letterGap] (3) units
/// apart. Input codes contain `.` and `-`; any other character is ignored,
/// as `codeWords` does. Pure Dart, no Flutter. REQ-LOOK-9, REQ-LOOK-17,
/// REQ-COMPOSE-1.
library;

/// One symbol in geometry units: x offset and width (1 for a dot, 3 for a
/// dash). Value equality lets painters compare rows in `shouldRepaint`
/// (REQ-LOOK-25). REQ-LOOK-9, REQ-LOOK-17.
final class SymbolSpan {
  const SymbolSpan({required this.x, required this.isDash});

  /// Left edge in units.
  final int x;

  /// True for a dash, false for a dot.
  final bool isDash;

  /// 3 for a dash, 1 for a dot.
  int get width => isDash ? 3 : 1;

  @override
  bool operator ==(Object other) =>
      other is SymbolSpan && other.x == x && other.isDash == isDash;

  @override
  int get hashCode => Object.hash(x, isDash);

  @override
  String toString() => 'SymbolSpan(x: $x, isDash: $isDash)';
}

/// Units between symbols of one letter. REQ-LOOK-9.
const int symbolGap = 1;

/// Units between letters of one word. REQ-LOOK-17.
const int letterGap = 3;

bool _isSymbol(String s) => s == '.' || s == '-';

/// Lays out the symbols of [code] left to right from [startX], 1 unit apart.
/// The last span ends at `startX + letterWidth(code)`. REQ-LOOK-9.
List<SymbolSpan> layoutLetter(String code, {int startX = 0}) {
  final spans = <SymbolSpan>[];
  var x = startX;
  for (final symbol in code.split('')) {
    if (!_isSymbol(symbol)) continue;
    if (spans.isNotEmpty) x += symbolGap;
    final span = SymbolSpan(x: x, isDash: symbol == '-');
    spans.add(span);
    x += span.width;
  }
  return spans;
}

/// Width of [code] in units: 0 when it has no symbols. REQ-LOOK-9.
int letterWidth(String code) {
  final symbols = code.split('').where(_isSymbol).toList();
  final n = symbols.length;
  final dashes = symbols.where((s) => s == '-').length;
  return n == 0 ? 0 : n + 2 * dashes + (n - 1) * symbolGap;
}

/// Lays out the letters of one word, 3 units apart, skipping codes with no
/// symbols. The extent equals [wordWidth]. REQ-LOOK-17.
List<SymbolSpan> layoutWord(List<String> letterCodes) {
  final spans = <SymbolSpan>[];
  var x = 0;
  for (final code in letterCodes) {
    final width = letterWidth(code);
    if (width == 0) continue;
    if (spans.isNotEmpty) x += letterGap;
    spans.addAll(layoutLetter(code, startX: x));
    x += width;
  }
  return spans;
}

/// Width of one word in units, ignoring codes with no symbols. REQ-LOOK-17.
int wordWidth(List<String> letterCodes) {
  final widths = letterCodes.map(letterWidth).where((w) => w > 0).toList();
  return widths.isEmpty
      ? 0
      : widths.reduce((a, b) => a + b) + (widths.length - 1) * letterGap;
}

/// Splits [code] into rows of at most [maxUnits] units, never splitting a
/// symbol. A symbol wider than [maxUnits] gets a row of its own. Each row
/// starts at x = 0; no row is empty; an empty code gives no rows.
/// Precondition: `maxUnits >= 1`. REQ-LOOK-9.
List<List<SymbolSpan>> wrapRows(String code, int maxUnits) {
  final rows = <List<SymbolSpan>>[];
  var row = <SymbolSpan>[];
  var x = 0;
  for (final symbol in code.split('')) {
    if (!_isSymbol(symbol)) continue;
    final width = symbol == '-' ? 3 : 1;
    final needed = row.isEmpty ? width : x + symbolGap + width;
    if (row.isNotEmpty && needed > maxUnits) {
      rows.add(row);
      row = <SymbolSpan>[];
      x = 0;
    }
    final at = row.isEmpty ? 0 : x + symbolGap;
    row.add(SymbolSpan(x: at, isDash: symbol == '-'));
    x = at + width;
  }
  if (row.isNotEmpty) rows.add(row);
  return rows;
}
