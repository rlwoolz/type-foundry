/// An anagram index over the word list, for bots: every word filed under
/// its letters in alphabetical order ("TEA", "EAT", "ATE" under "AET").
class WordFinder {
  WordFinder(Iterable<String> words) {
    for (final raw in words) {
      final w = raw.trim().toUpperCase();
      if (w.isEmpty) continue;
      (_byLetters[keyOf(w)] ??= []).add(w);
    }
  }

  final Map<String, List<String>> _byLetters = {};

  /// The letters of [word] in alphabetical order, upper case.
  static String keyOf(String word) =>
      String.fromCharCodes(word.toUpperCase().codeUnits.toList()..sort());

  /// Words (upper case) made of exactly the letters of [key] (see [keyOf]).
  List<String> wordsFor(String key) => _byLetters[key] ?? const [];
}
