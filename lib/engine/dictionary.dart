/// The list of legal words. Built by the app or tool from the word-list file;
/// the engine itself does no IO.
class Dictionary {
  Dictionary(Iterable<String> words)
      : _words = {for (final w in words) w.trim().toLowerCase()}
          ..remove('');

  final Set<String> _words;

  bool contains(String word) => _words.contains(word.toLowerCase());

  int get length => _words.length;

  /// Every word, lower case (for building a [WordFinder]).
  Iterable<String> get words => _words;
}
