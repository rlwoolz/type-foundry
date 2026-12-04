import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// lib/engine must stay pure Dart: no Flutter, no Material, no IO.
/// This keeps it usable from tool/ simulators and fully testable.
void main() {
  test('lib/engine has no Flutter or IO imports', () {
    final forbidden = RegExp(
        r'''import\s+['"](package:flutter|package:material_ui|dart:io|dart:html|dart:js|dart:ui)''');
    final offenders = <String>[];
    for (final f in Directory('lib/engine')
        .listSync(recursive: true)
        .whereType<File>()
        .where((f) => f.path.endsWith('.dart'))) {
      if (forbidden.hasMatch(f.readAsStringSync())) offenders.add(f.path);
    }
    expect(offenders, isEmpty);
  });
}
