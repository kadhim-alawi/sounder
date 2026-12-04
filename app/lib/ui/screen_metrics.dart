/// Which Key_Screen arrangement a viewport width gets. REQ-LOOK-5.
enum ScreenLayoutKind {
  /// One column, for widths below [wideBreakpoint]. REQ-LOOK-5.
  narrow,

  /// Two columns, for widths of at least [wideBreakpoint]. REQ-LOOK-5.
  wide,
}

/// Sizes for one viewport width, as returned by [screenLayoutFor].
/// REQ-LOOK-5.
final class ScreenMetrics {
  /// Creates a set of sizes. Use [screenLayoutFor] rather than calling this
  /// directly. REQ-LOOK-5.
  const ScreenMetrics({
    required this.kind,
    required this.pagePadding,
    required this.contentWidth,
    required this.leftColumnWidth,
    required this.columnGap,
    required this.keyDiameter,
    required this.sentenceFontSize,
    required this.guideGhostSize,
  });

  /// Wide (two columns) or narrow (one column). REQ-LOOK-5.
  final ScreenLayoutKind kind;

  /// Padding around the page: 32 wide, 16 narrow. REQ-LOOK-5.
  final double pagePadding;

  /// `min(width, 1280) - 2 * pagePadding`. REQ-LOOK-5.
  final double contentWidth;

  /// 420 wide; equal to [contentWidth] narrow. REQ-LOOK-5.
  final double leftColumnWidth;

  /// Gap between the two columns: 32 wide, 0 narrow. REQ-LOOK-5.
  final double columnGap;

  /// Key_Diameter: 340 wide; `min(340, contentWidth - 32)` narrow.
  /// REQ-LOOK-5.
  final double keyDiameter;

  /// Sentence font size: 52 wide, 36 narrow. REQ-LOOK-5.
  final double sentenceFontSize;

  /// Guide ghost size: 72, or 48 below 480 logical pixels. REQ-LOOK-5.
  final double guideGhostSize;
}

/// Widths at or above this many logical pixels use the wide layout.
/// REQ-LOOK-5.
const double wideBreakpoint = 900;

/// Returns the [ScreenMetrics] for a viewport [width] in logical pixels.
/// Pure. Widths below 320 are treated as 320. REQ-LOOK-5.
ScreenMetrics screenLayoutFor(double width) {
  final w = width < 320 ? 320.0 : width;
  if (w >= wideBreakpoint) {
    final content = (w > 1280 ? 1280.0 : w) - 2 * 32;
    return ScreenMetrics(
      kind: ScreenLayoutKind.wide,
      pagePadding: 32,
      contentWidth: content,
      leftColumnWidth: 420,
      columnGap: 32,
      keyDiameter: 340,
      sentenceFontSize: 52,
      guideGhostSize: 72,
    );
  }
  final content = w - 2 * 16;
  final diameter = content - 32 < 340 ? content - 32 : 340.0;
  return ScreenMetrics(
    kind: ScreenLayoutKind.narrow,
    pagePadding: 16,
    contentWidth: content,
    leftColumnWidth: content,
    columnGap: 0,
    keyDiameter: diameter,
    sentenceFontSize: 36,
    guideGhostSize: w < 480 ? 48 : 72,
  );
}
