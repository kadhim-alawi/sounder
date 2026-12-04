import 'guide_step.dart';

/// One run of a Guide_Line: [text], drawn bold when [bold]. REQ-LOOK-36.
final class GuideLinePart {
  /// A run of [text]; [bold] marks a key action. REQ-LOOK-36.
  const GuideLinePart(this.text, {this.bold = false});

  /// The run's text, a slice of `guideLineText(step)`. REQ-LOOK-36.
  final String text;

  /// Whether the run is a key action shown in bold. REQ-LOOK-36.
  final bool bold;

  @override
  bool operator ==(Object other) =>
      other is GuideLinePart && other.text == text && other.bold == bold;

  @override
  int get hashCode => Object.hash(text, bold);

  /// Omits [text], so no decoded word reaches test output. REQ-GUIDE-8.
  @override
  String toString() => 'GuideLinePart(bold: $bold)';
}

/// The key actions shown in bold for [step], in the order they appear in
/// `guideLineText(step)` (V24). Step 5 has none. REQ-LOOK-36.
List<String> guideBoldPhrases(GuideStep step) => switch (step) {
  GuideHint() => const ['Undo'],
  GuideStepNumber(number: 1) => const [
    'Space',
    'quickly for a dot',
    'hold it for a dash',
  ],
  GuideStepNumber(number: 2) => const ['I W S W P', 'Pause'],
  GuideStepNumber(number: 3) => const ['Expand', 'Down arrow'],
  GuideStepNumber(number: 4) => const ['1', 'click one'],
  GuideStepNumber() => const <String>[],
};

/// `guideLineText(step)` cut into runs, with each [guideBoldPhrases] entry
/// as one bold run and everything else plain (V24). Styling only: joining
/// the runs' texts gives exactly `guideLineText(step)`, so the Guide_Line's
/// plain text and screen-reader label do not change. Each phrase is found
/// with `indexOf` after the end of the previous one; for a Guide_Hint the
/// search starts after `Hmm, that was <word>`, so a word can never be
/// emphasised. A phrase that is not found is skipped. Pure Dart.
/// REQ-LOOK-36, REQ-LOOKAMEND-7.
List<GuideLinePart> guideLineParts(GuideStep step) {
  final text = guideLineText(step);
  var cursor = switch (step) {
    GuideHint(:final word) => 'Hmm, that was $word'.length,
    GuideStepNumber() => 0,
  };
  var plainFrom = 0;
  final parts = <GuideLinePart>[];
  for (final phrase in guideBoldPhrases(step)) {
    final at = text.indexOf(phrase, cursor);
    if (at < 0) continue;
    if (at > plainFrom) parts.add(GuideLinePart(text.substring(plainFrom, at)));
    parts.add(GuideLinePart(phrase, bold: true));
    cursor = at + phrase.length;
    plainFrom = cursor;
  }
  if (plainFrom < text.length) {
    parts.add(GuideLinePart(text.substring(plainFrom)));
  }
  return parts;
}
