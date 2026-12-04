import 'dart:math' show Random;

import 'package:flutter/foundation.dart';

import '../engine/game_engine.dart';
import '../engine/game_state.dart';
import '../engine/tile.dart';
import 'game_assets.dart';
import 'save_store.dart';

/// The one bridge between the screens and the engine. Holds the game state
/// plus UI-only state for the current turn (tiles placed in the word row,
/// hand display order), saves after every action and notifies listeners.
class GameController extends ChangeNotifier {
  GameController({
    required this.assets,
    required this.store,
    required GameState state,
    bool resumed = false,
  }) : _engine = _makeEngine(assets, state) {
    // A game resumed mid-turn must not show that player's tiles until the
    // right person has the device.
    resumeCurtain =
        resumed && (state.phase == Phase.shop || state.phase == Phase.spell);
    _resetTurnUi();
  }

  /// Starts a fresh game with a time-based seed.
  factory GameController.newGame({
    required GameAssets assets,
    required SaveStore store,
    required List<String> names,
  }) {
    final state = GameEngine.newGame(
      tuning: assets.tuning,
      seed: DateTime.now().microsecondsSinceEpoch,
      names: names,
    );
    final c = GameController(assets: assets, store: store, state: state);
    c._persist();
    return c;
  }

  final GameAssets assets;
  final SaveStore store;
  GameEngine _engine;

  static GameEngine _makeEngine(GameAssets assets, GameState state) =>
      GameEngine(state, dictionary: assets.dictionary, items: assets.items);

  GameState get state => _engine.state;
  GameEngine get engine => _engine;

  /// Hand tile ids placed in the word row, in word order.
  final List<int> word = [];

  /// Hand tile ids in display order (the player can shuffle them).
  final List<int> handOrder = [];

  /// True when a resumed game must show a "pass to" screen before the turn.
  bool resumeCurtain = false;

  /// Shop: the player's own tile picked for Put into play / Sell.
  int? _selectedId;

  /// Shop: why the last shop action was refused, if it was.
  Failure? shopFailure;

  /// Shop: tiles made by match 3 on the last purchase (empty if none).
  List<Tile> justFused = const [];

  final Random _cosmeticRandom = Random();

  WordCheck get check => _engine.checkWord(word);

  Tile? handTile(int id) {
    for (final t in state.activePlayer.hand) {
      if (t.id == id) return t;
    }
    return null;
  }

  /// The selected shop tile, if it is still owned by the active player.
  Tile? get selectedTile {
    final p = state.activePlayer;
    for (final x in [...p.bench, ...p.hand, ...p.bag, ...p.discard]) {
      if (x.id == _selectedId && !x.isStarter) return x;
    }
    return null;
  }

  bool get selectedOnBench {
    final s = selectedTile;
    return s != null && state.activePlayer.bench.contains(s);
  }

  // --------------------------------------------------------------- actions

  /// The player on the curtain screen tapped "ready".
  void startTurn() {
    resumeCurtain = false;
    if (state.phase == Phase.handoff) _engine.beginTurn();
    _resetTurnUi();
    _changed();
  }

  // ------------------------------------------------------------------ shop

  void buy(int slot) => _shopAction(() => _engine.buy(slot), isBuy: true);

  void reroll() => _shopAction(_engine.reroll);

  void toggleLock() => _shopAction(_engine.toggleLock);

  /// Picks (or un-picks) one of the player's own shop tiles.
  void selectTile(int id) {
    _selectedId = _selectedId == id ? null : id;
    shopFailure = null;
    justFused = const [];
    notifyListeners();
  }

  void putSelectedIntoPlay() {
    final id = _selectedId;
    if (id == null) return;
    _shopAction(() => _engine.putIntoPlay(id));
    if (shopFailure == null) _selectedId = null;
  }

  void sellSelected() {
    final id = _selectedId;
    if (id != null) _shopAction(() => _engine.sell(id));
  }

  /// Done shopping: draw the hand and start spelling.
  void endShop() {
    if (_engine.endShop() == null) {
      _resetTurnUi();
      _changed();
    }
  }

  void _shopAction(Failure? Function() action, {bool isBuy = false}) {
    final failure = action();
    shopFailure = failure;
    justFused = failure == null && isBuy ? List.of(_engine.lastFused) : const [];
    if (failure == null) {
      if (selectedTile == null) _selectedId = null;
      _changed();
    } else {
      notifyListeners();
    }
  }

  // -------------------------------------------------------------- spelling

  void toggleTile(int id) {
    if (word.contains(id)) {
      word.remove(id);
    } else if (handTile(id) != null) {
      word.add(id);
    }
    notifyListeners();
  }

  void clearWord() {
    word.clear();
    notifyListeners();
  }

  void shuffleHand() {
    handOrder.shuffle(_cosmeticRandom);
    notifyListeners();
  }

  void submitWord() {
    if (_engine.submitWord(List.of(word)) == null) {
      _resetTurnUi();
      _changed();
    }
  }

  void pass() {
    if (_engine.pass() == null) {
      _resetTurnUi();
      _changed();
    }
  }

  void continueFromShowdown() {
    if (_engine.continueFromShowdown() == null) _changed();
  }

  /// Same players, new game.
  void rematch() {
    final names = [for (final p in state.players) p.name];
    _engine = _makeEngine(
      assets,
      GameEngine.newGame(
        tuning: assets.tuning,
        seed: DateTime.now().microsecondsSinceEpoch,
        names: names,
      ),
    );
    resumeCurtain = false;
    _resetTurnUi();
    _changed();
  }

  // --------------------------------------------------------------- helpers

  void _resetTurnUi() {
    _selectedId = null;
    shopFailure = null;
    justFused = const [];
    word.clear();
    handOrder
      ..clear()
      ..addAll(state.activePlayer.hand.map((t) => t.id));
  }

  void _changed() {
    _persist();
    notifyListeners();
  }

  void _persist() {
    if (state.phase == Phase.gameOver) {
      store.clearGame();
    } else {
      store.saveGame(state);
    }
  }
}
