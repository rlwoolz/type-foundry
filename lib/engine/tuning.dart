/// Every gameplay number lives here, loaded from `assets/config/tuning.json`.
///
/// The JSON file is the source of truth. The defaults below are only a safety
/// net so that a missing key never crashes the game; keep them in step with
/// the JSON when convenient, but tune by editing the JSON.
library;

class RarityDef {
  const RarityDef({
    required this.id,
    required this.cost,
    required this.baseValue,
    required this.poolCopies,
    required this.letters,
  });

  final String id;
  final int cost;
  final int baseValue;
  final int poolCopies;

  /// Upper-case letters in this rarity, e.g. "EAIOUNRTLS".
  final String letters;

  factory RarityDef.fromJson(Map<String, dynamic> j) => RarityDef(
        id: j['id'] as String,
        cost: (j['cost'] as num).toInt(),
        baseValue: (j['baseValue'] as num).toInt(),
        poolCopies: (j['poolCopies'] as num).toInt(),
        letters: (j['letters'] as String).toUpperCase(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'cost': cost,
        'baseValue': baseValue,
        'poolCopies': poolCopies,
        'letters': letters,
      };
}

class StarDef {
  const StarDef({required this.valueMultiplier, required this.itemSlots});

  final int valueMultiplier;
  final int itemSlots;

  factory StarDef.fromJson(Map<String, dynamic> j) => StarDef(
        valueMultiplier: (j['valueMultiplier'] as num).toInt(),
        itemSlots: (j['itemSlots'] as num).toInt(),
      );

  Map<String, dynamic> toJson() =>
      {'valueMultiplier': valueMultiplier, 'itemSlots': itemSlots};
}

class MarginBonus {
  const MarginBonus({required this.ratio, required this.bonus});

  /// Winner's score must be at least `ratio` × loser's score.
  final double ratio;
  final int bonus;

  factory MarginBonus.fromJson(Map<String, dynamic> j) => MarginBonus(
        ratio: (j['ratio'] as num).toDouble(),
        bonus: (j['bonus'] as num).toInt(),
      );

  Map<String, dynamic> toJson() => {'ratio': ratio, 'bonus': bonus};
}

class LengthMultiplier {
  const LengthMultiplier({required this.minLength, required this.multiplier});

  final int minLength;
  final double multiplier;

  factory LengthMultiplier.fromJson(Map<String, dynamic> j) => LengthMultiplier(
        minLength: (j['minLength'] as num).toInt(),
        multiplier: (j['multiplier'] as num).toDouble(),
      );

  Map<String, dynamic> toJson() =>
      {'minLength': minLength, 'multiplier': multiplier};
}

class ShopOdds {
  const ShopOdds({required this.fromRound, required this.weights});

  final int fromRound;

  /// One weight per rarity, in the same order as [Tuning.rarities].
  final List<num> weights;

  factory ShopOdds.fromJson(Map<String, dynamic> j) => ShopOdds(
        fromRound: (j['fromRound'] as num).toInt(),
        weights: List<num>.from(j['weights'] as List),
      );

  Map<String, dynamic> toJson() => {'fromRound': fromRound, 'weights': weights};
}

/// Who can lose a margin bonus in a game of more than two players.
enum MarginScope { all, last }

/// How a number of HP that is not whole becomes whole: to the nearest
/// whole number (a half goes up, as a score does), always up, or always
/// down.
enum Rounding { nearest, up, down }

class Tuning {
  const Tuning({
    required this.handSize,
    required this.handSizePerUpgradedLetter,
    required this.maxHandSize,
    required this.shopSize,
    required this.minWordLength,
    required this.noRepeatWords,
    required this.starters,
    required this.randomStarters,
    required this.starterValue,
    required this.startingCoins,
    required this.rerollCost,
    required this.stipendByRound,
    required this.interestStep,
    required this.interestCap,
    required this.interestPerStep,
    required this.loserBonus,
    required this.maxPlayers,
    required this.startingHp,
    required this.startingHpByPlayers,
    required this.poolScaleByPlayers,
    required this.secondPlaceDamageShare,
    required this.damageShareRounding,
    required this.marginBonusAppliesTo,
    required this.damageByRound,
    required this.damageGrowthAfterSchedule,
    required this.marginBonuses,
    required this.marginMinDifference,
    required this.marginPassScore,
    required this.lengthMultipliers,
    required this.maxExtraDraw,
    required this.maxDraw,
    required this.sellRefundSameTurn,
    required this.sellRefund,
    required this.draftRounds,
    required this.draftSize,
    required this.oneOfEachItemPerTile,
    required this.shopItemFromRound,
    required this.shopItemCost,
    required this.vowels,
    required this.copiesToFuse,
    required this.stars,
    required this.rarities,
    required this.shopOdds,
    required this.ownedLetterWeight,
    required this.favourFromNextTurn,
    required this.topStarLeavesShop,
    required this.topStarRemovesStarter,
    required this.flatItemsScaleWithStar,
  });

  /// Tiles drawn each turn at the start of the game. See [handSizeFor].
  final int handSize;

  /// Extra tiles drawn for each different letter the player owns at the
  /// second star or above (a Silver or Gold letter), up to [maxHandSize].
  final int handSizePerUpgradedLetter;
  final int maxHandSize;

  final int shopSize;
  final int minWordLength;
  final bool noRepeatWords;

  /// The starting tiles every game has (the vowels).
  final List<String> starters;

  /// More starting tiles, picked at random for each game from
  /// [randomStarterPool]: different letters, the same ones for every
  /// player. 0: every game starts with [starters] alone.
  final int randomStarters;
  final int starterValue;

  /// The letters the random starting tiles are picked from: the cheapest
  /// shop letters that are not among [starters], in the shop's order.
  List<String> get randomStarterPool => rarities.isEmpty
      ? const []
      : [
          for (final letter in rarities.first.letters.split(''))
            if (!starters.contains(letter)) letter,
        ];

  /// How many starting tiles a player begins with.
  int get starterCount =>
      starters.length +
      (randomStarters < randomStarterPool.length
          ? randomStarters
          : randomStarterPool.length);

  final int startingCoins;
  final int rerollCost;
  final List<int> stipendByRound;
  /// Interest: [interestPerStep] coins for every [interestStep] coins held,
  /// for at most [interestCap] steps.
  final int interestStep;
  final int interestCap;
  final int interestPerStep;
  final int loserBonus;

  /// The most players in one game.
  final int maxPlayers;

  /// Starting HP of a two-player game, and of games with more players
  /// unless [startingHpByPlayers] names their number. Use [startingHpFor].
  final int startingHp;
  final Map<int, int> startingHpByPlayers;

  /// The shared supply holds [RarityDef.poolCopies] copies of each letter
  /// times this, by number of players (1 where a number is not named). Use
  /// [poolCopiesFor].
  final Map<int, double> poolScaleByPlayers;

  /// With three players, the lowest score loses the round's whole damage,
  /// as the loser of a two-player game does, and a score in between loses
  /// this share of it (see [damageShareForRound]). A share that is not a
  /// whole number of HP is rounded as [damageShareRounding] says.
  final double secondPlaceDamageShare;
  final Rounding damageShareRounding;

  /// Who can lose a margin bonus: every player the best word beat by that
  /// margin ([MarginScope.all]) or only the lowest score ([MarginScope.last]).
  final MarginScope marginBonusAppliesTo;
  final List<int> damageByRound;
  final int damageGrowthAfterSchedule;
  final List<MarginBonus> marginBonuses;

  /// A margin bonus also needs the winner to lead by at least this many
  /// points, so a 6 against a 3 in round 1 is not "a wide margin" (0 = the
  /// ratio alone decides).
  final int marginMinDifference;

  /// What a pass counts as when the margin bonus is worked out: a loser's
  /// score below this counts as this many points, for the ratio and for
  /// [marginMinDifference] (0 = a pass counts as the 0 points it scores).
  /// 3 is the lowest score a word can have (Robert, December 2026: a pass in
  /// the first rounds, when there is often no word to spell, was a crushing
  /// win for any word of 5 points).
  final int marginPassScore;

  final List<LengthMultiplier> lengthMultipliers;

  /// The most extra tiles items can add to one turn's draw (each Magnet
  /// played adds its own), and the most tiles a player draws in a turn,
  /// extra tiles included: [maxDraw]. No word in the list is longer.
  final int maxExtraDraw;
  final int maxDraw;

  /// The share of its price a sold tile pays back: [sellRefundSameTurn]
  /// for a tile bought this turn (until the player draws), else
  /// [sellRefund].
  final double sellRefundSameTurn;
  final double sellRefund;

  final List<int> draftRounds;
  final int draftSize;

  /// True: a tile can't hold two of the same item. Forging sends a
  /// repeat back to the tray.
  final bool oneOfEachItemPerTile;

  /// From this round on, each shop also offers one random item for
  /// [shopItemCost] coins (it changes with the letters on a reroll and stays
  /// with them when locked). 0: the shop never sells items.
  final int shopItemFromRound;
  final int shopItemCost;

  /// The letters that count as vowels for items (Bridge, Umlaut, Consonance).
  final String vowels;

  /// True if [letter] is one of [vowels].
  bool isVowel(String letter) => vowels.contains(letter.toUpperCase());

  /// True if the shop sells an item in [round].
  bool sellsItemsIn(int round) =>
      shopItemFromRound > 0 && round >= shopItemFromRound;

  /// `copiesToFuse[i]`: identical tiles of star i that fuse into one tile of
  /// star i + 1 (Lead → Silver, Silver → Gold). Use [fuseCount].
  final List<int> copiesToFuse;
  final List<StarDef> stars;
  final List<RarityDef> rarities;
  final List<ShopOdds> shopOdds;

  /// In a player's shop, a letter they already own (as a shop tile) is this
  /// many times as likely as an unowned letter with the same copies left in
  /// the pool. 1 means no favour.
  final double ownedLetterWeight;

  /// True: [ownedLetterWeight] favours only letters the player owned when
  /// their turn began, so a tile bought this turn counts from their next
  /// turn (rerolling right after a buy gains nothing). False: every owned
  /// shop letter counts at once.
  final bool favourFromNextTurn;

  /// True: once a player owns a tile of a letter at the top star (Gold),
  /// their shop no longer offers that letter.
  final bool topStarLeavesShop;

  /// True: making a tile of the top star (Gold) lets its owner remove one
  /// starter from the game, in the same shop phase.
  final bool topStarRemovesStarter;

  /// True: an item that adds a fixed number of points adds that number
  /// times the value multiplier of the star of the tile it is on (Silver
  /// ×3, Gold ×7), so such items keep up with the tiles late in the game.
  final bool flatItemsScaleWithStar;

  // ---------------------------------------------------------------- loading

  /// Safety-net defaults. See the library comment.
  static const Map<String, dynamic> defaults = {
    'handSize': 5,
    'handSizePerUpgradedLetter': 1,
    'maxHandSize': 10,
    'shopSize': 5,
    'minWordLength': 3,
    'noRepeatWords': false,
    'starters': ['A', 'E', 'I', 'O'],
    'randomStarters': 4,
    'starterValue': 1,
    'startingCoins': 6,
    'rerollCost': 2,
    'stipendByRound': [4, 4, 4, 5, 5, 5, 6, 6, 6, 7, 7, 7, 8],
    'interestStep': 5,
    'interestCap': 5,
    'interestPerStep': 1,
    'loserBonus': 2,
    'maxPlayers': 3,
    'startingHp': 100,
    'startingHpByPlayers': <String, dynamic>{'3': 100},
    'poolScaleByPlayers': <String, dynamic>{'3': 1},
    'secondPlaceDamageShare': 0.3333,
    'damageShareRounding': 'nearest',
    'marginBonusAppliesTo': 'all',
    'damageByRound': [5],
    'damageGrowthAfterSchedule': 1,
    'marginBonuses': [
      {'ratio': 2.0, 'bonus': 3},
      {'ratio': 3.0, 'bonus': 6},
      {'ratio': 5.0, 'bonus': 9},
    ],
    'marginMinDifference': 5,
    'marginPassScore': 3,
    'lengthMultipliers': [
      {'minLength': 3, 'multiplier': 1.0},
      {'minLength': 5, 'multiplier': 1.25},
      {'minLength': 6, 'multiplier': 1.5},
      {'minLength': 7, 'multiplier': 1.75},
      {'minLength': 8, 'multiplier': 2.0},
      {'minLength': 9, 'multiplier': 2.5},
      {'minLength': 10, 'multiplier': 3.0},
    ],
    'maxExtraDraw': 5,
    'maxDraw': 10,
    'sellRefundSameTurn': 1.0,
    'sellRefund': 0.5,
    'draftRounds': [3, 6, 9, 12],
    'draftSize': 4,
    'oneOfEachItemPerTile': true,
    'shopItemFromRound': 3,
    'shopItemCost': 7,
    'vowels': 'AEIOU',
    'copiesToFuse': [3, 2],
    'ownedLetterWeight': 1.5,
    'favourFromNextTurn': true,
    'topStarLeavesShop': true,
    'topStarRemovesStarter': true,
    'flatItemsScaleWithStar': true,
    'stars': [
      {'valueMultiplier': 1, 'itemSlots': 1},
      {'valueMultiplier': 3, 'itemSlots': 2},
      {'valueMultiplier': 6, 'itemSlots': 3},
    ],
    'rarities': [
      {'id': 'common', 'cost': 2, 'baseValue': 2, 'poolCopies': 11, 'letters': 'EAIODNRTLS'},
      {'id': 'uncommon', 'cost': 3, 'baseValue': 3, 'poolCopies': 10, 'letters': 'UGBCMPH'},
      {'id': 'rare', 'cost': 4, 'baseValue': 6, 'poolCopies': 9, 'letters': 'FWYVK'},
      {'id': 'epic', 'cost': 5, 'baseValue': 10, 'poolCopies': 8, 'letters': 'JXZ'},
    ],
    'shopOdds': [
      {'fromRound': 1, 'weights': [73, 25, 2, 0]},
      {'fromRound': 3, 'weights': [55, 31, 12, 2]},
      {'fromRound': 5, 'weights': [41, 33, 18, 8]},
      {'fromRound': 7, 'weights': [31, 33, 23, 13]},
      {'fromRound': 9, 'weights': [24, 32, 27, 17]},
      {'fromRound': 11, 'weights': [20, 30, 30, 20]},
    ],
  };

  /// Tuning built purely from [defaults].
  factory Tuning.defaultTuning() => Tuning.fromJson(const {});

  /// Builds a Tuning from JSON; any missing key falls back to [defaults].
  factory Tuning.fromJson(Map<String, dynamic> json) {
    dynamic v(String key) => json.containsKey(key) ? json[key] : defaults[key];
    int i(String key) => (v(key) as num).toInt();
    double d(String key) => (v(key) as num).toDouble();
    List<int> ints(String key) =>
        (v(key) as List).map((e) => (e as num).toInt()).toList();
    List<Map<String, dynamic>> maps(String key) =>
        (v(key) as List).map((e) => Map<String, dynamic>.from(e as Map)).toList();

    final stars = maps('stars').map(StarDef.fromJson).toList();
    // A single number (older files and saves) means the same at every star.
    final fuse = v('copiesToFuse');
    final copiesToFuse = fuse is List
        ? ints('copiesToFuse')
        : List.filled(stars.length > 1 ? stars.length - 1 : 1,
            (fuse as num).toInt());

    final t = Tuning(
      handSize: i('handSize'),
      handSizePerUpgradedLetter: i('handSizePerUpgradedLetter'),
      maxHandSize: i('maxHandSize'),
      shopSize: i('shopSize'),
      minWordLength: i('minWordLength'),
      noRepeatWords: v('noRepeatWords') as bool,
      starters: (v('starters') as List).map((e) => (e as String).toUpperCase()).toList(),
      randomStarters: i('randomStarters'),
      starterValue: i('starterValue'),
      startingCoins: i('startingCoins'),
      rerollCost: i('rerollCost'),
      stipendByRound: ints('stipendByRound'),
      interestStep: i('interestStep'),
      interestCap: i('interestCap'),
      interestPerStep: i('interestPerStep'),
      loserBonus: i('loserBonus'),
      maxPlayers: i('maxPlayers'),
      startingHp: i('startingHp'),
      startingHpByPlayers: {
        for (final e in (v('startingHpByPlayers') as Map).entries)
          int.parse('${e.key}'): (e.value as num).toInt(),
      },
      poolScaleByPlayers: {
        for (final e in (v('poolScaleByPlayers') as Map).entries)
          int.parse('${e.key}'): (e.value as num).toDouble(),
      },
      secondPlaceDamageShare: d('secondPlaceDamageShare'),
      damageShareRounding:
          Rounding.values.byName(v('damageShareRounding') as String),
      marginBonusAppliesTo:
          MarginScope.values.byName(v('marginBonusAppliesTo') as String),
      damageByRound: ints('damageByRound'),
      damageGrowthAfterSchedule: i('damageGrowthAfterSchedule'),
      marginBonuses: maps('marginBonuses').map(MarginBonus.fromJson).toList()
        ..sort((a, b) => a.ratio.compareTo(b.ratio)),
      marginMinDifference: i('marginMinDifference'),
      marginPassScore: i('marginPassScore'),
      lengthMultipliers:
          maps('lengthMultipliers').map(LengthMultiplier.fromJson).toList()
            ..sort((a, b) => a.minLength.compareTo(b.minLength)),
      maxExtraDraw: i('maxExtraDraw'),
      maxDraw: i('maxDraw'),
      sellRefundSameTurn: d('sellRefundSameTurn'),
      sellRefund: d('sellRefund'),
      draftRounds: ints('draftRounds'),
      draftSize: i('draftSize'),
      oneOfEachItemPerTile: v('oneOfEachItemPerTile') as bool,
      shopItemFromRound: i('shopItemFromRound'),
      shopItemCost: i('shopItemCost'),
      vowels: (v('vowels') as String).toUpperCase(),
      copiesToFuse: copiesToFuse,
      stars: stars,
      rarities: maps('rarities').map(RarityDef.fromJson).toList(),
      shopOdds: maps('shopOdds').map(ShopOdds.fromJson).toList()
        ..sort((a, b) => a.fromRound.compareTo(b.fromRound)),
      ownedLetterWeight: d('ownedLetterWeight'),
      favourFromNextTurn: v('favourFromNextTurn') as bool,
      topStarLeavesShop: v('topStarLeavesShop') as bool,
      topStarRemovesStarter: v('topStarRemovesStarter') as bool,
      flatItemsScaleWithStar: v('flatItemsScaleWithStar') as bool,
    );
    t.validate();
    return t;
  }

  Map<String, dynamic> toJson() => {
        'handSize': handSize,
        'handSizePerUpgradedLetter': handSizePerUpgradedLetter,
        'maxHandSize': maxHandSize,
        'shopSize': shopSize,
        'minWordLength': minWordLength,
        'noRepeatWords': noRepeatWords,
        'starters': starters,
        'randomStarters': randomStarters,
        'starterValue': starterValue,
        'startingCoins': startingCoins,
        'rerollCost': rerollCost,
        'stipendByRound': stipendByRound,
        'interestStep': interestStep,
        'interestCap': interestCap,
        'interestPerStep': interestPerStep,
        'loserBonus': loserBonus,
        'maxPlayers': maxPlayers,
        'startingHp': startingHp,
        'startingHpByPlayers': {
          for (final e in startingHpByPlayers.entries) '${e.key}': e.value,
        },
        'poolScaleByPlayers': {
          for (final e in poolScaleByPlayers.entries) '${e.key}': e.value,
        },
        'secondPlaceDamageShare': secondPlaceDamageShare,
        'damageShareRounding': damageShareRounding.name,
        'marginBonusAppliesTo': marginBonusAppliesTo.name,
        'damageByRound': damageByRound,
        'damageGrowthAfterSchedule': damageGrowthAfterSchedule,
        'marginBonuses': marginBonuses.map((e) => e.toJson()).toList(),
        'marginMinDifference': marginMinDifference,
        'marginPassScore': marginPassScore,
        'lengthMultipliers': lengthMultipliers.map((e) => e.toJson()).toList(),
        'maxExtraDraw': maxExtraDraw,
        'maxDraw': maxDraw,
        'sellRefundSameTurn': sellRefundSameTurn,
        'sellRefund': sellRefund,
        'draftRounds': draftRounds,
        'draftSize': draftSize,
        'oneOfEachItemPerTile': oneOfEachItemPerTile,
        'shopItemFromRound': shopItemFromRound,
        'shopItemCost': shopItemCost,
        'vowels': vowels,
        'copiesToFuse': copiesToFuse,
        'stars': stars.map((e) => e.toJson()).toList(),
        'rarities': rarities.map((e) => e.toJson()).toList(),
        'shopOdds': shopOdds.map((e) => e.toJson()).toList(),
        'ownedLetterWeight': ownedLetterWeight,
        'favourFromNextTurn': favourFromNextTurn,
        'topStarLeavesShop': topStarLeavesShop,
        'topStarRemovesStarter': topStarRemovesStarter,
        'flatItemsScaleWithStar': flatItemsScaleWithStar,
      };

  /// Throws [FormatException] if the tuning is internally inconsistent.
  void validate() {
    void check(bool ok, String message) {
      if (!ok) throw FormatException('tuning.json: $message');
    }

    check(handSize > 0, 'handSize must be positive');
    check(maxPlayers >= 2, 'maxPlayers must be at least 2');
    check(secondPlaceDamageShare >= 0 && secondPlaceDamageShare <= 1,
        'secondPlaceDamageShare must be between 0 and 1');
    check(poolScaleByPlayers.values.every((x) => x > 0),
        'poolScaleByPlayers entries must be positive');
    check(maxHandSize >= handSize, 'maxHandSize must be at least handSize');
    check(maxDraw >= maxHandSize, 'maxDraw must be at least maxHandSize');
    check(maxExtraDraw >= 0, 'maxExtraDraw must not be negative');
    check(handSizePerUpgradedLetter >= 0,
        'handSizePerUpgradedLetter must not be negative');
    check(stars.isNotEmpty, 'stars must not be empty');
    check(rarities.isNotEmpty, 'rarities must not be empty');
    check(copiesToFuse.length >= stars.length - 1,
        'copiesToFuse needs one entry per star above the first');
    check(copiesToFuse.every((n) => n >= 2), 'copiesToFuse entries must be at least 2');
    check(ownedLetterWeight > 0, 'ownedLetterWeight must be positive');
    check(stipendByRound.isNotEmpty, 'stipendByRound must not be empty');
    check(damageByRound.isNotEmpty, 'damageByRound must not be empty');
    check(lengthMultipliers.isNotEmpty, 'lengthMultipliers must not be empty');
    check(shopOdds.isNotEmpty && shopOdds.first.fromRound <= 1,
        'shopOdds must start at round 1');
    for (final o in shopOdds) {
      check(o.weights.length == rarities.length,
          'shopOdds weights must have one entry per rarity');
    }
    final seen = <String>{};
    for (final r in rarities) {
      for (final ch in r.letters.split('')) {
        check(seen.add(ch), 'letter $ch appears in more than one rarity');
      }
    }
  }

  // ---------------------------------------------------------------- lookups

  /// Stipend for a 1-based round; the last entry repeats.
  int stipendForRound(int round) =>
      stipendByRound[(round - 1).clamp(0, stipendByRound.length - 1)];

  /// Base damage for a 1-based round; grows past the end of the schedule.
  int damageForRound(int round) {
    if (round <= damageByRound.length) return damageByRound[round - 1];
    final extraRounds = round - damageByRound.length;
    return damageByRound.last + extraRounds * damageGrowthAfterSchedule;
  }

  /// Starting HP in a game of [players] players.
  int startingHpFor(int players) => startingHpByPlayers[players] ?? startingHp;

  /// Copies of each letter of [rarity] in the shared supply of a game of
  /// [players] players.
  int poolCopiesFor(RarityDef rarity, int players) =>
      (rarity.poolCopies * (poolScaleByPlayers[players] ?? 1)).round();

  /// The round's damage, without any margin bonus, for a player whom
  /// [beaters] of the other players outscored in a game of [players]
  /// players: nothing for the best score, all of [damageForRound] when
  /// every other player scored more, and [secondPlaceDamageShare] of it in
  /// between. With two players that is all or nothing.
  int damageShareForRound(int round, int beaters, int players) {
    if (beaters <= 0) return 0;
    final full = damageForRound(round);
    if (beaters >= players - 1) return full;
    // A hair's allowance, so that 0.3 of 10 is 3 and not just over it,
    // and a third written as 0.3333 is a third.
    const hair = 1e-3;
    final share = full * secondPlaceDamageShare;
    return switch (damageShareRounding) {
      Rounding.nearest => (share + hair).round(),
      Rounding.up => (share - hair).ceil(),
      Rounding.down => (share + hair).floor(),
    };
  }

  /// HP each player loses in [round] for the scores [totals] (by player
  /// index), and the part of it that is a margin bonus. Everyone but the
  /// best score loses HP: the round's damage for the lowest score and a
  /// share of it in between ([damageShareForRound]), plus a margin bonus measured
  /// against the best score ([marginBonusAppliesTo] says for whom).
  ({List<int> losses, List<int> bonuses}) roundLosses(
      int round, List<int> totals) {
    final count = totals.length;
    final losses = List.filled(count, 0), bonuses = List.filled(count, 0);
    if (count == 0) return (losses: losses, bonuses: bonuses);
    final best = totals.reduce((a, b) => a > b ? a : b);
    final lowest = totals.reduce((a, b) => a < b ? a : b);
    for (var i = 0; i < count; i++) {
      final beaters = totals.where((x) => x > totals[i]).length;
      if (beaters == 0) continue;
      final lastOnly = marginBonusAppliesTo == MarginScope.last;
      bonuses[i] =
          lastOnly && totals[i] > lowest ? 0 : marginBonusFor(best, totals[i]);
      losses[i] = damageShareForRound(round, beaters, count) + bonuses[i];
    }
    return (losses: losses, bonuses: bonuses);
  }

  /// Damage dealt in [round] to a loser who scored [loserScore] against
  /// [winnerScore]: the round's base damage plus the best margin bonus met.
  int damage(int round, int winnerScore, int loserScore) =>
      damageForRound(round) + marginBonusFor(winnerScore, loserScore);

  /// The extra damage for winning by a wide margin: the best margin bonus
  /// met, if the lead is also at least [marginMinDifference] points.
  int marginBonusFor(int winnerScore, int loserScore) =>
      marginTierFor(winnerScore, loserScore)?.bonus ?? 0;

  /// The margin bonus that applies to these scores (the one with the most
  /// extra damage among those met), or null if none does. A loser's score
  /// below [marginPassScore] (a pass) counts as that score.
  MarginBonus? marginTierFor(int winnerScore, int loserScore) {
    final loser = marginScoreOf(loserScore);
    if (winnerScore - loser < marginMinDifference) return null;
    MarginBonus? best;
    for (final m in marginBonuses) {
      final met = loser <= 0 ? winnerScore > 0 : winnerScore >= m.ratio * loser;
      if (met && m.bonus > (best?.bonus ?? 0)) best = m;
    }
    return best;
  }

  /// Coins for selling an item from the item tray: the shop's price for
  /// an item ([shopItemCost]; a drafted item counts as that too), in full
  /// for an item bought this turn ([sellRefundSameTurn]), else at
  /// [sellRefund], rounded down. The same rule as for a tile.
  int itemSellValue({required bool boughtThisTurn}) =>
      (shopItemCost * (boughtThisTurn ? sellRefundSameTurn : sellRefund))
          .floor();

  /// What a loser's score counts as when the margin bonus is worked out:
  /// the score, or [marginPassScore] if that is more.
  int marginScoreOf(int loserScore) =>
      loserScore < marginPassScore ? marginPassScore : loserScore;

  /// Whether a loser's score counts as more than it is for the margin bonus
  /// (a pass, with [marginPassScore] above 0).
  bool marginCountsPass(int loserScore) => loserScore < marginPassScore;

  /// How big a win these scores are: 0 if no margin bonus applies, 1 for
  /// the smallest bonus, 2 for the next, and so on.
  int marginLevelFor(int winnerScore, int loserScore) {
    final tier = marginTierFor(winnerScore, loserScore);
    if (tier == null) return 0;
    return marginBonuses.where((m) => m.bonus <= tier.bonus).length;
  }

  /// Tiles drawn each turn by a player who has [upgradedLetters] different
  /// letters owned at Silver or above.
  int handSizeFor(int upgradedLetters) =>
      (handSize + handSizePerUpgradedLetter * upgradedLetters)
          .clamp(handSize, maxHandSize);

  /// Tiles drawn in a turn by a player whose tile draw is [tileDraw] and
  /// whose items add [extra] tiles: the extra tiles count up to
  /// [maxExtraDraw], and the whole draw up to [maxDraw].
  int drawCountFor(int tileDraw, int extra) {
    final want = tileDraw + extra.clamp(0, maxExtraDraw);
    return want > maxDraw ? maxDraw : want;
  }

  /// The most tiles a hand can hold.
  int get maxTilesInHand => maxDraw;

  /// Word multiplier for a word of [length] letters.
  double lengthMultiplierFor(int length) {
    var result = 1.0;
    for (final lm in lengthMultipliers) {
      if (length >= lm.minLength) result = lm.multiplier;
    }
    return result;
  }

  /// The share of shop letters of each rarity in a 1-based round, in
  /// whole percent (from [shopWeightsForRound]).
  List<int> shopPercentForRound(int round) {
    final w = shopWeightsForRound(round);
    final total = w.fold<num>(0, (a, b) => a + b);
    return [for (final x in w) total == 0 ? 0 : (100 * x / total).round()];
  }

  /// Rarity weights for a 1-based round.
  List<num> shopWeightsForRound(int round) {
    var result = shopOdds.first.weights;
    for (final o in shopOdds) {
      if (round >= o.fromRound) result = o.weights;
    }
    return result;
  }

  /// True when letters other than the commonest rarity make up more of the
  /// shop in the last odds row than in the first.
  bool get rarerLettersRise {
    double rarer(List<num> w) {
      final total = w.fold<num>(0, (a, x) => a + x);
      return total <= 0 ? 0 : 1 - w.first / total;
    }

    return rarer(shopOdds.last.weights) > rarer(shopOdds.first.weights);
  }

  /// Rarity index for a shop letter, or -1 if the letter is not in the shop.
  int rarityIndexOf(String letter) {
    final up = letter.toUpperCase();
    for (var r = 0; r < rarities.length; r++) {
      if (rarities[r].letters.contains(up)) return r;
    }
    return -1;
  }

  /// Highest star index (0-based).
  int get maxStar => stars.length - 1;

  /// Identical tiles of [star] that fuse into one tile of the next star.
  int fuseCount(int star) =>
      copiesToFuse[star.clamp(0, copiesToFuse.length - 1)];

  /// First-star copies one tile of [star] is made from (1, 3, 6 by default).
  int copiesInStar(int star) {
    var n = 1;
    for (var s = 0; s < star; s++) {
      n *= fuseCount(s);
    }
    return n;
  }
}
