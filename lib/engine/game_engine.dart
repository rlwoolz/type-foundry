import 'dictionary.dart';
import 'game_state.dart';
import 'item.dart';
import 'merge.dart';
import 'player_state.dart';
import 'pool.dart';
import 'rng.dart';
import 'scoring.dart';
import 'tile.dart';
import 'tuning.dart';

/// Why an action was refused. A refused action leaves the state untouched.
enum Failure {
  wrongPhase,
  tileNotInHand,
  duplicateTile,
  tooShort,
  notAWord,
  alreadyPlayed,
  notEnoughCoins,
  benchFull,
  emptySlot,
  tileNotFound,
  cannotSellStarter,
}

/// Live status of a word being built.
enum WordStatus { empty, tooShort, notAWord, alreadyPlayed, ok }

class WordCheck {
  const WordCheck(this.status, this.word, this.preview);

  final WordStatus status;

  /// Upper-case word spelled by the chosen tiles.
  final String word;

  /// Score the word would get, when [status] is ok.
  final ScoreBreakdown? preview;

  bool get isOk => status == WordStatus.ok;
}

/// All game rules. Actions check the phase and inputs first and return a
/// [Failure] without changing anything if refused, or null on success, in
/// which case [state] has been updated in place.
class GameEngine {
  GameEngine(this.state, {required this.dictionary, this.items = const []});

  final GameState state;
  final Dictionary dictionary;
  final List<ItemDef> items;

  /// Tiles created by fuses during the last successful [buy] (for the UI).
  List<Tile> lastFused = const [];

  Tuning get t => state.tuning;
  Rng get rng => state.rng;
  Pool get pool => state.pool;

  // ------------------------------------------------------------- new game

  static GameState newGame({
    required Tuning tuning,
    required int seed,
    required List<String> names,
  }) {
    final rng = Rng(seed);
    var nextId = 0;
    final players = <PlayerState>[];
    for (final name in names) {
      final bag = [
        for (final letter in tuning.starters)
          Tile(id: nextId++, letter: letter, kind: TileKind.starter),
      ];
      rng.shuffle(bag);
      players.add(PlayerState(
        name: name,
        hp: tuning.startingHp,
        coins: tuning.startingCoins,
        bag: bag,
      ));
    }
    final startingPlayer = rng.nextInt(players.length);
    return GameState(
      tuning: tuning,
      rng: rng,
      round: 1,
      startingPlayer: startingPlayer,
      phase: Phase.handoff,
      active: startingPlayer,
      players: players,
      nextTileId: nextId,
      pool: Pool.full(tuning),
    );
  }

  // ---------------------------------------------------------------- turn

  /// The active player has the device: start their shop phase. The shop
  /// refills for free unless the player locked it last turn; a lock keeps
  /// the offers for one turn, then releases.
  Failure? beginTurn() {
    if (state.phase != Phase.handoff) return Failure.wrongPhase;
    final p = state.activePlayer;
    if (!p.shopLocked || p.shop.isEmpty) _rollShop(p, avoidRepeat: false);
    p.shopLocked = false;
    state.phase = Phase.shop;
    return null;
  }

  // ---------------------------------------------------------------- shop

  /// How many times a reroll retries to avoid showing the same letters.
  static const _rerollAttempts = 10;

  /// Replaces the player's shop offers with new ones from the pool. The old
  /// offers are held out while rolling, then returned.
  void _rollShop(PlayerState p, {required bool avoidRepeat}) {
    final old = p.shop.whereType<Tile>().toList();
    final oldLetters = (old.map((x) => x.letter).toList()..sort()).join();
    // Letters the player already owns show up more often.
    final owned = {
      for (final x in p.ownedTiles)
        if (!x.isStarter) x.letter,
    };

    var letters = <String>[];
    for (var attempt = 0; attempt < _rerollAttempts; attempt++) {
      letters = [
        for (var i = 0; i < t.shopSize; i++)
          pool.roll(t, state.round, rng, favoured: owned),
      ].whereType<String>().toList();
      final same = (List.of(letters)..sort()).join() == oldLetters;
      if (!avoidRepeat || !same || attempt == _rerollAttempts - 1) break;
      for (final l in letters) {
        pool.put(l, 1);
      }
    }

    for (final x in old) {
      pool.put(x.letter, 1);
    }
    p.shop
      ..clear()
      ..addAll([for (final l in letters) _newShopTile(l)]);
  }

  Tile _newShopTile(String letter) => Tile(
        id: state.nextTileId++,
        letter: letter,
        kind: TileKind.shop,
        rarity: t.rarityIndexOf(letter),
      );

  int costOf(Tile tile) => t.rarities[tile.rarity].cost;

  /// Pays for (or uses a free) reroll and shows new offers.
  Failure? reroll() {
    if (state.phase != Phase.shop) return Failure.wrongPhase;
    final p = state.activePlayer;
    if (p.freeRerolls > 0) {
      p.freeRerolls--;
    } else if (p.coins >= t.rerollCost) {
      p.coins -= t.rerollCost;
    } else {
      return Failure.notEnoughCoins;
    }
    _rollShop(p, avoidRepeat: true);
    return null;
  }

  Failure? toggleLock() {
    if (state.phase != Phase.shop) return Failure.wrongPhase;
    state.activePlayer.shopLocked = !state.activePlayer.shopLocked;
    return null;
  }

  /// True if buying the offer in [slot] would complete a match 3.
  bool wouldFuse(int slot) {
    final p = state.activePlayer;
    if (slot < 0 || slot >= p.shop.length) return false;
    final tile = p.shop[slot];
    if (tile == null) return false;
    return ownedFirstStarCopies(p, tile.letter) >= t.fuseCount(0) - 1;
  }

  /// Buys the offer in [slot]. It goes to the bench (which must have room,
  /// unless the purchase completes a match 3), then any fuses happen.
  Failure? buy(int slot) {
    if (state.phase != Phase.shop) return Failure.wrongPhase;
    final p = state.activePlayer;
    if (slot < 0 || slot >= p.shop.length || p.shop[slot] == null) {
      return Failure.emptySlot;
    }
    final tile = p.shop[slot]!;
    if (p.coins < costOf(tile)) return Failure.notEnoughCoins;
    if (p.bench.length >= t.benchSize && !wouldFuse(slot)) {
      return Failure.benchFull;
    }
    p.coins -= costOf(tile);
    p.shop[slot] = null;
    p.bench.add(tile);
    lastFused = fuseAll(p, t, tile.letter, () => state.nextTileId++);
    return null;
  }

  /// Moves a bench tile into play: on top of the bag, so it is drawn this
  /// turn. One-way.
  Failure? putIntoPlay(int tileId) {
    if (state.phase != Phase.shop) return Failure.wrongPhase;
    final p = state.activePlayer;
    final i = p.bench.indexWhere((x) => x.id == tileId);
    if (i < 0) return Failure.tileNotFound;
    p.bag.insert(0, p.bench.removeAt(i));
    return null;
  }

  /// Coins for selling [tile]: the price of every first-star copy it was
  /// made from, at the bench or in-play refund rate, rounded down.
  int sellValue(Tile tile, {required bool onBench}) {
    if (tile.isStarter) return 0;
    final rate = onBench ? t.sellRefundFromBench : t.sellRefundInPlay;
    return (costOf(tile) * copiesIn(tile) * rate).floor();
  }

  /// First-star copies a tile represents (1, 3, 6 with default tuning).
  int copiesIn(Tile tile) => t.copiesInStar(tile.star);

  /// Sells one of the active player's shop tiles from the bench, bag, discard
  /// or hand. Its copies return to the pool and its items to the tray.
  Failure? sell(int tileId) {
    if (state.phase != Phase.shop) return Failure.wrongPhase;
    final p = state.activePlayer;
    for (final zone in [p.bench, p.hand, p.bag, p.discard]) {
      final i = zone.indexWhere((x) => x.id == tileId);
      if (i < 0) continue;
      final tile = zone[i];
      if (tile.isStarter) return Failure.cannotSellStarter;
      p.coins += sellValue(tile, onBench: identical(zone, p.bench));
      zone.removeAt(i);
      pool.put(tile.letter, copiesIn(tile));
      p.itemTray.addAll(tile.items);
      return null;
    }
    return Failure.tileNotFound;
  }

  /// Leave the shop: draw a hand and start spelling.
  Failure? endShop() {
    if (state.phase != Phase.shop) return Failure.wrongPhase;
    _drawHand(state.activePlayer);
    state.phase = Phase.spell;
    return null;
  }

  void _drawHand(PlayerState p) {
    while (p.hand.length < t.handSize) {
      if (p.bag.isEmpty) {
        if (p.discard.isEmpty) break;
        p.bag.addAll(p.discard);
        p.discard.clear();
        rng.shuffle(p.bag);
      }
      p.hand.add(p.bag.removeAt(0));
    }
  }

  // ------------------------------------------------------------- spelling

  /// Checks the word made by [tileIds] (hand tiles, in order) without
  /// changing anything. Used for live feedback while spelling.
  WordCheck checkWord(List<int> tileIds) {
    final p = state.activePlayer;
    final tiles = _handTiles(p, tileIds);
    final word = tiles == null ? '' : tiles.map((x) => x.letter).join();
    if (tiles == null || tiles.isEmpty) {
      return WordCheck(WordStatus.empty, word, null);
    }
    if (tiles.length < t.minWordLength) {
      return WordCheck(WordStatus.tooShort, word, null);
    }
    if (!dictionary.contains(word)) {
      return WordCheck(WordStatus.notAWord, word, null);
    }
    if (t.noRepeatWords && p.wordsPlayed.contains(word.toLowerCase())) {
      return WordCheck(WordStatus.alreadyPlayed, word, null);
    }
    return WordCheck(WordStatus.ok, word, scoreWord(tiles, word, t));
  }

  /// Locks in a word made from hand tiles [tileIds], in order.
  Failure? submitWord(List<int> tileIds) {
    if (state.phase != Phase.spell) return Failure.wrongPhase;
    final p = state.activePlayer;
    if (tileIds.toSet().length != tileIds.length) return Failure.duplicateTile;
    final tiles = _handTiles(p, tileIds);
    if (tiles == null) return Failure.tileNotInHand;

    final check = checkWord(tileIds);
    switch (check.status) {
      case WordStatus.empty:
      case WordStatus.tooShort:
        return Failure.tooShort;
      case WordStatus.notAWord:
        return Failure.notAWord;
      case WordStatus.alreadyPlayed:
        return Failure.alreadyPlayed;
      case WordStatus.ok:
        break;
    }

    p.submission = Submission(
        tiles: [for (final x in tiles) x.copy()], word: check.word);
    p.wordsPlayed.add(check.word.toLowerCase());
    _endSpell(p);
    return null;
  }

  /// Locks in a pass (scores 0).
  Failure? pass() {
    if (state.phase != Phase.spell) return Failure.wrongPhase;
    final p = state.activePlayer;
    p.submission = Submission.pass();
    _endSpell(p);
    return null;
  }

  /// Hand tiles for [ids] in that order, or null if any id is not in hand.
  List<Tile>? _handTiles(PlayerState p, List<int> ids) {
    final byId = {for (final x in p.hand) x.id: x};
    final result = <Tile>[];
    for (final id in ids) {
      final tile = byId[id];
      if (tile == null) return null;
      result.add(tile);
    }
    return result;
  }

  void _endSpell(PlayerState p) {
    // Every hand tile, used or not, goes to the discard.
    p.discard.addAll(p.hand);
    p.hand.clear();

    final other = 1 - state.active;
    if (state.players[other].submission == null) {
      state.active = other;
      state.phase = Phase.handoff;
    } else {
      _resolveShowdown();
    }
  }

  // ------------------------------------------------------------- showdown

  void _resolveShowdown() {
    final scores = [
      for (final p in state.players)
        p.submission!.isPass
            ? ScoreBreakdown.passed
            : scoreWord(p.submission!.tiles, p.submission!.word, t),
    ];
    final hpBefore = [for (final p in state.players) p.hp];

    int? loser;
    var damage = 0;
    if (scores[0].total != scores[1].total) {
      loser = scores[0].total < scores[1].total ? 0 : 1;
      damage = damageFor(scores[1 - loser].total, scores[loser].total);
      state.players[loser].hp -= damage;
    }

    final income = [
      for (var i = 0; i < state.players.length; i++)
        incomeFor(state.players[i], isLoser: loser == i),
    ];
    for (var i = 0; i < state.players.length; i++) {
      state.players[i].coins += income[i];
    }

    state.history.add(RoundResult(
      round: state.round,
      order: [state.firstPlayerThisRound, state.secondPlayerThisRound],
      scores: scores,
      loser: loser,
      damage: damage,
      hpBefore: hpBefore,
      hpAfter: [for (final p in state.players) p.hp],
      income: income,
    ));

    for (final p in state.players) {
      p.submission = null;
    }
    if (loser != null && state.players[loser].hp <= 0) {
      state.winner = 1 - loser;
    }
    state.phase = Phase.showdown;
  }

  /// Coins paid at the showdown: the round's stipend, plus interest on coins
  /// held (1 per interestStep, capped), plus a bonus for the round's loser.
  int incomeFor(PlayerState p, {required bool isLoser}) {
    final interest = t.interestStep <= 0
        ? 0
        : (p.coins ~/ t.interestStep).clamp(0, t.interestCap);
    return t.stipendForRound(state.round) +
        interest +
        (isLoser ? t.loserBonus : 0);
  }

  /// Damage dealt this round to a loser who scored [loserScore] against
  /// [winnerScore]: the round's base damage plus the best margin bonus met.
  int damageFor(int winnerScore, int loserScore) {
    var bonus = 0;
    for (final m in t.marginBonuses) {
      final met = loserScore <= 0
          ? winnerScore > 0
          : winnerScore >= m.ratio * loserScore;
      if (met && m.bonus > bonus) bonus = m.bonus;
    }
    return t.damageForRound(state.round) + bonus;
  }

  /// Everyone has seen the showdown: end the game or start the next round.
  Failure? continueFromShowdown() {
    if (state.phase != Phase.showdown) return Failure.wrongPhase;
    if (state.winner != null) {
      state.phase = Phase.gameOver;
      return null;
    }
    state.round++;
    state.active = state.firstPlayerThisRound;
    state.phase = Phase.handoff;
    return null;
  }
}
