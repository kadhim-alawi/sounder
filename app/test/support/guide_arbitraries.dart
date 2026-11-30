/// kiri_check generators for the first-run-guide property tests of the
/// Step_Function in `lib/compose/guide_step.dart` (REQ-GUIDETEST-1,
/// REQ-GUIDE-8).
///
/// Every generator meets its preconditions by construction: no kiri_check
/// filter is used. Generated Sentences are synthetic Decoded_Item lists, not
/// user text.
library;

import 'package:kiri_check/kiri_check.dart';
import 'package:morse_core/morse_core.dart';
import 'package:sounder/compose/guide_step.dart';
import 'package:sounder/compose/sentence_text.dart';

/// One input to the Step_Function: a Sentence, the number of Candidates in
/// the Candidate_List and Guide_Success. REQ-GUIDETEST-1, REQ-GUIDE-8.
final class GuideInput {
  /// An input with the given [sentence], [candidateCount] and [success].
  /// REQ-GUIDETEST-1.
  const GuideInput(this.sentence, this.candidateCount, this.success);

  /// The Sentence items. REQ-GUIDE-8.
  final List<DecodedItem> sentence;

  /// The number of Candidates in the Candidate_List. REQ-GUIDE-8.
  final int candidateCount;

  /// Guide_Success. REQ-GUIDE-8.
  final bool success;

  /// The Step_Function result for this input. REQ-GUIDE-8.
  GuideStep get step => guideStep(
    sentence: sentence,
    candidateCount: candidateCount,
    success: success,
  );

  @override
  String toString() =>
      'GuideInput(${sentence.map(_itemText).join()}, '
      'candidates: $candidateCount, success: $success)';
}

/// Synthetic item text for counterexample output: the letter, `_` for a
/// Word_Space, `?` for an Unknown_Letter_Item. REQ-GUIDETEST-1.
String _itemText(DecodedItem item) => switch (item.kind) {
  DecodedItemKind.letter => item.character!,
  DecodedItemKind.wordSpace => '_',
  DecodedItemKind.unknownLetter => '?',
};

/// Most extra Word_Spaces after each Guide_Target letter (design,
/// Property 1). REQ-GUIDETEST-1.
const int _maxExtraSpaces = 2;

/// The ordered inputs of one correct guided run (REQ-GUIDETEST-1 clause a):
/// starting from an empty Sentence, the first [lettersTaken] Guide_Target
/// letters are appended in order, each followed by one Word_Space and
/// `extraSpaces[i]` more, with one input after every appended item. Only
/// when all five letters are present does a non-zero [candidateCount]
/// follow; [success] then adds a last input with Guide_Success set.
/// REQ-GUIDETEST-1, REQ-GUIDE-8.
List<GuideInput> buildGuideRun({
  required int lettersTaken,
  required List<int> extraSpaces,
  required int candidateCount,
  required bool success,
}) {
  final sentence = <DecodedItem>[];
  final inputs = <GuideInput>[GuideInput(const [], 0, false)];
  void push() => inputs.add(GuideInput(List.unmodifiable(sentence), 0, false));
  for (var i = 0; i < lettersTaken; i++) {
    sentence.add(DecodedItem.letter(guideTarget[i]));
    push();
    for (var s = 0; s < 1 + extraSpaces[i]; s++) {
      sentence.add(const DecodedItem.wordSpace());
      push();
    }
  }
  var count = 0;
  if (lettersTaken == guideTarget.length) {
    count = candidateCount;
    inputs.add(GuideInput(List.unmodifiable(sentence), count, false));
  }
  if (success) {
    inputs.add(GuideInput(List.unmodifiable(sentence), count, true));
  }
  return inputs;
}

/// Property 1 generator: one correct guided run, as [buildGuideRun] builds
/// it from 0 to 5 letters taken, 0 to 2 extra Word_Spaces per letter, a
/// Candidate count of 1 to 4 (used only after all five letters) and a
/// trailing Guide_Success flag. REQ-GUIDETEST-1, REQ-GUIDE-8.
Arbitrary<List<GuideInput>> guideRunArb() =>
    combine4(
      integer(min: 0, max: guideTarget.length),
      list<int>(
        integer(min: 0, max: _maxExtraSpaces),
        minLength: guideTarget.length,
        maxLength: guideTarget.length,
      ),
      integer(min: 1, max: 4),
      boolean(),
    ).map(
      (t) => buildGuideRun(
        lettersTaken: t.$1,
        extraSpaces: t.$2,
        candidateCount: t.$3,
        success: t.$4,
      ),
    );

/// One Property 2 case: an [input] whose first [k] words match the
/// Guide_Target followed by one word that does not match, and the
/// [expectedWord] text of that word as the Sentence shows it.
/// REQ-GUIDETEST-1, REQ-GUIDE-8.
final class GuideHintCase {
  /// A case with the given [input], [k] and [expectedWord].
  /// REQ-GUIDETEST-1.
  const GuideHintCase(this.input, this.k, this.expectedWord);

  /// The Step_Function input, with Guide_Success clear. REQ-GUIDE-8.
  final GuideInput input;

  /// The number of leading matching words, 0 to 5. REQ-GUIDETEST-1.
  final int k;

  /// The wrong word's text: letters, and the Placeholder for an
  /// Unknown_Letter_Item (G2). REQ-GUIDE-8.
  final String expectedWord;

  @override
  String toString() => 'GuideHintCase($input, k: $k)';
}

/// Token values of the wrong word: 0 to 25 are the letters `A` to `Z` and
/// [_unknownToken] is an Unknown_Letter_Item. REQ-GUIDETEST-1.
const int _unknownToken = 26;

/// A Symbol sequence with no letter in the Code_Table, used for every
/// generated Unknown_Letter_Item. Its symbols never reach the word text.
/// REQ-GUIDETEST-1.
const String _unknownSymbols = '........';

DecodedItem _tokenItem(int token) => token == _unknownToken
    ? const DecodedItem.unknownLetter(_unknownSymbols)
    : DecodedItem.letter(String.fromCharCode(0x41 + token));

String _tokenText(int token) =>
    token == _unknownToken ? placeholder : String.fromCharCode(0x41 + token);

/// Builds a Property 2 case (REQ-GUIDETEST-1 clause b). The first [k]
/// Guide_Target letters are appended, each followed by one Word_Space and
/// `extraSpaces[i]` more. Then comes the wrong word: [firstToken] followed
/// by [restTokens], and [trailingSpaces] Word_Spaces. A one-item word at a
/// position k below 5 is drawn from the 26 tokens other than the
/// Guide_Target letter there, so it never matches; a longer word or a
/// sixth word never matches anyway (G2). REQ-GUIDETEST-1, REQ-GUIDE-8.
GuideHintCase buildGuideHintCase({
  required int k,
  required List<int> extraSpaces,
  required int firstToken,
  required List<int> restTokens,
  required int trailingSpaces,
}) {
  final sentence = <DecodedItem>[];
  for (var i = 0; i < k; i++) {
    sentence.add(DecodedItem.letter(guideTarget[i]));
    for (var s = 0; s < 1 + extraSpaces[i]; s++) {
      sentence.add(const DecodedItem.wordSpace());
    }
  }
  var first = firstToken;
  if (restTokens.isEmpty && k < guideTarget.length) {
    final targetToken = guideTarget[k].codeUnitAt(0) - 0x41;
    final others = [
      for (var t = 0; t <= _unknownToken; t++)
        if (t != targetToken) t,
    ];
    first = others[firstToken % others.length];
  }
  final tokens = [first, ...restTokens];
  sentence.addAll(tokens.map(_tokenItem));
  for (var s = 0; s < trailingSpaces; s++) {
    sentence.add(const DecodedItem.wordSpace());
  }
  return GuideHintCase(
    GuideInput(List.unmodifiable(sentence), 0, false),
    k,
    tokens.map(_tokenText).join(),
  );
}

/// Property 2 generator: k from 0 to 5 matching words with 0 to 2 extra
/// Word_Spaces each, then one wrong word of 1 to 3 items (letters and
/// Unknown_Letter_Items) and 0 to 2 trailing Word_Spaces, as
/// [buildGuideHintCase] builds it. REQ-GUIDETEST-1, REQ-GUIDE-8.
Arbitrary<GuideHintCase> guideHintCaseArb() =>
    combine5(
      integer(min: 0, max: guideTarget.length),
      list<int>(
        integer(min: 0, max: _maxExtraSpaces),
        minLength: guideTarget.length,
        maxLength: guideTarget.length,
      ),
      integer(min: 0, max: _unknownToken),
      list<int>(integer(min: 0, max: _unknownToken), maxLength: 2),
      integer(min: 0, max: _maxExtraSpaces),
    ).map(
      (t) => buildGuideHintCase(
        k: t.$1,
        extraSpaces: t.$2,
        firstToken: t.$3,
        restTokens: t.$4,
        trailingSpaces: t.$5,
      ),
    );

/// Token value of a Word_Space in a Property 3 description; 0 to 25 are the
/// letters and [_unknownToken] an Unknown_Letter_Item. REQ-GUIDETEST-1.
const int _wordSpaceToken = 27;

/// A Property 3 description of one Step_Function input: the Sentence as
/// [tokens], optionally after the Guide_Target words ([targetPrefix]), plus
/// [candidateCount] and [success]. Each call to [build] makes a fresh
/// Decoded_Item list with fresh items, so two builds are equal inputs that
/// share no instance. REQ-GUIDETEST-1, REQ-GUIDE-9, REQ-GUIDE-14.
final class GuideStateCase {
  /// A description with the given fields. REQ-GUIDETEST-1.
  const GuideStateCase(
    this.targetPrefix,
    this.tokens,
    this.candidateCount,
    this.success,
  );

  /// Whether the Sentence starts with the five Guide_Target words, each
  /// followed by one Word_Space. REQ-GUIDETEST-1.
  final bool targetPrefix;

  /// The remaining Sentence items as tokens: 0 to 25 letters `A` to `Z`, 26
  /// an Unknown_Letter_Item, 27 a Word_Space. REQ-GUIDETEST-1.
  final List<int> tokens;

  /// The number of Candidates, 0 to 4. REQ-GUIDE-8.
  final int candidateCount;

  /// Guide_Success. REQ-GUIDE-8.
  final bool success;

  /// Builds a new [GuideInput] from this description, with a new list and
  /// new (non-const) items on every call. REQ-GUIDETEST-1.
  GuideInput build() {
    final sentence = <DecodedItem>[];
    if (targetPrefix) {
      for (final letter in guideTarget) {
        sentence
          ..add(DecodedItem.letter(String.fromCharCode(letter.codeUnitAt(0))))
          // ignore: prefer_const_constructors
          ..add(DecodedItem.wordSpace());
      }
    }
    for (final token in tokens) {
      sentence.add(switch (token) {
        // ignore: prefer_const_constructors
        _wordSpaceToken => DecodedItem.wordSpace(),
        _unknownToken => DecodedItem.unknownLetter('.' * 8),
        _ => DecodedItem.letter(String.fromCharCode(0x41 + token)),
      });
    }
    return GuideInput(sentence, candidateCount, success);
  }

  @override
  String toString() => 'GuideStateCase(${build()})';
}

/// Property 3 generator: any Sentence of letters, Unknown_Letter_Items and
/// Word_Spaces (up to 12 tokens, optionally after the Guide_Target words so
/// steps 3 to 5 also occur), a Candidate count of 0 to 4 and Guide_Success.
/// REQ-GUIDETEST-1, REQ-GUIDE-9, REQ-GUIDE-14.
Arbitrary<GuideStateCase> guideStateCaseArb() => combine4(
  boolean(),
  list<int>(integer(min: 0, max: _wordSpaceToken), maxLength: 12),
  integer(min: 0, max: 4),
  boolean(),
).map((t) => GuideStateCase(t.$1, t.$2, t.$3, t.$4));
