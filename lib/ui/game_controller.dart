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

  final Random _cosmeticRandom = Random();

  WordCheck get check => _engine.checkWord(word);

  Tile? handTile(int id) {
    for (final t in state.activePlayer.hand) {
      if (t.id == id) return t;
    }
    return null;
  }

  // --------------------------------------------------------------- actions

  /// The player on the curtain screen tapped "ready".
  void startTurn() {
    resumeCurtain = false;
    if (state.phase == Phase.handoff) _engine.beginTurn();
    // No shop yet (milestone 2): go straight to drawing.
    if (state.phase == Phase.shop) _engine.endShop();
    _resetTurnUi();
    _changed();
  }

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
