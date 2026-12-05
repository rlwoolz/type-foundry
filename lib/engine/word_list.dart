/// The word-list file, parsed: every legal word, in groups from the most
/// common words to the least.
///
/// File format: one word per line. A line `#tier <n>` starts a group (n is
/// the SCOWL size the words are first listed at; lower is more common, 100
/// means SCOWL does not list the word). Other lines starting with `#` are
/// comments; blank lines are skipped. Words before any `#tier` line form
/// the first group. Made by `tool/word_tiers.dart`.
class WordList {
  WordList(this.groups);

  /// One group holding every word: nothing is known about how common they
  /// are.
  WordList.plain(Iterable<String> words) : groups = [words.toList()];

  factory WordList.parse(String text) {
    final groups = <List<String>>[[]];
    for (final raw in text.split('\n')) {
      final line = raw.trim();
      if (line.isEmpty) continue;
      if (line.startsWith(tierMark)) {
        if (groups.last.isNotEmpty) groups.add([]);
        continue;
      }
      if (line.startsWith('#')) continue;
      groups.last.add(line.toLowerCase());
    }
    if (groups.last.isEmpty && groups.length > 1) groups.removeLast();
    return WordList(groups);
  }

  /// Starts a group in the file.
  static const tierMark = '#tier';

  /// Lower case, most common group first.
  final List<List<String>> groups;

  Iterable<String> get words => groups.expand((g) => g);

  int get length => groups.fold(0, (n, g) => n + g.length);
}
