import 'sentence_text.dart';

/// [code] (`.` and `-`) as the K9 glyphs `·` (U+00B7) and `–` (U+2013)
/// separated by single spaces, for example `.--` gives `· – –`. Empty in,
/// empty out. Pure Dart. G7. REQ-GUIDE-11, REQ-LETTERS-2, REQ-COMPOSE-1.
String codeGlyphs(String code) => partialGlyphs(code).split('').join(' ');

/// [code] (`.` and `-`) as words for semantic labels, separated by single
/// spaces, for example `.--` gives `dot dash dash`. Pure Dart.
/// REQ-LETTERS-4, REQ-GUIDE-18, REQ-COMPOSE-1.
String codeWords(String code) => [
      for (final symbol in code.split(''))
        if (symbol == '.')
          'dot'
        else if (symbol == '-')
          'dash',
    ].join(' ');
