import 'rng.dart';
import 'tuning.dart';

/// The shared, finite supply of first-star shop tiles, by letter.
///
/// Tiles shown in a shop are held out of the pool; they come back when a
/// shop is refilled or rerolled. A sold tile returns all the first-star
/// copies it was made from (1, 3 or 9 with the default tuning).
class Pool {
  Pool(Map<String, int> counts) : counts = Map.of(counts);

  /// The whole supply at the start of a game of [players] players.
  factory Pool.full(Tuning t, {int players = 2}) => Pool({
        for (final r in t.rarities)
          for (final letter in r.letters.split(''))
            letter: t.poolCopiesFor(r, players),
      });

  final Map<String, int> counts;

  int count(String letter) => counts[letter] ?? 0;

  int get total => counts.values.fold(0, (a, b) => a + b);

  int remainingInRarity(Tuning t, int rarity) => t.rarities[rarity].letters
      .split('')
      .fold(0, (sum, l) => sum + count(l));

  void put(String letter, int copies) =>
      counts[letter] = count(letter) + copies;

  /// Takes one copy of [letter], if any is left.
  bool take(String letter) {
    if (count(letter) <= 0) return false;
    counts[letter] = count(letter) - 1;
    return true;
  }

  /// Takes one copy of a letter of [rarity], weighted by copies remaining;
  /// letters in [favoured] weigh [Tuning.ownedLetterWeight] times as much and
  /// letters in [excluded] are never taken. Returns null if that rarity has
  /// nothing left to take.
  String? takeFromRarity(Tuning t, int rarity, Rng rng,
      {Set<String> favoured = const {}, Set<String> excluded = const {}}) {
    final letters = t.rarities[rarity].letters.split('');
    double weight(String l) => excluded.contains(l)
        ? 0
        : count(l) * (favoured.contains(l) ? t.ownedLetterWeight : 1.0);
    final total = letters.fold<double>(0, (sum, l) => sum + weight(l));
    if (total <= 0) return null;
    var pick = rng.nextDouble() * total;
    String? last;
    for (final letter in letters) {
      final w = weight(letter);
      if (w <= 0) continue;
      last = letter;
      if (pick < w) break;
      pick -= w;
    }
    // `last` is the picked letter (or, after rounding error, the last one
    // with any weight).
    counts[last!] = count(last) - 1;
    return last;
  }

  /// Rolls one shop offer for [round]: picks a rarity by the round's odds,
  /// falling back to the next lower rarity (then higher) if it is empty.
  /// [favoured] letters (ones the player owns) are more likely within a
  /// rarity; [excluded] letters are never offered. Returns null only if
  /// nothing is left to offer.
  String? roll(Tuning t, int round, Rng rng,
      {Set<String> favoured = const {}, Set<String> excluded = const {}}) {
    final weights = t.shopWeightsForRound(round);
    final totalWeight = weights.fold<num>(0, (a, b) => a + b);
    var rarity = 0;
    if (totalWeight > 0) {
      var r = rng.nextDouble() * totalWeight;
      for (var i = 0; i < weights.length; i++) {
        if (r < weights[i]) {
          rarity = i;
          break;
        }
        r -= weights[i];
      }
    }
    for (var i = rarity; i >= 0; i--) {
      final letter =
          takeFromRarity(t, i, rng, favoured: favoured, excluded: excluded);
      if (letter != null) return letter;
    }
    for (var i = rarity + 1; i < t.rarities.length; i++) {
      final letter =
          takeFromRarity(t, i, rng, favoured: favoured, excluded: excluded);
      if (letter != null) return letter;
    }
    return null;
  }

  Map<String, dynamic> toJson() => Map<String, dynamic>.of(counts);

  factory Pool.fromJson(Map<String, dynamic> j) =>
      Pool(j.map((k, v) => MapEntry(k, v as int)));
}
