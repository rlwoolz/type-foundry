/// An anagram index over the word list, for bots: every word filed under
/// its letters in alphabetical order ("TEA", "EAT", "ATE" under "AET").
class WordFinder {
  WordFinder(Iterable<String> words) {
    words.forEach(_add);
  }

  WordFinder._();

  /// Builds the index a slice of [slice] words at a time, awaiting [pause]
  /// between slices. The app passes a pause that lets the screen keep
  /// drawing, since building the whole index at once takes a moment.
  static Future<WordFinder> build(
    Iterable<String> words, {
    required Future<void> Function() pause,
    int slice = 4000,
  }) async {
    final f = WordFinder._();
    var n = 0;
    for (final w in words) {
      f._add(w);
      if (++n % slice == 0) await pause();
    }
    return f;
  }

  final Map<String, List<String>> _byLetters = {};

  void _add(String raw) {
    final w = raw.trim().toUpperCase();
    if (w.isEmpty) return;
    (_byLetters[keyOf(w)] ??= []).add(w);
  }

  /// The letters of [word] in alphabetical order, upper case.
  static String keyOf(String word) =>
      String.fromCharCodes(word.toUpperCase().codeUnits.toList()..sort());

  /// Words (upper case) made of exactly the letters of [key] (see [keyOf]).
  List<String> wordsFor(String key) => _byLetters[key] ?? const [];
}
