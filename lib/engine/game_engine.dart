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
  itemNotInTray,
  cannotHoldItems,
  noFreeSlot,
  sameItemOnTile,
  noSwapsLeft,
  cannotPlayAs,
  notOffered,
  noStarterRemoval,
  notAStarter,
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
  GameEngine(this.state, {required this.dictionary, this.items = const []})
      : itemDefs = itemsById(items);

  final GameState state;
  final Dictionary dictionary;

  /// Enabled items: what drafts offer.
  final List<ItemDef> items;

  /// [items] by id, for looking up what an attached item does.
  final Map<String, ItemDef> itemDefs;

  /// Tiles created by fuses during the last successful [buy] (for the UI).
  List<Tile> lastFused = const [];

  /// Items those fuses sent back to the tray (more than the new tile's
  /// slots), for the UI.
  int lastReturnedItems = 0;

  Tuning get t => state.tuning;
  Rng get rng => state.rng;
  Pool get pool => state.pool;

  // ------------------------------------------------------------- new game

  /// [botLevels] gives, per player, the computer's difficulty if the
  /// computer plays them (null or missing: a person). [startingPlayer]
  /// fixes who goes first (else a coin toss).
  static GameState newGame({
    required Tuning tuning,
    required int seed,
    required List<String> names,
    List<int?> botLevels = const [],
    int? startingPlayer,
  }) {
    final rng = Rng(seed);
    var nextId = 0;
    final players = <PlayerState>[];
    for (var i = 0; i < names.length; i++) {
      final bag = [
        for (final letter in tuning.starters)
          Tile(id: nextId++, letter: letter, kind: TileKind.starter),
      ];
      rng.shuffle(bag);
      players.add(PlayerState(
        name: names[i],
        hp: tuning.startingHp,
        coins: tuning.startingCoins,
        bag: bag,
        botLevel: i < botLevels.length ? botLevels[i] : null,
        // From the seed, not the game's RNG, so adding a computer player
        // does not change the deal.
        botSeed: (seed * 31 + i) & 0x3FFFFFFF,
      ));
    }
    final first = startingPlayer ?? rng.nextInt(players.length);
    return GameState(
      tuning: tuning,
      rng: rng,
      round: 1,
      startingPlayer: first,
      phase: Phase.handoff,
      active: first,
      players: players,
      nextTileId: nextId,
      pool: Pool.full(tuning),
    );
  }

  // ---------------------------------------------------------------- turn

  /// The active player has the device: start their shop phase. The shop
  /// refills for free. If the player locked it last turn, the offers they
  /// did not buy stay and only the empty slots (and a bought item) are
  /// filled; a lock lasts one turn.
  Failure? beginTurn() {
    if (state.phase != Phase.handoff) return Failure.wrongPhase;
    final p = state.activePlayer;
    // What is in play now is what this turn's shop favours (see
    // Tuning.favourFromNextTurn).
    p.favouredLetters = p.inPlayShopLetters;
    if (p.shopLocked && p.shop.isNotEmpty) {
      _fillShop(p);
    } else {
      _rollShop(p, avoidRepeat: false);
    }
    p.shopLocked = false;
    state.phase = Phase.shop;
    return null;
  }

  // ---------------------------------------------------------------- shop

  /// How many times a reroll retries to avoid showing the same letters.
  static const _rerollAttempts = 10;

  /// Letters that show up more often in [p]'s shop: the ones they had in
  /// play when this turn began, or (without [Tuning.favourFromNextTurn])
  /// every letter they own.
  Set<String> shopFavoured(PlayerState p) => t.favourFromNextTurn
      ? (p.favouredLetters ?? p.inPlayShopLetters)
      : p.ownedShopLetters;

  /// Letters [p]'s shop no longer offers: ones they own at the top star
  /// (with [Tuning.topStarLeavesShop]).
  Set<String> shopExcluded(PlayerState p) =>
      t.topStarLeavesShop ? p.lettersAtStar(t.maxStar) : const {};

  /// Replaces the player's shop offers with new ones from the pool. The old
  /// offers are held out while rolling, then returned.
  void _rollShop(PlayerState p, {required bool avoidRepeat}) {
    final old = p.shop.whereType<Tile>().toList();
    final oldLetters = (old.map((x) => x.letter).toList()..sort()).join();
    final favoured = shopFavoured(p);
    final excluded = shopExcluded(p);

    var letters = <String>[];
    for (var attempt = 0; attempt < _rerollAttempts; attempt++) {
      letters = [
        for (var i = 0; i < t.shopSize; i++)
          pool.roll(t, state.round, rng,
              favoured: favoured, excluded: excluded),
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
    p.shopItem = _rollShopItem(avoid: avoidRepeat ? p.shopItem : null);
  }

  /// Fills the empty slots of a locked shop, and the item for sale if it
  /// was bought. The offers still there stay where they are.
  void _fillShop(PlayerState p) {
    final favoured = shopFavoured(p);
    final excluded = shopExcluded(p);
    for (var i = 0; i < t.shopSize; i++) {
      if (i < p.shop.length && p.shop[i] != null) continue;
      final l = pool.roll(t, state.round, rng,
          favoured: favoured, excluded: excluded);
      final tile = l == null ? null : _newShopTile(l);
      if (i < p.shop.length) {
        p.shop[i] = tile;
      } else {
        p.shop.add(tile);
      }
    }
    p.shopItem ??= _rollShopItem();
  }

  /// A random item for the shop to sell, other than [avoid] if there is
  /// another; null before [Tuning.shopItemFromRound] (no randomness used).
  String? _rollShopItem({String? avoid}) {
    if (!t.sellsItemsIn(state.round) || items.isEmpty) return null;
    final others = [
      for (final d in items)
        if (d.id != avoid) d.id
    ];
    final from = others.isEmpty ? [for (final d in items) d.id] : others;
    return from[rng.nextInt(from.length)];
  }

  /// Buys the item the shop offers; it goes to the item tray.
  Failure? buyItem() {
    if (state.phase != Phase.shop) return Failure.wrongPhase;
    final p = state.activePlayer;
    final id = p.shopItem;
    if (id == null) return Failure.emptySlot;
    if (p.coins < t.shopItemCost) return Failure.notEnoughCoins;
    p.coins -= t.shopItemCost;
    p.itemTray.add(id);
    p.shopItem = null;
    return null;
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
    final trayBefore = p.itemTray.length;
    lastFused = fuseAll(p, t, tile.letter, () => state.nextTileId++);
    lastReturnedItems = p.itemTray.length - trayBefore;
    if (t.topStarRemovesStarter) {
      final starters = p.ownedTiles.where((x) => x.isStarter).length;
      p.starterRemovals =
          (p.starterRemovals + lastFused.where((x) => x.star == t.maxStar).length)
              .clamp(0, starters);
    }
    return null;
  }

  /// Turns down the chance to remove a starter (see [removeStarter]).
  Failure? keepStarters() {
    if (state.phase != Phase.shop) return Failure.wrongPhase;
    final p = state.activePlayer;
    if (p.starterRemovals <= 0) return Failure.noStarterRemoval;
    p.starterRemovals = 0;
    return null;
  }

  /// Removes one of the active player's starters from the game, using a
  /// chance earned by making a Gold (see [Tuning.topStarRemovesStarter]).
  Failure? removeStarter(int tileId) {
    if (state.phase != Phase.shop) return Failure.wrongPhase;
    final p = state.activePlayer;
    if (p.starterRemovals <= 0) return Failure.noStarterRemoval;
    for (final zone in [p.bag, p.discard, p.hand, p.bench]) {
      final i = zone.indexWhere((x) => x.id == tileId);
      if (i < 0) continue;
      if (!zone[i].isStarter) return Failure.notAStarter;
      zone.removeAt(i);
      p.starterRemovals--;
      return null;
    }
    return Failure.tileNotFound;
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

  /// Leave the shop: draw a hand and start spelling. Unused free rerolls
  /// expire.
  Failure? endShop() {
    if (state.phase != Phase.shop) return Failure.wrongPhase;
    final p = state.activePlayer;
    _drawHand(p);
    p.extraDraw = 0;
    p.freeRerolls = 0;
    p.starterRemovals = 0;
    state.phase = Phase.spell;
    return null;
  }

  /// Tiles [p] draws each turn (their tile draw): the starting hand size,
  /// plus one for each different letter they have in play at Silver or
  /// Gold (see [Tuning.handSizeFor]). Tiles on the bench do not count.
  int handSizeOf(PlayerState p) =>
      t.handSizeFor(p.lettersInPlayAtStar(1).length);

  /// [p]'s tile draw if [tile] (for example a Silver on the bench) were in
  /// play too.
  int handSizeWith(PlayerState p, Tile tile) => t.handSizeFor({
        ...p.lettersInPlayAtStar(1),
        if (!tile.isStarter && tile.star >= 1) tile.letter,
      }.length);

  /// Fills the hand to hand size (plus any extra draw). Tiles kept in hand
  /// from last turn count.
  void _drawHand(PlayerState p) {
    final size = handSizeOf(p) + p.extraDraw.clamp(0, t.maxExtraDraw);
    while (p.hand.length < size) {
      if (!_drawOne(p)) break;
    }
  }

  /// Draws the top tile of the bag into the hand, shuffling the discard in
  /// first if the bag is empty. False if there is nothing left to draw.
  bool _drawOne(PlayerState p) {
    if (p.bag.isEmpty) {
      if (p.discard.isEmpty) return false;
      p.bag.addAll(p.discard);
      p.discard.clear();
      rng.shuffle(p.bag);
    }
    p.hand.add(p.bag.removeAt(0));
    return true;
  }

  // ---------------------------------------------------------------- items

  /// True if [tile] can take one more item (shop tile with a free slot).
  bool hasFreeSlot(Tile tile) =>
      !tile.isStarter && tile.items.length < tile.itemSlots(t);

  /// Why [itemId] can't go on [tile], or null if it can: starters hold no
  /// items, a tile holds one of each item (with
  /// [Tuning.oneOfEachItemPerTile]) and only as many as its slots.
  Failure? attachRefusal(String itemId, Tile tile) {
    if (tile.isStarter) return Failure.cannotHoldItems;
    if (t.oneOfEachItemPerTile && tile.items.contains(itemId)) {
      return Failure.sameItemOnTile;
    }
    if (!hasFreeSlot(tile)) return Failure.noFreeSlot;
    return null;
  }

  /// Attaches an item from the active player's tray to one of their shop
  /// tiles with a free slot, in any zone. Items cannot be moved afterwards.
  Failure? attachItem(String itemId, int tileId) {
    if (state.phase != Phase.shop && state.phase != Phase.spell) {
      return Failure.wrongPhase;
    }
    final p = state.activePlayer;
    if (!p.itemTray.contains(itemId)) return Failure.itemNotInTray;
    final tile = _ownedTile(p, tileId);
    if (tile == null) return Failure.tileNotFound;
    final refused = attachRefusal(itemId, tile);
    if (refused != null) return refused;
    p.itemTray.remove(itemId);
    tile.items.add(itemId);
    return null;
  }

  Tile? _ownedTile(PlayerState p, int tileId) {
    for (final x in p.ownedTiles) {
      if (x.id == tileId) return x;
    }
    return null;
  }

  /// Letters [tile] may be played as besides its own (from Chameleon-type
  /// items), without repeats. Empty for most tiles.
  String wildLetters(Tile tile) {
    final letters = <String>{};
    for (final d in defsOf(tile.items, itemDefs)) {
      if (d.effect == EffectKind.wildLetter) {
        letters.addAll(d.text('letters').toUpperCase().split(''));
      }
    }
    letters.remove(tile.letter);
    return letters.join();
  }

  bool _hasEffect(Tile tile, EffectKind kind) =>
      defsOf(tile.items, itemDefs).any((d) => d.effect == kind);

  /// Uses one swap (from Blotter): the hand tile goes to the discard and
  /// one new tile is drawn. The new tile is drawn first, so it is never the
  /// same one.
  Failure? swapTile(int tileId) {
    if (state.phase != Phase.spell) return Failure.wrongPhase;
    final p = state.activePlayer;
    if (p.swaps <= 0) return Failure.noSwapsLeft;
    final i = p.hand.indexWhere((x) => x.id == tileId);
    if (i < 0) return Failure.tileNotInHand;
    final tile = p.hand.removeAt(i);
    _drawOne(p);
    p.discard.add(tile);
    p.swaps--;
    return null;
  }

  // ------------------------------------------------------------- spelling

  /// The word spelled by [tiles], each tile as the letter in [playAs] (by
  /// tile id) if it may be played as that letter, else as itself. Null if
  /// [playAs] asks for a letter a tile cannot be.
  String? _spell(List<Tile> tiles, Map<int, String> playAs) {
    final buf = StringBuffer();
    for (final x in tiles) {
      final chosen = playAs[x.id]?.toUpperCase();
      if (chosen == null || chosen == x.letter) {
        buf.write(x.letter);
      } else if (chosen.length == 1 && wildLetters(x).contains(chosen)) {
        buf.write(chosen);
      } else {
        return null;
      }
    }
    return buf.toString();
  }

  /// Checks the word made by [tileIds] (hand tiles, in order) without
  /// changing anything. Used for live feedback while spelling. [playAs]
  /// gives the letter chosen for tiles that may be played as another
  /// letter (Chameleon), by tile id.
  WordCheck checkWord(List<int> tileIds,
      {Map<int, String> playAs = const {}}) {
    final p = state.activePlayer;
    final tiles = _handTiles(p, tileIds);
    final word = tiles == null ? null : _spell(tiles, playAs);
    if (tiles == null || word == null || tiles.isEmpty) {
      return WordCheck(WordStatus.empty, word ?? '', null);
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
    return WordCheck(
        WordStatus.ok, word, scoreWord(tiles, word, t, items: itemDefs));
  }

  /// Locks in a word made from hand tiles [tileIds], in order (see
  /// [checkWord] for [playAs]).
  Failure? submitWord(List<int> tileIds, {Map<int, String> playAs = const {}}) {
    if (state.phase != Phase.spell) return Failure.wrongPhase;
    final p = state.activePlayer;
    if (tileIds.toSet().length != tileIds.length) return Failure.duplicateTile;
    final tiles = _handTiles(p, tileIds);
    if (tiles == null) return Failure.tileNotInHand;
    if (_spell(tiles, playAs) == null) return Failure.cannotPlayAs;

    final check = checkWord(tileIds, playAs: playAs);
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
    _endSpell(p, used: tileIds.toSet());
    return null;
  }

  /// Locks in a pass (scores 0).
  Failure? pass() {
    if (state.phase != Phase.spell) return Failure.wrongPhase;
    final p = state.activePlayer;
    p.submission = Submission.pass();
    _endSpell(p, used: const {});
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

  void _endSpell(PlayerState p, {required Set<int> used}) {
    // Every hand tile goes to the discard, except unused ones with an item
    // that keeps them in hand (Anchor) and played ones with an item that
    // puts them back on top of the bag (Bookmark). Unused swaps expire.
    bool keep(Tile x) =>
        !used.contains(x.id) && _hasEffect(x, EffectKind.keepIfUnused);
    bool backOnTop(Tile x) =>
        used.contains(x.id) && _hasEffect(x, EffectKind.returnWhenPlayed);
    final kept = p.hand.where(keep).toList();
    p.bag.insertAll(0, p.hand.where(backOnTop));
    p.discard.addAll(p.hand.where((x) => !keep(x) && !backOnTop(x)));
    p.hand
      ..clear()
      ..addAll(kept);
    p.swaps = 0;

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
            : scoreWord(p.submission!.tiles, p.submission!.word, t,
                items: itemDefs, rng: rng),
    ];
    // What the played items do besides scoring: coins now, the rest next
    // turn.
    final effects = [
      for (final p in state.players) playedEffects(p.submission!.tiles, itemDefs),
    ];
    for (var i = 0; i < state.players.length; i++) {
      final p = state.players[i], e = effects[i];
      p.freeRerolls += e.freeRerolls;
      p.extraDraw = (p.extraDraw + e.extraDraw).clamp(0, t.maxExtraDraw);
      p.swaps += e.swaps;
    }
    final hpBefore = [for (final p in state.players) p.hp];

    int? loser;
    var damage = 0;
    if (scores[0].total != scores[1].total) {
      loser = scores[0].total < scores[1].total ? 0 : 1;
      damage = damageFor(scores[1 - loser].total, scores[loser].total);
      state.players[loser].hp -= damage;
    }

    final parts = [
      for (var i = 0; i < state.players.length; i++)
        incomeParts(state.players[i],
            isLoser: loser == i, fromItems: effects[i].coins),
    ];
    final income = [for (final x in parts) x.total];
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
      incomeParts: parts,
    ));

    for (final p in state.players) {
      p.submission = null;
    }
    if (loser != null && state.players[loser].hp <= 0) {
      state.winner = 1 - loser;
    }
    state.phase = Phase.showdown;
  }

  /// Coins paid at the showdown, part by part: the round's stipend, interest
  /// on coins held (interestPerStep per interestStep, capped), a bonus for
  /// the round's loser and [fromItems] (coins from items played).
  Income incomeParts(PlayerState p,
          {required bool isLoser, int fromItems = 0}) =>
      Income(
        perRound: t.stipendForRound(state.round),
        interest: t.interestStep <= 0
            ? 0
            : (p.coins ~/ t.interestStep).clamp(0, t.interestCap) *
                t.interestPerStep,
        forLosing: isLoser ? t.loserBonus : 0,
        fromItems: fromItems,
      );

  /// Coins paid at the showdown, not counting items (see [incomeParts]).
  int incomeFor(PlayerState p, {required bool isLoser}) =>
      incomeParts(p, isLoser: isLoser).total;

  /// Damage dealt this round to a loser who scored [loserScore] against
  /// [winnerScore] (see [Tuning.damage]).
  int damageFor(int winnerScore, int loserScore) =>
      t.damage(state.round, winnerScore, loserScore);

  /// Everyone has seen the showdown: end the game, hold a draft (after a
  /// draft round) or start the next round.
  Failure? continueFromShowdown() {
    if (state.phase != Phase.showdown) return Failure.wrongPhase;
    if (state.winner != null) {
      state.phase = Phase.gameOver;
      return null;
    }
    if (t.draftRounds.contains(state.round) && items.isNotEmpty) {
      state.draft = _newDraft();
      state.phase = Phase.draft;
      return null;
    }
    _nextRound();
    return null;
  }

  void _nextRound() {
    state.round++;
    state.active = state.firstPlayerThisRound;
    state.phase = Phase.handoff;
  }

  // ---------------------------------------------------------------- draft

  /// Puts [Tuning.draftSize] different random items face up. Lower HP picks
  /// first; on equal HP the loser of the last round; else a coin toss.
  Draft _newDraft() {
    final ids = [for (final i in items) i.id];
    rng.shuffle(ids);
    final offers = ids.take(t.draftSize).toList();

    final hp = [for (final p in state.players) p.hp];
    final int first;
    final DraftReason reason;
    if (hp[0] != hp[1]) {
      first = hp[0] < hp[1] ? 0 : 1;
      reason = DraftReason.lowerHp;
    } else if (state.lastResult?.loser != null) {
      first = state.lastResult!.loser!;
      reason = DraftReason.lostLastRound;
    } else {
      first = rng.nextInt(state.players.length);
      reason = DraftReason.coinToss;
    }
    return Draft(offers: offers, order: [first, 1 - first], reason: reason);
  }

  /// The player whose pick it is takes [itemId] into their item tray. After
  /// the last pick the next round starts.
  Failure? draftPick(String itemId) {
    final d = state.draft;
    if (state.phase != Phase.draft || d == null) return Failure.wrongPhase;
    if (!d.remaining.contains(itemId)) return Failure.notOffered;
    state.players[d.picker].itemTray.add(itemId);
    d.taken.add(itemId);
    if (d.isDone) {
      state.draft = null;
      _nextRound();
    }
    return null;
  }

  // ------------------------------------------------- set up by script

  // A scripted game (the tutorial) sets these up by hand instead of by
  // chance. Every tile still comes from the pool and goes back to it.

  /// Shows [letters] in [p]'s shop (a letter the pool has run out of is
  /// left out) and [item] for sale. The old offers go back to the pool.
  void stageShop(PlayerState p, List<String> letters, {String? item}) {
    for (final x in p.shop.whereType<Tile>()) {
      pool.put(x.letter, 1);
    }
    p.shop
      ..clear()
      ..addAll([
        for (final l in letters)
          if (pool.take(l)) _newShopTile(l),
      ]);
    p.shopItem = item != null && itemDefs.containsKey(item) ? item : null;
  }

  /// Puts tiles of [letters] on top of [p]'s bag, in that order, so they
  /// are drawn next. Each comes from the bag or the discard, the most
  /// valuable tile of that letter first; a letter [p] has no tile of left
  /// in either is skipped.
  void stageDraw(PlayerState p, List<String> letters) {
    final top = <Tile>[];
    for (final l in letters) {
      final candidates = [...p.bag, ...p.discard]
          .where((x) => x.letter == l && !top.contains(x))
          .toList()
        ..sort((a, b) => b.baseValue(t).compareTo(a.baseValue(t)));
      if (candidates.isEmpty) continue;
      final x = candidates.first;
      p.bag.remove(x);
      p.discard.remove(x);
      top.add(x);
    }
    p.bag.insertAll(0, top);
  }

  /// Puts [offers] face up in the current draft instead of random items
  /// (ids that are not enabled items are left out).
  void stageDraft(List<String> offers) {
    final d = state.draft;
    if (d == null || d.taken.isNotEmpty) return;
    final ids = [
      for (final id in offers)
        if (itemDefs.containsKey(id)) id
    ];
    if (ids.isEmpty) return;
    d.offers
      ..clear()
      ..addAll(ids);
  }

  /// The active player spells [word] with tiles from their hand (each tile
  /// used once, the most valuable of a letter first) and locks it in.
  Failure? submitLetters(String word) {
    if (state.phase != Phase.spell) return Failure.wrongPhase;
    final hand = List.of(state.activePlayer.hand)
      ..sort((a, b) => b.baseValue(t).compareTo(a.baseValue(t)));
    final ids = <int>[];
    for (final l in word.toUpperCase().split('')) {
      final i = hand.indexWhere((x) => x.letter == l);
      if (i < 0) return Failure.tileNotInHand;
      ids.add(hand.removeAt(i).id);
    }
    return submitWord(ids);
  }
}
