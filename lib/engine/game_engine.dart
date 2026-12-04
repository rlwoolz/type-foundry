import 'dictionary.dart';
import 'game_state.dart';
import 'item.dart';
import 'player_state.dart';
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

  Tuning get t => state.tuning;
  Rng get rng => state.rng;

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
    );
  }

  // ---------------------------------------------------------------- turn

  /// The active player has the device: start their shop phase.
  Failure? beginTurn() {
    if (state.phase != Phase.handoff) return Failure.wrongPhase;
    state.phase = Phase.shop;
    return null;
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

    state.history.add(RoundResult(
      round: state.round,
      order: [state.firstPlayerThisRound, state.secondPlayerThisRound],
      scores: scores,
      loser: loser,
      damage: damage,
      hpBefore: hpBefore,
      hpAfter: [for (final p in state.players) p.hp],
    ));

    for (final p in state.players) {
      p.submission = null;
    }
    if (loser != null && state.players[loser].hp <= 0) {
      state.winner = 1 - loser;
    }
    state.phase = Phase.showdown;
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
