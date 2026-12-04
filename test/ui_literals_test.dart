import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Screens and widgets must take colours, sizes and durations from the theme
/// and numbers from tuning. This flags stray literals: colours, and any
/// number other than 0, 1, 2 (or 0.0 / 1.0), outside strings and comments.
void main() {
  test('no colour or number literals in lib/ui/screens and lib/ui/widgets', () {
    final colour = RegExp(r'\bColors\.|\bColor\(0x');
    final number = RegExp(
        r'(?<![\w.])(?!(?:0|1|2|0\.0|1\.0)(?![\w.]))\d+(?:\.\d+)?(?![\w])');
    final problems = <String>[];

    for (final dir in ['lib/ui/screens', 'lib/ui/widgets']) {
      for (final f in Directory(dir)
          .listSync(recursive: true)
          .whereType<File>()
          .where((f) => f.path.endsWith('.dart'))) {
        final lines = f.readAsLinesSync();
        for (var i = 0; i < lines.length; i++) {
          final code = lines[i]
              .replaceAll(RegExp(r'//.*$'), '')
              .replaceAll(RegExp(r"'(?:[^'\\]|\\.)*'"), "''")
              .replaceAll(RegExp(r'"(?:[^"\\]|\\.)*"'), '""');
          if (colour.hasMatch(code) || number.hasMatch(code)) {
            problems.add('${f.path}:${i + 1}: ${lines[i].trim()}');
          }
        }
      }
    }
    expect(problems, isEmpty, reason: problems.join('\n'));
  });
}
