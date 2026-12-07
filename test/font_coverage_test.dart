import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';

/// Every character the game's own texts can show must be in the font the
/// game ships for running text. A character that is not (a star, a check
/// mark, an arrow) makes a browser fetch a symbols font from Google's font
/// server the first time it is shown, and shows nothing until that arrives.
/// Draw such a mark as a picture instead (`lib/ui/theme/marks.dart`).
void main() {
  test('the text font has every character the game\'s texts use', () {
    final theme = jsonDecode(
        File('assets/themes/plain/theme.json').readAsStringSync()) as Map;
    final family = theme['fontFamily'] as String;
    final covered = _charactersOf(_fontFile(family));
    // The reader itself: letters are there, the two marks are not.
    expect(covered('A'.runes.single), isTrue);
    expect(covered(0x2605), isFalse, reason: 'star');
    expect(covered(0x2713), isFalse, reason: 'check mark');

    final missing = <String>{};
    final sources = [
      ...Directory('lib/ui')
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart')),
      ...Directory('assets/config').listSync().whereType<File>(),
    ];
    for (final file in sources) {
      for (final line in file.readAsLinesSync()) {
        // Comments are not shown to players.
        final at = line.indexOf('//');
        final code = at < 0 ? line : line.substring(0, at);
        for (final rune in code.runes) {
          if (rune > 0x7F && !covered(rune)) {
            missing.add('U+${rune.toRadixString(16).toUpperCase()} '
                '(${String.fromCharCode(rune)}) in ${file.path}');
          }
        }
      }
    }
    expect(missing, isEmpty,
        reason: '$family does not have these characters');
  });
}

/// The first font file pubspec.yaml lists for [family].
File _fontFile(String family) {
  String? current;
  for (final line in File('pubspec.yaml').readAsLinesSync()) {
    final f = RegExp(r'^\s*- family:\s*(.+)$').firstMatch(line);
    final a = RegExp(r'^\s*- asset:\s*(assets/fonts/.+)$').firstMatch(line);
    if (f != null) current = f.group(1)!.trim();
    if (a != null && current == family) return File(a.group(1)!.trim());
  }
  throw StateError('pubspec.yaml has no font family $family');
}

/// Reads a font file's character map (its `cmap` table, formats 4 and 12)
/// and returns a function that says whether the font has a character.
bool Function(int rune) _charactersOf(File font) {
  final d = ByteData.sublistView(font.readAsBytesSync());
  final tables = d.getUint16(4);
  var cmap = -1;
  for (var i = 0; i < tables; i++) {
    final record = 12 + 16 * i;
    final tag = String.fromCharCodes(
        [for (var b = 0; b < 4; b++) d.getUint8(record + b)]);
    if (tag == 'cmap') cmap = d.getUint32(record + 8);
  }
  if (cmap < 0) throw StateError('${font.path} has no cmap table');

  final tests = <bool Function(int)>[];
  final subtables = d.getUint16(cmap + 2);
  for (var i = 0; i < subtables; i++) {
    final at = cmap + d.getUint32(cmap + 4 + 8 * i + 4);
    final format = d.getUint16(at);
    if (format == 4) {
      final segments = d.getUint16(at + 6) ~/ 2;
      final ends = at + 14;
      final starts = ends + 2 * segments + 2;
      final deltas = starts + 2 * segments;
      final offsets = deltas + 2 * segments;
      tests.add((rune) {
        if (rune > 0xFFFF) return false;
        for (var s = 0; s < segments; s++) {
          final start = d.getUint16(starts + 2 * s);
          final end = d.getUint16(ends + 2 * s);
          if (rune < start || rune > end) continue;
          final delta = d.getUint16(deltas + 2 * s);
          final offset = d.getUint16(offsets + 2 * s);
          if (offset == 0) return ((rune + delta) & 0xFFFF) != 0;
          final glyph =
              d.getUint16(offsets + 2 * s + offset + 2 * (rune - start));
          return glyph != 0;
        }
        return false;
      });
    } else if (format == 12) {
      final groups = d.getUint32(at + 12);
      tests.add((rune) {
        for (var g = 0; g < groups; g++) {
          final group = at + 16 + 12 * g;
          if (rune >= d.getUint32(group) && rune <= d.getUint32(group + 4)) {
            return true;
          }
        }
        return false;
      });
    }
  }
  if (tests.isEmpty) throw StateError('${font.path}: no character map read');
  return (rune) => tests.any((t) => t(rune));
}
