import 'word_list.dart';

/// An anagram index over the word list, for bots: every word filed under
/// its letters in alphabetical order ("TEA", "EAT", "ATE" under "AET").
/// It also knows how common each word is (see [commonSpan]).
class WordFinder {
  WordFinder(Iterable<String> words) : this.fromList(WordList.plain(words));

  WordFinder.fromList(WordList list) {
    _start(list);
    for (var g = 0; g < list.groups.length; g++) {
      for (final w in list.groups[g]) {
        _add(w, g);
      }
    }
  }

  WordFinder._();

  /// Builds the index a slice of [slice] words at a time, awaiting [pause]
  /// between slices. The app passes a pause that lets the screen keep
  /// drawing, since building the whole index at once takes a moment.
  static Future<WordFinder> build(
    WordList list, {
    required Future<void> Function() pause,
    int slice = 4000,
  }) async {
    final f = WordFinder._().._start(list);
    var n = 0;
    for (var g = 0; g < list.groups.length; g++) {
      for (final w in list.groups[g]) {
        f._add(w, g);
        if (++n % slice == 0) await pause();
      }
    }
    return f;
  }

  final Map<String, List<String>> _byLetters = {};

  /// Group of each word (upper case), and each group's place in the list.
  final Map<String, int> _groupOf = {};
  final List<double> _groupStart = [];
  final List<double> _groupShare = [];

  void _start(WordList list) {
    final total = list.length;
    var before = 0;
    for (final g in list.groups) {
      _groupStart.add(total == 0 ? 0 : before / total);
      _groupShare.add(total == 0 ? 1 : g.length / total);
      before += g.length;
    }
  }

  void _add(String raw, int group) {
    final w = raw.trim().toUpperCase();
    if (w.isEmpty) return;
    (_byLetters[keyOf(w)] ??= []).add(w);
    _groupOf[w] = group;
  }

  /// The letters of [word] in alphabetical order, upper case.
  static String keyOf(String word) =>
      String.fromCharCodes(word.toUpperCase().codeUnits.toList()..sort());

  /// Words (upper case) made of exactly the letters of [key] (see [keyOf]).
  List<String> wordsFor(String key) => _byLetters[key] ?? const [];

  /// Where [word]'s group sits in the list ordered from most to least
  /// common, as shares of the whole list: (start, size). A word in the most
  /// common tenth of the list gives (0.0, 0.1). Unknown words: (0, 1).
  (double, double) commonSpan(String word) {
    final g = _groupOf[word.toUpperCase()];
    return g == null ? (0.0, 1.0) : (_groupStart[g], _groupShare[g]);
  }
}
