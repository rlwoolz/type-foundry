/// Computer players: the app's computer opponent (difficulty levels in
/// `assets/config/bots.json`, see [BotConfig]), the balance simulator
/// (`tool/simulate.dart`), the shop-odds tool and tests.
///
/// A bot shops by a [ShopPolicy], attaches each item to its most valuable
/// tile with a free slot, spells the best word it can find within its
/// [SpellingSkill], uses swaps on tiles its best word leaves out, and drafts
/// at random (so item win rates are not skewed by how bots pick) or, for
/// the strongest levels, by a preference list.
library;

import 'game_engine.dart';
import 'item.dart';
import 'player_state.dart';
import 'rng.dart';
import 'scoring.dart';
import 'tile.dart';
import 'tuning.dart';
import 'word_finder.dart';

/// How a bot spends its coins in the shop.
class ShopPolicy {
  const ShopPolicy(this.name, this.describe,
      {required this.reserve,
      required this.newPerTurn,
      required this.maxRerolls,
      this.focus = false,
      this.spread = false,
      this.goForGoldAt,
      this.pairsOnly = false,
      this.newMaxRarity,
      this.maxLetters,
      this.rerollReserve,
      this.itemReserve});

  /// Buys a letter it does not own only when the shop shows two or more
  /// copies of it at once (and then buys them all).
  final bool pairsOnly;

  /// Buys a letter it does not own only up to this rarity (index into
  /// [Tuning.rarities]); null: any.
  final int? newMaxRarity;

  /// Letters (not yet at the top star) it collects at once at most; null:
  /// no limit.
  final int? maxLetters;

  /// Coins kept back when rerolling; null: [reserve].
  final int Function(Tuning t)? rerollReserve;

  /// Coins kept back when buying the item for sale; null: [reserve].
  final int Function(Tuning t)? itemReserve;

  final String name;
  final String describe;

  /// While its hand can still grow (see [Tuning.handSizeFor]), buys more
  /// copies only of letters it owns that are not Silver yet, to make a
  /// Silver of as many different letters as it can.
  final bool spread;

  /// Once it owns this many first-star copies' worth of one letter, it
  /// behaves like a chaser for that letter (all coins, unlimited rerolls).
  final int Function(Tuning t)? goForGoldAt;

  /// Chases a single letter (its most-owned one) instead of every letter it
  /// owns, and buys new letters only until it has one to chase.
  final bool focus;

  /// Coins kept back for interest (ignored to forge a Silver or Gold).
  final int Function(Tuning t) reserve;

  /// Letters it does not own yet that it buys per turn.
  final int newPerTurn;

  /// Rerolls per turn at most.
  final int maxRerolls;
}

/// "As many as it can afford".
const _unlimited = 1 << 20;

final List<ShopPolicy> shopPolicies = [
  ShopPolicy('saver', 'keeps max interest, 1 reroll a turn',
      reserve: (t) => t.interestStep * t.interestCap,
      newPerTurn: 1,
      maxRerolls: 1),
  ShopPolicy('balanced', 'keeps 1 interest step, 2 rerolls a turn',
      reserve: (t) => t.interestStep, newPerTurn: 1, maxRerolls: 2),
  ShopPolicy('roller', 'spends everything, rerolls until broke',
      reserve: (t) => 0, newPerTurn: 1, maxRerolls: _unlimited),
  ShopPolicy('opportunist', 'balanced, all in once it has a Silver + 1 more',
      reserve: (t) => t.interestStep,
      newPerTurn: 1,
      maxRerolls: 2,
      goForGoldAt: (t) => t.copiesInStar(1) + 1),
  ShopPolicy('chaser', 'picks one letter, spends everything chasing it',
      reserve: (t) => 0,
      newPerTurn: 1,
      maxRerolls: _unlimited,
      focus: true),
  ShopPolicy('collector', 'balanced, but Silvers many letters to grow its hand',
      reserve: (t) => t.interestStep,
      newPerTurn: 2,
      maxRerolls: 2,
      spread: true),
  // The two styles below keep the bag small: few different letters, so
  // few single tiles that never become a Silver (DESIGN.md 3.20).
  ShopPolicy('focused', 'balanced, but collects at most 4 letters at once',
      reserve: (t) => t.interestStep,
      newPerTurn: 1,
      maxRerolls: 2,
      maxLetters: 4),
  ShopPolicy(
      'patient',
      'collects 3 cheap letters, each started from a pair in the shop; '
          'rerolls and buys items only with coins above full interest',
      reserve: (t) => 0,
      newPerTurn: 1,
      maxRerolls: _unlimited,
      pairsOnly: true,
      newMaxRarity: 1,
      maxLetters: 3,
      rerollReserve: (t) => t.interestStep * t.interestCap,
      itemReserve: (t) => t.interestStep * t.interestCap),
];

ShopPolicy shopPolicyNamed(String name) => shopPolicies.firstWhere(
    (p) => p.name == name,
    orElse: () => throw ArgumentError('Unknown shop policy "$name"'));

/// How well a bot spells. [perfect] finds the best-scoring word every time.
class SpellingSkill {
  const SpellingSkill({this.vocabulary = 1.0, this.sight = 1.0});

  static const perfect = SpellingSkill();

  /// Share of the word list the bot knows, most common words first: 0.3
  /// knows only the commonest 30% of words (see [WordFinder.commonSpan]).
  final double vocabulary;

  /// Chance of spotting a word it knows, per letter beyond the minimum word
  /// length: shortest words are always seen, one letter longer with chance
  /// [sight], two letters longer [sight]², and so on. Rolled every turn, so
  /// long words are found now and then rather than never.
  final double sight;

  @override
  String toString() => 'vocabulary $vocabulary, sight $sight';
}

/// One difficulty of computer opponent.
class BotLevel {
  const BotLevel({
    required this.skill,
    required this.policies,
    this.draftsBest = false,
  });

  /// Reads one entry of bots.json `levels`. Defaults: a perfect speller
  /// with the balanced shop policy, drafting at random.
  factory BotLevel.fromJson(Map<String, dynamic> j) => BotLevel(
        skill: SpellingSkill(
          vocabulary: ((j['vocabulary'] ?? 1.0) as num).toDouble(),
          sight: ((j['sight'] ?? 1.0) as num).toDouble(),
        ),
        policies: [
          for (final name in (j['policies'] ?? const ['balanced']) as List)
            shopPolicyNamed(name as String),
        ],
        draftsBest: j['draft'] == 'best',
      );

  final SpellingSkill skill;

  /// Shop policies; each game the bot plays one of them.
  final List<ShopPolicy> policies;

  /// Drafts by [BotConfig.draftOrder] instead of at random.
  final bool draftsBest;
}

/// The computer opponent's difficulty levels (`assets/config/bots.json`).
class BotConfig {
  const BotConfig({
    required this.levels,
    this.draftOrder = const [],
    this.defaultLevel = 1,
  });

  factory BotConfig.fromJson(Map<String, dynamic> j) => BotConfig(
        levels: [
          for (final l in j['levels'] as List)
            BotLevel.fromJson(Map<String, dynamic>.from(l as Map)),
        ],
        draftOrder: List<String>.from((j['draftOrder'] ?? const []) as List),
        defaultLevel: (j['defaultLevel'] ?? 1) as int,
      );

  /// Easiest first: level 1 is `levels[0]`.
  final List<BotLevel> levels;

  /// Item ids, the one a [BotLevel.draftsBest] bot takes most gladly first.
  final List<String> draftOrder;

  /// The level offered first (1-based).
  final int defaultLevel;

  /// The bot for difficulty [level] (1-based). [seed] fixes its shop policy
  /// and the words it knows.
  Bot botFor(int level, {WordFinder? finder, int seed = 0}) {
    final l = levels[(level - 1).clamp(0, levels.length - 1)];
    return Bot(
      policy: l.policies[Rng(seed).nextInt(l.policies.length)],
      finder: finder,
      skill: l.skill,
      seed: seed,
      draftOrder: l.draftsBest ? draftOrder : null,
    );
  }
}

/// What a bot did, for the simulator's statistics. Rounds are 1-based.
class BotStats {
  /// Round of each Silver and each Gold made.
  final List<int> silverRounds = [];
  final List<int> goldRounds = [];

  /// Each letter bought and the round it was first bought.
  final Map<String, int> lettersBought = {};

  /// Each letter made Silver and the round of its first Silver.
  final Map<String, int> firstSilver = {};

  /// Each letter made Gold and the round of its first Gold.
  final Map<String, int> firstGold = {};

  /// Every letter bought: the round, the letter and the coins paid.
  final List<(int, String, int)> letterBuys = [];

  /// Every bought tile in a hand at spelling time: the round, the letter
  /// and the star (0 plain, 1 Silver, 2 Gold).
  final List<(int, String, int)> drawn = [];

  /// Items drafted, with the round of the draft (after that round's
  /// showdown).
  final List<(String, int)> itemsDrafted = [];

  /// Items bought in the shop, with the round.
  final List<(String, int)> itemsBought = [];

  /// Each turn's round and hand size (without extra draws).
  final List<(int, int)> hands = [];

  /// Coins spent on letters and on rerolls, by round.
  final Map<int, int> letterCoins = {};
  final Map<int, int> rerollCoins = {};

  int bought = 0;
  int rerolls = 0;
  int swaps = 0;
  int startersRemoved = 0;
}

/// A word a bot could play: which hand tiles, in order, as which letters.
class Play {
  const Play({
    required this.tiles,
    required this.word,
    required this.playAs,
    required this.score,
    required this.value,
  });

  final List<Tile> tiles;
  final String word;

  /// Letters chosen for tiles played as another letter, by tile id.
  final Map<int, String> playAs;

  /// Score without chance effects (as the spelling preview shows it).
  final int score;

  /// What the bot thinks it is worth: [score] plus coins and next-turn
  /// effects at [Bot.coinValue] points per coin.
  final double value;
}

class Bot {
  Bot({
    required this.policy,
    this.finder,
    this.skill = SpellingSkill.perfect,
    int seed = 0,
    this.coinValue = 0.5,
    this.maxArrangements = 24,
    this.draftOrder,
    this.removesStarters = true,
  })  : _rng = Rng(seed),
        _vocabularySeed = seed & 0x3FFFFFFF;

  final ShopPolicy policy;

  /// Item ids in the order this bot prefers them in a draft; null drafts at
  /// random.
  final List<String>? draftOrder;

  /// Whether it removes a starting tile when a Gold lets it (false: it
  /// keeps them all; for simulator studies).
  final bool removesStarters;

  /// Anagram index of the word list; without one the bot always passes.
  final WordFinder? finder;
  final SpellingSkill skill;

  /// Points a coin (or a free reroll's worth of coins) is worth to the bot
  /// when choosing between words.
  final double coinValue;

  /// Tile arrangements tried per word at most (tiles that are alike count
  /// once).
  final int maxArrangements;

  final Rng _rng;
  final int _vocabularySeed;
  final BotStats stats = BotStats();

  // ---------------------------------------------------------------- shop

  /// The active player's shop phase: buy, reroll, lock, attach items. Does
  /// not end the shop.
  void shop(GameEngine e) {
    final p = e.state.activePlayer;
    final t = e.t;
    final goal = _target(e, p);
    final allIn = policy.goForGoldAt != null &&
        goal != null &&
        goal.$2 >= policy.goForGoldAt!(t);
    final focus = policy.focus || allIn;
    final reserve = allIn ? 0 : policy.reserve(t);
    final maxRerolls = allIn ? _unlimited : policy.maxRerolls;
    var newBought = 0, rerolls = 0;
    bool spreading() => policy.spread && e.handSizeOf(p) < t.maxHandSize;
    bool wanted(String letter) => focus
        ? letter == _target(e, p)?.$1
        : _owns(p, letter) &&
            !(spreading() && p.lettersAtStar(1).contains(letter));
    int newAllowed() => focus && _target(e, p) != null ? 0 : policy.newPerTurn;
    final rerollReserve = allIn ? 0 : (policy.rerollReserve ?? policy.reserve)(t);
    final itemReserve = allIn ? 0 : (policy.itemReserve ?? policy.reserve)(t);
    // Whether a letter it does not own suits the policy.
    bool newOk(Tile x) {
      if (policy.newMaxRarity != null && x.rarity > policy.newMaxRarity!) {
        return false;
      }
      if (policy.pairsOnly &&
          p.shop.where((y) => y?.letter == x.letter).length < 2) {
        return false;
      }
      final most = policy.maxLetters;
      if (most != null) {
        final top = t.copiesInStar(t.maxStar);
        final worth = <String, int>{};
        for (final y in p.ownedTiles) {
          if (!y.isStarter) {
            worth[y.letter] = (worth[y.letter] ?? 0) + e.copiesIn(y);
          }
        }
        if (worth.values.where((w) => w < top).length >= most) return false;
      }
      return true;
    }

    bool tryBuy(int slot) {
      final letter = p.shop[slot]?.letter;
      final coins = p.coins;
      if (letter == null || e.buy(slot) != null) return false;
      stats.bought++;
      stats.letterCoins.update(e.state.round, (c) => c + coins - p.coins,
          ifAbsent: () => coins - p.coins);
      stats.lettersBought.putIfAbsent(letter, () => e.state.round);
      stats.letterBuys.add((e.state.round, letter, coins - p.coins));
      for (final f in e.lastFused) {
        if (f.star == 1) {
          stats.silverRounds.add(e.state.round);
          stats.firstSilver.putIfAbsent(f.letter, () => e.state.round);
        }
        if (f.star == 2) {
          stats.goldRounds.add(e.state.round);
          stats.firstGold.putIfAbsent(f.letter, () => e.state.round);
        }
      }
      return true;
    }

    while (true) {
      var boughtAny = false;
      for (var i = 0; i < p.shop.length; i++) {
        final x = p.shop[i];
        if (x == null) continue;
        final cost = e.costOf(x);
        if (e.wouldFuse(i)) {
          boughtAny |= tryBuy(i);
        } else if (wanted(x.letter)) {
          if (p.coins - cost >= reserve) boughtAny |= tryBuy(i);
        } else if (!_owns(p, x.letter) &&
            newBought < newAllowed() &&
            newOk(x) &&
            p.coins - cost >= reserve) {
          if (tryBuy(i)) {
            newBought++;
            boughtAny = true;
          }
        }
      }
      if (boughtAny) continue;
      // The item for sale comes before a reroll (which would change it),
      // except for a bot chasing one letter.
      if (!focus && _buyShopItem(e, itemReserve)) continue;
      final canReroll =
          p.freeRerolls > 0 || p.coins - t.rerollCost >= rerollReserve;
      final coins = p.coins;
      if (rerolls < maxRerolls && canReroll && e.reroll() == null) {
        rerolls++;
        stats.rerolls++;
        stats.rerollCoins.update(e.state.round, (c) => c + coins - p.coins,
            ifAbsent: () => coins - p.coins);
        continue;
      }
      break;
    }
    _buyShopItem(e, itemReserve);

    while (removesStarters && p.starterRemovals > 0) {
      final starter = _starterToRemove(e, p);
      if (starter == null || e.removeStarter(starter.id) != null) break;
      stats.startersRemoved++;
    }

    // Lock to keep a letter that would forge a tile but costs too much this turn.
    final wantLock = [for (var i = 0; i < p.shop.length; i++) e.wouldFuse(i)]
        .any((x) => x);
    if (wantLock != p.shopLocked) e.toggleLock();

    attachItems(e);
  }

  /// Buys the item the shop offers if that leaves [reserve] coins and some
  /// tile can take it (counting items already waiting in the tray).
  bool _buyShopItem(GameEngine e, int reserve) {
    final p = e.state.activePlayer;
    final item = p.shopItem;
    if (item == null || p.coins - e.t.shopItemCost < reserve) return false;
    final room = p.ownedTiles.where((x) => e.attachRefusal(item, x) == null);
    final freeSlots = room.fold<int>(
        0, (n, x) => n + x.itemSlots(e.t) - x.items.length);
    if (freeSlots <= p.itemTray.length || e.buyItem() != null) return false;
    stats.itemsBought.add((item, e.state.round));
    return true;
  }

  /// Attaches every tray item to the tile that suits it best (see
  /// [_attachWish]).
  void attachItems(GameEngine e) {
    final p = e.state.activePlayer;
    for (final id in List.of(p.itemTray)) {
      final d = e.itemDefs[id];
      Tile? best;
      (bool, num)? bestWish;
      for (final x in p.ownedTiles) {
        if (e.attachRefusal(id, x) != null) continue;
        final wish = _attachWish(e, p, d, x);
        if (bestWish == null ||
            (wish.$1 && !bestWish.$1) ||
            (wish.$1 == bestWish.$1 && wish.$2 > bestWish.$2)) {
          best = x;
          bestWish = wish;
        }
      }
      if (best != null) e.attachItem(id, best.id);
    }
  }

  /// How well item [d] suits tile [x]: tiles with the first part true come
  /// first, then the higher second part. Most items go on the most valuable
  /// tile. Items that help a neighbour or take from one (Arrow, Ligature)
  /// go on the least valuable, so big tiles can sit beside it. Twin items
  /// prefer a letter
  /// the player owns twice; Bridge prefers a consonant.
  (bool, num) _attachWish(
      GameEngine e, PlayerState p, ItemDef? d, Tile x) {
    final value = x.baseValue(e.t);
    return switch (d?.effect) {
      EffectKind.nextTileMultiplier ||
      EffectKind.copyBestNeighbour ||
      EffectKind.addBestNeighbour ||
      EffectKind.addNeighbours =>
        (false, -value),
      EffectKind.pairTileMultiplier ||
      EffectKind.pairFlat ||
      EffectKind.pairWordMultiplier =>
        (p.ownedTiles.any((y) => y.id != x.id && y.letter == x.letter), value),
      EffectKind.betweenVowelsMultiplier => (!e.t.isVowel(x.letter), value),
      _ => (false, value),
    };
  }

  // --------------------------------------------------------------- spell

  /// The active player's spell phase: use swaps, then play the best word
  /// found, or pass. Returns the word played, or null for a pass.
  Play? spell(GameEngine e) {
    final p = e.state.activePlayer;
    stats.hands.add((e.state.round, e.handSizeOf(p)));
    while (p.swaps > 0) {
      final used = {for (final x in bestPlay(e)?.tiles ?? const <Tile>[]) x.id};
      final spare = p.hand.where((x) => !used.contains(x.id)).toList();
      if (spare.isEmpty) break;
      spare.sort((a, b) => a.baseValue(e.t) - b.baseValue(e.t));
      if (e.swapTile(spare.first.id) != null) break;
      stats.swaps++;
    }
    for (final x in p.hand) {
      if (!x.isStarter) stats.drawn.add((e.state.round, x.letter, x.star));
    }
    final play = bestPlay(e);
    if (play == null ||
        e.submitWord([for (final x in play.tiles) x.id], playAs: play.playAs) !=
            null) {
      e.pass();
      return null;
    }
    return play;
  }

  /// The most valuable word this bot can see in the active player's hand
  /// this turn, or null if it sees none.
  Play? bestPlay(GameEngine e) {
    final finder = this.finder;
    if (finder == null) return null;
    final t = e.t;
    final p = e.state.activePlayer;
    final hand = p.hand;
    final minLength = t.minWordLength;
    final letters = [for (final x in hand) x.letter + e.wildLetters(x)];

    // Every multiset of letters the hand can make, as an anagram key.
    final keys = <String>{};
    for (var mask = 1; mask < (1 << hand.length); mask++) {
      final picked = [
        for (var i = 0; i < hand.length; i++)
          if (mask & (1 << i) != 0) letters[i]
      ];
      if (picked.length < minLength) continue;
      _keys(picked, 0, <int>[], keys);
    }

    final seen = <String>{};
    Play? best;
    for (final key in keys) {
      for (final word in finder.wordsFor(key)) {
        if (!seen.add(word)) continue;
        if (t.noRepeatWords && p.wordsPlayed.contains(word.toLowerCase())) {
          continue;
        }
        if (!_knows(word) || !_spots(word.length - minLength)) continue;
        final play = _bestArrangement(e, hand, letters, word);
        if (play != null && (best == null || play.value > best.value)) {
          best = play;
        }
      }
    }
    return best;
  }

  /// Adds the anagram keys of [picked] (each entry: the letters one tile
  /// may be played as) to [keys].
  static void _keys(
      List<String> picked, int k, List<int> acc, Set<String> keys) {
    if (k == picked.length) {
      keys.add(String.fromCharCodes(List.of(acc)..sort()));
      return;
    }
    final options = picked[k];
    for (var j = 0; j < options.length; j++) {
      acc.add(options.codeUnitAt(j));
      _keys(picked, k + 1, acc, keys);
      acc.removeLast();
    }
  }

  /// The best way to lay [word] out of [hand] (which tile in which place),
  /// where [letters] lists what each hand tile may be played as.
  Play? _bestArrangement(
      GameEngine e, List<Tile> hand, List<String> letters, String word) {
    final n = word.length;
    final chosen = List<Tile?>.filled(n, null);
    final used = List<bool>.filled(hand.length, false);
    var tries = 0;
    Play? best;

    void place(int pos) {
      if (tries >= maxArrangements) return;
      if (pos == n) {
        tries++;
        final play = _evaluate(e, [for (final x in chosen) x!], word);
        if (best == null || play.value > best!.value) best = play;
        return;
      }
      final ch = word[pos];
      final alike = <String>{};
      for (var i = 0; i < hand.length; i++) {
        if (used[i] || !letters[i].contains(ch)) continue;
        final x = hand[i];
        // Identical tiles give identical scores: try one of them.
        if (!alike.add('${x.kind.name}${x.letter}${x.star}${x.items}')) continue;
        used[i] = true;
        chosen[pos] = x;
        place(pos + 1);
        used[i] = false;
      }
    }

    place(0);
    return best;
  }

  Play _evaluate(GameEngine e, List<Tile> tiles, String word) {
    final score = scoreWord(tiles, word, e.t, items: e.itemDefs).total;
    final fx = playedEffects(tiles, e.itemDefs);
    final value = score +
        coinValue *
            (fx.coins +
                fx.freeRerolls * e.t.rerollCost +
                fx.extraDraw +
                fx.swaps);
    return Play(
      tiles: tiles,
      word: word,
      playAs: {
        for (var i = 0; i < tiles.length; i++)
          if (tiles[i].letter != word[i]) tiles[i].id: word[i],
      },
      score: score,
      value: value,
    );
  }

  /// True if the word is in this bot's share of the word list, most common
  /// words first (see [WordFinder.commonSpan]). Within a group of equally
  /// common words, which ones it knows is fixed per bot: a hash of the word
  /// and the bot's seed.
  bool _knows(String word) {
    if (skill.vocabulary >= 1) return true;
    final (start, share) = finder!.commonSpan(word);
    if (start >= skill.vocabulary) return false;
    if (start + share <= skill.vocabulary) return true;
    var h = _vocabularySeed;
    for (final c in word.codeUnits) {
      h = (h * 33 + c) & 0x3FFFFFFF;
    }
    return start + share * Rng(h).nextDouble() < skill.vocabulary;
  }

  /// Rolls whether a known word [extra] letters longer than the shortest
  /// allowed is spotted this turn.
  bool _spots(int extra) {
    if (skill.sight >= 1 || extra <= 0) return true;
    var chance = 1.0;
    for (var i = 0; i < extra; i++) {
      chance *= skill.sight;
    }
    return _rng.nextDouble() < chance;
  }

  // --------------------------------------------------------------- draft

  /// The item this bot takes when it is its pick: the first of
  /// [draftOrder] on offer, else a random one.
  String pickDraft(GameEngine e) {
    final remaining = e.state.draft!.remaining;
    final id = draftOrder?.firstWhere(remaining.contains,
            orElse: () => remaining[_rng.nextInt(remaining.length)]) ??
        remaining[_rng.nextInt(remaining.length)];
    stats.itemsDrafted.add((id, e.state.round));
    return id;
  }

  // ------------------------------------------------------------- helpers

  /// True if the player owns any shop tile of [letter], at any star.
  static bool _owns(PlayerState p, String letter) =>
      p.ownedTiles.any((x) => !x.isStarter && x.letter == letter);

  /// The starter a bot removes when it may: the one whose letter it has the
  /// most tiles of, then the one listed last among [Tuning.starters] and
  /// [Tuning.randomStarterPool] (the consonants, with the default lists).
  static Tile? _starterToRemove(GameEngine e, PlayerState p) {
    final starters = [...e.t.starters, ...e.t.randomStarterPool];
    int rank(Tile x) =>
        p.ownedTiles.where((y) => y.letter == x.letter).length *
            starters.length +
        starters.indexOf(x.letter);
    Tile? best;
    for (final x in p.ownedTiles) {
      if (x.isStarter && (best == null || rank(x) > rank(best))) best = x;
    }
    return best;
  }

  /// The letter the player owns the most first-star copies' worth of (not
  /// counting letters already at the top star), and that worth.
  static (String, int)? _target(GameEngine e, PlayerState p) {
    final top = e.t.copiesInStar(e.t.maxStar);
    final worth = <String, int>{};
    for (final x in p.ownedTiles) {
      if (!x.isStarter) worth[x.letter] = (worth[x.letter] ?? 0) + e.copiesIn(x);
    }
    worth.removeWhere((_, w) => w >= top);
    if (worth.isEmpty) return null;
    final best =
        (worth.entries.toList()..sort((a, b) => b.value - a.value)).first;
    return (best.key, best.value);
  }
}
