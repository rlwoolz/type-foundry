// Builds assets/words/words.txt: the ENABLE word list (public domain) of
// 3 to 10 letters, grouped by how common each word is according to SCOWL
// (see assets/words/SCOWL-Copyright.txt).
//
//   dart run tool/word_tiers.dart <enable1.txt> <scowl final folder> [out]
//
// Sources used (December 2026): https://norvig.com/ngrams/enable1.txt and
// scowl-2020.12.07.tar.gz from https://wordlist.aspell.net (SourceForge),
// its `final` folder. A word's group is the smallest SCOWL size that lists it
// in english-words.N or american-words.N; words SCOWL does not list go last
// (group 100). The app accepts every word; only the computer players use
// the groups (bot.dart, SpellingSkill.vocabulary).
import 'dart:convert';
import 'dart:io';

import 'package:type_foundry/engine/word_list.dart';

const minLength = 3;
const maxLength = 10;
const sizes = [10, 20, 35, 40, 50, 55, 60, 70, 80, 95];
const unlisted = 100;

void main(List<String> args) {
  if (args.length < 2) {
    stderr.writeln(
        'usage: dart run tool/word_tiers.dart <enable1.txt> <scowl final folder> [out]');
    exit(64);
  }
  final out = args.length > 2 ? args[2] : 'assets/words/words.txt';

  final tierOf = <String, int>{};
  for (final n in sizes) {
    for (final cat in ['english', 'american']) {
      final f = File('${args[1]}/$cat-words.$n');
      for (final w in latin1.decode(f.readAsBytesSync()).split('\n')) {
        final word = w.trim();
        if (word.isNotEmpty) tierOf.putIfAbsent(word, () => n);
      }
    }
  }

  final groups = <int, List<String>>{};
  for (final raw in File(args[0]).readAsLinesSync()) {
    final w = raw.trim().toLowerCase();
    if (w.length < minLength || w.length > maxLength) continue;
    (groups[tierOf[w] ?? unlisted] ??= []).add(w);
  }

  final b = StringBuffer()
    ..writeln('# Type Foundry word list: ENABLE (public domain), words of '
        '$minLength to $maxLength letters.')
    ..writeln('# Grouped from most to least common by SCOWL size (see '
        'SCOWL-Copyright.txt);')
    ..writeln('# ${WordList.tierMark} $unlisted holds words SCOWL does not '
        'list. Made by tool/word_tiers.dart.');
  for (final n in groups.keys.toList()..sort()) {
    final words = groups[n]!..sort();
    b.writeln('${WordList.tierMark} $n');
    for (final w in words) {
      b.writeln(w);
    }
  }
  File(out).writeAsStringSync(b.toString());

  final total = groups.values.fold(0, (n, g) => n + g.length);
  var before = 0;
  stdout.writeln('$total words written to $out');
  for (final n in groups.keys.toList()..sort()) {
    before += groups[n]!.length;
    stdout.writeln('  size ${n.toString().padLeft(3)}: '
        '${groups[n]!.length.toString().padLeft(6)} words, '
        '${(100 * before / total).toStringAsFixed(0).padLeft(3)}% so far');
  }
}
