import 'package:morse_core/morse_core.dart';

import 'sentence_text.dart';

/// The Guide_Target letters, in order. REQ-GUIDE-8, REQ-GUIDE-11.
const List<String> guideTarget = ['I', 'W', 'S', 'W', 'P'];

/// The words of [sentence]: maximal runs of non-Word_Space items, so
/// leading, trailing and repeated Word_Spaces make no empty word (E16).
/// Each word is shown as in the Sentence: a Letter_Item is its character
/// and an Unknown_Letter_Item is the [placeholder] (G2). Pure Dart.
/// REQ-GUIDE-8, REQ-GUIDE-9.
List<String> guideWords(List<DecodedItem> sentence) {
  final words = <String>[];
  final word = StringBuffer();
  var inWord = false;
  for (final item in sentence) {
    switch (item.kind) {
      case DecodedItemKind.wordSpace:
        if (inWord) {
          words.add(word.toString());
          word.clear();
          inWord = false;
        }
      case DecodedItemKind.unknownLetter:
        inWord = true;
        word.write(placeholder);
      case DecodedItemKind.letter:
        inWord = true;
        word.write(item.character!);
    }
  }
  if (inWord) {
    words.add(word.toString());
  }
  return words;
}

/// The Matched_Count: the number of leading [words] that each equal the
/// [guideTarget] letter at the same position, from 0 to 5. A word beyond
/// the fifth never counts (G2). REQ-GUIDE-11, REQ-GUIDE-8.
int matchedCount(List<String> words) {
  var count = 0;
  while (count < words.length &&
      count < guideTarget.length &&
      words[count] == guideTarget[count]) {
    count++;
  }
  return count;
}

/// True when [words] are exactly the [guideTarget], in order.
/// REQ-GUIDE-8.
bool _isTarget(List<String> words) =>
    words.length == guideTarget.length &&
    matchedCount(words) == guideTarget.length;

/// The Step_Function. Computes the Guide_Step only from [sentence],
/// [candidateCount] (the number of Candidates in the Candidate_List) and
/// [success] (Guide_Success), first rule wins: step 5 if [success]; step 4
/// if the words are exactly the [guideTarget] and [candidateCount] is above
/// 0; step 3 if the words are exactly the [guideTarget]; the [GuideHint] for
/// the first word that does not match, including a sixth word; step 1 if
/// there are no words; otherwise step 2. Pure Dart: no clock, timer or I/O.
/// REQ-GUIDE-8, REQ-GUIDE-9, REQ-GUIDE-14.
GuideStep guideStep({
  required List<DecodedItem> sentence,
  required int candidateCount,
  required bool success,
}) {
  if (success) return const GuideStepNumber(5);
  final words = guideWords(sentence);
  if (_isTarget(words)) {
    return candidateCount > 0
        ? const GuideStepNumber(4)
        : const GuideStepNumber(3);
  }
  final matched = matchedCount(words);
  if (matched < words.length) return GuideHint(words[matched]);
  if (words.isEmpty) return const GuideStepNumber(1);
  return const GuideStepNumber(2);
}

/// The Guide_Step: a step number from 1 to 5, or the Guide_Hint. Values
/// compare by content. `toString` never includes a word, so no decoded text
/// reaches test output or logs. REQ-GUIDE-8.
sealed class GuideStep {
  /// Base constructor. REQ-GUIDE-8.
  const GuideStep();
}

/// Guide step [number], from 1 to 5. REQ-GUIDE-8, REQ-GUIDE-10.
final class GuideStepNumber extends GuideStep {
  /// Step [number], 1 to 5. REQ-GUIDE-8.
  const GuideStepNumber(this.number);

  /// The step number, 1 to 5. REQ-GUIDE-8.
  final int number;

  @override
  bool operator ==(Object other) =>
      other is GuideStepNumber && other.number == number;

  @override
  int get hashCode => Object.hash(GuideStepNumber, number);

  @override
  String toString() => 'GuideStepNumber($number)';
}

/// The Guide_Hint for [word], the first Sentence word that does not match
/// the [guideTarget] (G2). REQ-GUIDE-8, REQ-GUIDE-10.
final class GuideHint extends GuideStep {
  /// The hint for [word]. REQ-GUIDE-8.
  const GuideHint(this.word);

  /// The non-matching word as shown in the Sentence. REQ-GUIDE-8.
  final String word;

  @override
  bool operator ==(Object other) => other is GuideHint && other.word == word;

  @override
  int get hashCode => Object.hash(GuideHint, word);

  /// Omits [word], so no decoded text is printed. REQ-GUIDE-8.
  @override
  String toString() => 'GuideHint';
}

/// The exact Guide_Line text for [step]. The step 2 text is split into
/// adjacent literals so no single literal is the sample sentence on its own
/// (REQ-APPTEST-4). REQ-GUIDE-10, REQ-LOOKAMEND-7.
String guideLineText(GuideStep step) => switch (step) {
  GuideHint(:final word) => 'Hmm, that was $word. Press Undo and try again.',
  GuideStepNumber(number: 1) =>
    "Boo! Don't worry, I'm friendly. Tap Space (or the glowing key) quickly "
        'for a dot, and hold it for a dash.',
  GuideStepNumber(number: 2) =>
    'Spell the first letters of "I want some water please": I W S W P. '
        'Pause after each letter until it settles.',
  GuideStepNumber(number: 3) =>
    'All five letters! Now press Expand (or the Down arrow).',
  GuideStepNumber(number: 4) =>
    'Your sentences have arrived! Press 1 (or click one) to say it out loud.',
  GuideStepNumber() =>
    'You did it! Sounder spoke a whole sentence from 5 letters.',
};

/// The n of "STEP n OF 5": the step number (1 to 5), or 2 for the
/// [GuideHint]. REQ-LOOK-18.
int guideStepLabel(GuideStep step) => switch (step) {
  GuideHint() => 2,
  GuideStepNumber(:final number) => number,
};
