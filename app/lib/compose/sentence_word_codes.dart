import 'package:morse_core/morse_core.dart';

/// One word of the Sentence: its range in `sentenceText(items)` and the
/// code of each of its letters, or null when the word holds an
/// Unknown_Letter_Item or a character with no Code_Table entry (V12).
/// Pure Dart. REQ-LOOK-17, REQ-COMPOSE-1.
final class WordCode {
  /// Creates a word with UTF-16 range [start] to [end] and [letterCodes].
  /// REQ-LOOK-17.
  const WordCode({
    required this.start,
    required this.end,
    required this.letterCodes,
  });

  /// UTF-16 offset of the word's first character in `sentenceText(items)`,
  /// inclusive. REQ-LOOK-17.
  final int start;

  /// UTF-16 offset just past the word's last character, exclusive.
  /// REQ-LOOK-17.
  final int end;

  /// The `.`/`-` code of each letter of the word, in order, or null when
  /// the word holds an Unknown_Letter_Item or an unmapped character, so no
  /// shapes are drawn for it. REQ-LOOK-17.
  final List<String>? letterCodes;
}

/// The words of [items] with their codes from [codes] (the Code_Table
/// `codes`, read at run time). Words are the maximal runs of
/// non-Word_Space items, the same words as `guideWords(items)`, in order
/// and not overlapping. Offsets index `sentenceText(items)`, which writes
/// one UTF-16 code unit per item, so
/// `sentenceText(items).substring(w.start, w.end)` is the word as shown.
/// A word's `letterCodes` is null if and only if it holds an
/// Unknown_Letter_Item or a character missing from [codes]. Pure and
/// total. REQ-LOOK-17, REQ-COMPOSE-1.
List<WordCode> sentenceWordCodes(
  List<DecodedItem> items,
  Map<String, String> codes,
) {
  final words = <WordCode>[];
  // -1 outside a word, else the offset of the current word's first item.
  var start = -1;
  var letterCodes = <String>[];
  var known = true;
  for (var i = 0; i <= items.length; i++) {
    final isSpace =
        i == items.length || items[i].kind == DecodedItemKind.wordSpace;
    if (isSpace) {
      if (start >= 0) {
        words.add(WordCode(
          start: start,
          end: i,
          letterCodes: known ? List.unmodifiable(letterCodes) : null,
        ));
      }
      start = -1;
      letterCodes = <String>[];
      known = true;
      continue;
    }
    if (start < 0) start = i;
    final item = items[i];
    final code =
        item.kind == DecodedItemKind.letter ? codes[item.character!] : null;
    if (code == null) {
      known = false;
    } else {
      letterCodes.add(code);
    }
  }
  return words;
}
