// Source rules for the visual-identity look. They read the app's own files
// and check what no widget test can see: that colour literals live only in
// the palette file (REQ-LOOK-1), that nothing points at Google's font hosts
// (REQ-FONT-6), that the pubspec bundles both fonts with their licences
// (REQ-FONT-1), and that the web bootstrap sends glyph fallback lookups to
// our own origin (REQ-FONT-5). REQ-LOOKTEST-7.
//
// These checks are plain text scans; they share no helper with
// source_rules_test.dart, which stays unchanged (visual-identity change F).
// `flutter test` runs with `app/` as the working directory, so all paths are
// relative to it.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Every file under [dir] whose path ends with one of [extensions], with `/`
/// separators, sorted.
List<File> _filesUnder(String dir, {Set<String>? extensions}) {
  final root = Directory(dir);
  expect(root.existsSync(), isTrue, reason: '$dir not found from app/');
  return root
      .listSync(recursive: true)
      .whereType<File>()
      .where(
        (f) => extensions == null || extensions.any((e) => f.path.endsWith(e)),
      )
      .toList()
    ..sort((a, b) => a.path.compareTo(b.path));
}

String _relative(File f) => f.path.replaceAll(r'\', '/');

/// The `flutter:` section of a pubspec with comment lines and trailing
/// comments removed, so the commented-out template examples never count.
List<String> _flutterSectionLines(String pubspec) {
  final lines = <String>[];
  var inFlutter = false;
  for (final raw in pubspec.split(RegExp(r'\r?\n'))) {
    final hash = raw.indexOf('#');
    final line = (hash >= 0 ? raw.substring(0, hash) : raw).trimRight();
    if (line.trim().isEmpty) continue;
    final topLevel = !line.startsWith(' ');
    if (topLevel) {
      inFlutter = line == 'flutter:';
      continue;
    }
    if (inFlutter) lines.add(line);
  }
  return lines;
}

/// Font families declared in [flutterLines], each with its `asset:` paths.
Map<String, List<String>> _fontFamilies(List<String> flutterLines) {
  final families = <String, List<String>>{};
  var inFonts = false;
  String? family;
  for (final line in flutterLines) {
    final indent = line.length - line.trimLeft().length;
    final text = line.trim();
    if (indent == 2) {
      inFonts = text == 'fonts:';
      family = null;
      continue;
    }
    if (!inFonts) continue;
    final familyMatch = RegExp(r'^-\s*family:\s*(.+)$').firstMatch(text);
    if (familyMatch != null) {
      family = familyMatch.group(1)!.trim();
      families[family] = [];
      continue;
    }
    final assetMatch = RegExp(r'^-?\s*asset:\s*(.+)$').firstMatch(text);
    if (assetMatch != null && family != null) {
      families[family]!.add(assetMatch.group(1)!.trim());
    }
  }
  return families;
}

/// Entries of the `assets:` list in [flutterLines].
List<String> _assets(List<String> flutterLines) {
  final assets = <String>[];
  var inAssets = false;
  for (final line in flutterLines) {
    final indent = line.length - line.trimLeft().length;
    final text = line.trim();
    if (indent == 2) {
      inAssets = text == 'assets:';
      continue;
    }
    if (inAssets && text.startsWith('- ')) assets.add(text.substring(2).trim());
  }
  return assets;
}

void main() {
  test('REQ-LOOK-1, REQ-LOOKTEST-7: no file under lib/ except '
      'ui/sounder_colors.dart contains a Color(0x literal', () {
    final files = _filesUnder('lib', extensions: {'.dart'});
    final paths = files.map(_relative).toList();
    expect(paths, contains('lib/ui/sounder_colors.dart'));
    // The rule must be able to fire: the palette file itself has literals.
    expect(
      File('lib/ui/sounder_colors.dart').readAsStringSync(),
      contains('Color(0x'),
    );
    final problems = [
      for (final f in files)
        if (_relative(f) != 'lib/ui/sounder_colors.dart' &&
            f.readAsStringSync().contains('Color(0x'))
          _relative(f),
    ];
    expect(problems, isEmpty);
  });

  test('REQ-FONT-6, REQ-LOOKTEST-7: no file under lib/ or web/ contains '
      'fonts.googleapis.com or fonts.gstatic.com', () {
    const banned = ['fonts.googleapis.com', 'fonts.gstatic.com'];
    final files = [..._filesUnder('lib'), ..._filesUnder('web')];
    final paths = files.map(_relative).toList();
    expect(paths, containsAll(['web/index.html', 'web/flutter_bootstrap.js']));
    final problems = <String>[];
    for (final f in files) {
      final String content;
      try {
        content = f.readAsStringSync();
      } on FileSystemException {
        continue; // binary file such as an icon: no text to scan
      }
      for (final host in banned) {
        if (content.contains(host)) problems.add('${_relative(f)}: $host');
      }
    }
    expect(problems, isEmpty);
  });

  test('REQ-FONT-1, REQ-LOOKTEST-7: pubspec.yaml declares the Fraunces and '
      'Inter families from assets/fonts/ and both OFL.txt assets', () {
    final lines = _flutterSectionLines(File('pubspec.yaml').readAsStringSync());
    final families = _fontFamilies(lines);
    expect(families.keys, containsAll(['Fraunces', 'Inter']));
    expect(families['Fraunces'], [
      'assets/fonts/fraunces/Fraunces-Variable.ttf',
    ]);
    expect(families['Inter'], ['assets/fonts/inter/Inter-Variable.ttf']);
    for (final entry in families.entries) {
      for (final asset in entry.value) {
        expect(asset, startsWith('assets/fonts/'), reason: entry.key);
        expect(File(asset).existsSync(), isTrue, reason: asset);
      }
    }
    final assets = _assets(lines);
    expect(
      assets,
      containsAll([
        'assets/fonts/fraunces/OFL.txt',
        'assets/fonts/inter/OFL.txt',
      ]),
    );
    for (final licence in [
      'assets/fonts/fraunces/OFL.txt',
      'assets/fonts/inter/OFL.txt',
    ]) {
      expect(File(licence).existsSync(), isTrue, reason: licence);
    }
  });

  test('REQ-FONT-5, REQ-LOOKTEST-7: web/flutter_bootstrap.js sets '
      'fontFallbackBaseUrl to /no-font-fallback/', () {
    final file = File('web/flutter_bootstrap.js');
    expect(file.existsSync(), isTrue);
    // Drop // line comments so a commented-out setting never counts.
    final code = file
        .readAsStringSync()
        .split(RegExp(r'\r?\n'))
        .map((l) {
          final i = l.indexOf('//');
          return i >= 0 ? l.substring(0, i) : l;
        })
        .join('\n');
    expect(code, contains('{{flutter_js}}'));
    expect(code, contains('{{flutter_build_config}}'));
    final settings = RegExp(
      r'''fontFallbackBaseUrl\s*:\s*["']([^"']*)["']''',
    ).allMatches(code).map((m) => m.group(1)).toList();
    expect(settings, ['/no-font-fallback/']);
    expect(code, contains('_flutter.loader.load('));
  });
}
