import 'dart:math' show Random;

import 'package:flutter/foundation.dart';

import '../engine/bot.dart';
import '../engine/game_engine.dart';
import '../engine/game_script.dart';
import '../engine/game_state.dart';
import '../engine/item.dart';
import '../engine/merge.dart';
import '../engine/tile.dart';
import '../engine/word_finder.dart';
import 'game_assets.dart';
import 'save_store.dart';
import 'sound/sounds.dart';

/// The one bridge between the screens and the engine. Holds the game state
/// plus UI-only state for the current turn (tiles placed in the word row,
/// hand display order, what is picked), saves after every action, plays the
/// action's sound and notifies listeners. Also plays the computer
/// opponent's turns and draft picks when the screens ask.
class GameController extends ChangeNotifier {
  GameController({
    required this.assets,
    required this.store,
    required GameState state,
    bool resumed = false,
    this.sounds = Sounds.silent,
    this.script,
    this.saves = true,
  }) : _engine = _makeEngine(assets, state) {
    // A game resumed mid-turn must not show that player's tiles until the
    // right person has the device. One person alone always has it.
    resumeCurtain = resumed &&
        passesDevice &&
        (state.phase == Phase.shop || state.phase == Phase.spell);
    if (_skipCurtain()) _persist();
    _resetTurnUi();
    // Get the computer's word index ready while the person plays.
    if (vsComputer) assets.wordFinder();
  }

  /// Starts a fresh game with a time-based seed. [botLevels] gives, per
  /// player, the computer's difficulty if it plays them.
  factory GameController.newGame({
    required GameAssets assets,
    required SaveStore store,
    required List<String> names,
    List<int?> botLevels = const [],
    Sounds sounds = Sounds.silent,
  }) {
    final state = GameEngine.newGame(
      tuning: assets.tuning,
      seed: DateTime.now().microsecondsSinceEpoch,
      names: names,
      botLevels: botLevels,
    );
    final c = GameController(
        assets: assets, store: store, state: state, sounds: sounds);
    c._persist();
    return c;
  }

  /// The tutorial's game against the computer, set up by [script]. It is
  /// not saved unless the player keeps it (see [keepGame]).
  factory GameController.tutorial({
    required GameAssets assets,
    required SaveStore store,
    required TutorialScript script,
    required List<String> names,
    Sounds sounds = Sounds.silent,
  }) {
    final state = GameEngine.newGame(
      tuning: assets.tuning,
      seed: script.seed,
      names: names,
      botLevels: [
        for (var i = 0; i < names.length; i++)
          i == TutorialScript.computer ? script.computerLevel : null,
      ],
      startingPlayer: TutorialScript.person,
      starters: script.starters,
    );
    return GameController(
        assets: assets,
        store: store,
        state: state,
        sounds: sounds,
        script: script,
        saves: false);
  }

  final GameAssets assets;
  final SaveStore store;
  final Sounds sounds;
  GameEngine _engine;

  /// Sets up parts of the game by hand (the tutorial), or null.
  GameScript? script;

  /// False while the game is not to be saved (the tutorial).
  bool saves;

  /// Successful rerolls in this game, so a tutorial can tell one happened.
  int rerolls = 0;

  /// Saves this game from now on, replacing any saved game.
  void keepGame() {
    saves = true;
    _persist();
  }

  /// Counts hand shuffles, so the hand can deal itself again.
  int shuffles = 0;

  static GameEngine _makeEngine(GameAssets assets, GameState state) =>
      GameEngine(state, dictionary: assets.dictionary, items: assets.items);

  GameState get state => _engine.state;
  GameEngine get engine => _engine;

  /// Hand tile ids placed in the word row, in word order.
  final List<int> word = [];

  /// Letters chosen for tiles that may be played as another letter
  /// (Chameleon), by tile id.
  final Map<int, String> playAs = {};

  /// Hand tile ids in display order (the player can shuffle them).
  final List<int> handOrder = [];

  /// True when a resumed game must show a "pass to" screen before the turn.
  bool resumeCurtain = false;

  /// Shop: the player's own tile picked for Put into play / Sell.
  int? _selectedId;

  /// Index in the item tray of the item picked for attaching (or, in the
  /// shop, for selling).
  int? _selectedItem;

  /// Spelling: the next tap on a hand tile swaps it (Blotter).
  bool swapMode = false;

  /// Why the last action was refused, if it was.
  Failure? failure;

  /// Shop: tiles forged by the last purchase (empty if none).
  List<Tile> justFused = const [];

  /// Shop: items that forging sent back to the tray (no room on the new
  /// tile).
  List<ReturnedItem> justReturned = const [];

  /// Shop: forged tiles still to be shown big in the middle of the screen
  /// (see [dismissUpgrade]). Only a person's are shown: the computer's turn
  /// stays private.
  List<Tile> upgrades = const [];

  /// The tile draw that forging the tiles in [upgrades] grew this player's
  /// to (a letter's first Silver), or null if it did not grow.
  int? upgradeHandSize;

  /// The tile draw before the last shop action, so the texts can say
  /// "from 5 to 6 tiles".
  int drawWas = 0;

  /// True if the forge reveal will be followed by the question whether to
  /// remove a starting tile (a Gold was forged).
  bool get upgradeOffersStarterRemoval =>
      upgrades.isNotEmpty && state.activePlayer.starterRemovals > 0;

  /// The forge reveal is over (or was skipped).
  void dismissUpgrade() {
    if (upgrades.isEmpty) return;
    upgrades = const [];
    upgradeHandSize = null;
    notifyListeners();
  }

  /// Draft: the offer the picking player has tapped.
  String? draftChoice;

  /// The computer's draft pick when it picked last, so the person did not
  /// see it on the draft screen: (round of the draft, player, item id).
  (int, int, String)? botDrafted;

  final Random _cosmeticRandom = Random();

  /// The computer players by player index, made on first use.
  final Map<int, Bot> _bots = {};
  bool _botBusy = false;
  bool _disposed = false;

  /// True if the computer plays one of the players.
  bool get vsComputer => state.players.any((p) => p.isBot);

  /// True if more than one person plays, so the device is passed between
  /// turns and a "Pass to" screen hides each player's tiles.
  bool get passesDevice =>
      state.players.where((p) => !p.isBot).length > 1;

  /// True while it is the computer's turn (it plays it in one go).
  bool get isBotTurn =>
      state.activePlayer.isBot &&
      (state.phase == Phase.handoff ||
          state.phase == Phase.shop ||
          state.phase == Phase.spell);

  /// True while the computer is to pick in a draft.
  bool get isBotPicking {
    final d = state.draft;
    return state.phase == Phase.draft &&
        d != null &&
        !d.isDone &&
        state.players[d.picker].isBot;
  }

  WordCheck get check => _engine.checkWord(word, playAs: playAs);

  ItemDef? itemDef(String id) => _engine.itemDefs[id];

  Tile? handTile(int id) {
    for (final t in state.activePlayer.hand) {
      if (t.id == id) return t;
    }
    return null;
  }

  /// The selected shop tile, if it is still owned by the active player.
  Tile? get selectedTile {
    final p = state.activePlayer;
    for (final x in p.ownedTiles) {
      if (x.id == _selectedId && !x.isStarter) return x;
    }
    return null;
  }


  int? get selectedItemIndex => _selectedItem;

  /// The item picked for attaching, if any.
  String? get selectedItemId {
    final i = _selectedItem;
    final tray = state.activePlayer.itemTray;
    return i == null || i >= tray.length ? null : tray[i];
  }

  /// True if the picked item can go on [tile].
  bool canAttachTo(Tile tile) {
    final id = selectedItemId;
    return id != null && _engine.attachRefusal(id, tile) == null;
  }

  // --------------------------------------------------------------- actions

  /// The player on the curtain screen tapped "ready".
  void startTurn() {
    resumeCurtain = false;
    if (state.phase == Phase.handoff) _beginTurn();
    _resetTurnUi();
    sounds.play(Sfx.turnStart);
    _changed();
  }

  // ------------------------------------------------------------------ shop

  void buy(int slot) => _act(() => _engine.buy(slot), Sfx.buy, isBuy: true);

  void reroll() => _act(() {
        final failed = _engine.reroll();
        if (failed == null) {
          rerolls++;
          script?.afterReroll(_engine);
        }
        return failed;
      }, Sfx.reroll);

  /// Buys the item the shop offers (it goes to the item tray).
  void buyItem() => _act(_engine.buyItem, Sfx.buy);

  void toggleLock() => _act(_engine.toggleLock, Sfx.lock);

  /// Picks (or un-picks) one of the player's own shop tiles.
  void selectTile(int id) {
    _selectedId = _selectedId == id ? null : id;
    _selectedItem = null;
    _clearMessages();
    sounds.play(Sfx.tilePick);
    notifyListeners();
  }


  void sellSelected() {
    final id = _selectedId;
    if (id != null) _act(() => _engine.sell(id), Sfx.sell);
  }

  /// Sells the item picked in the item tray (in the shop).
  void sellSelectedItem() {
    final id = selectedItemId;
    if (id == null) return;
    _act(() => _engine.sellItem(id), Sfx.sell);
    if (failure == null) _selectedItem = null;
  }

  /// The letter of the starter just removed (for the message line).
  String? removedStarter;

  /// True while the person in the shop may remove a starter, after any
  /// forge reveal: the shop then asks which one.
  bool get offersStarterRemoval =>
      state.phase == Phase.shop &&
      !isBotTurn &&
      upgrades.isEmpty &&
      state.activePlayer.starterRemovals > 0;

  /// The active player's starters, A to Z.
  List<Tile> get starters => [
        for (final x in state.activePlayer.ownedTiles)
          if (x.isStarter) x
      ]..sort((a, b) => a.letter.compareTo(b.letter));

  /// Removes the starter [tileId] from the game (a Gold's reward).
  void removeStarter(int tileId) {
    final letter = [
      for (final x in starters)
        if (x.id == tileId) x.letter
    ].firstOrNull;
    _act(() {
      final failed = _engine.removeStarter(tileId);
      if (failed == null) removedStarter = letter;
      return failed;
    }, Sfx.sell);
  }

  /// Keeps every starter, giving up the Gold's reward.
  void keepStarters() => _act(_engine.keepStarters, Sfx.tileDrop);

  /// Done shopping: draw the hand and start spelling.
  void endShop() {
    if (state.phase == Phase.shop) script?.beforeDraw(_engine);
    if (_engine.endShop() == null) {
      _resetTurnUi();
      sounds.play(Sfx.draw);
      _changed();
    }
  }

  // ----------------------------------------------------------------- items

  /// Picks (or un-picks) the item at [index] in the tray for attaching.
  void selectItem(int index) {
    _selectedItem = _selectedItem == index ? null : index;
    _selectedId = null;
    swapMode = false;
    _clearMessages();
    sounds.play(Sfx.tilePick);
    notifyListeners();
  }

  /// Explains why the picked item cannot go on [tile].
  void refuseAttach(Tile tile) {
    final id = selectedItemId;
    failure = (id == null ? null : _engine.attachRefusal(id, tile)) ??
        Failure.noFreeSlot;
    justFused = const [];
    sounds.play(Sfx.refuse);
    notifyListeners();
  }

  /// Attaches the picked item to the tile [tileId].
  void attachSelectedTo(int tileId) {
    final id = selectedItemId;
    if (id == null) return;
    _act(() => _engine.attachItem(id, tileId), Sfx.attach);
    if (failure == null) _selectedItem = null;
  }

  // -------------------------------------------------------------- spelling

  /// Moves a hand tile into the word (as [letter] if given, for a tile that
  /// may be played as another letter), or a word tile back to the hand.
  void toggleTile(int id, {String? letter}) {
    _clearMessages();
    if (word.contains(id)) {
      word.remove(id);
      playAs.remove(id);
      sounds.play(Sfx.tileDrop);
    } else if (handTile(id) != null) {
      word.add(id);
      if (letter != null) playAs[id] = letter;
      sounds.play(Sfx.tilePick);
    }
    notifyListeners();
  }

  /// Spelling from a keyboard: adds the first tile in the hand, left to
  /// right, that shows [letter], else the first that may be played as it.
  /// Not while swapping a tile or attaching an item. Returns false if no
  /// tile was added.
  bool typeLetter(String letter) {
    if (swapMode || _selectedItem != null || letter.length != 1) return false;
    final free = [
      for (final id in handOrder)
        if (!word.contains(id)) ?handTile(id),
    ];
    for (final x in free) {
      if (x.letter == letter) {
        toggleTile(x.id);
        return true;
      }
    }
    for (final x in free) {
      if (_engine.wildLetters(x).contains(letter)) {
        toggleTile(x.id, letter: letter);
        return true;
      }
    }
    return false;
  }

  /// Takes the word's last tile back into the hand (Backspace). Returns
  /// false if the word is empty.
  bool takeBackLast() {
    if (swapMode || _selectedItem != null || word.isEmpty) return false;
    toggleTile(word.last);
    return true;
  }

  /// Plays the word if it is valid, as Play word does (Enter). Returns
  /// false if it is not valid.
  bool playIfValid() {
    if (!check.isOk) return false;
    submitWord();
    return true;
  }

  void clearWord() {
    word.clear();
    playAs.clear();
    sounds.play(Sfx.tileDrop);
    notifyListeners();
  }

  void shuffleHand() {
    handOrder.shuffle(_cosmeticRandom);
    shuffles++;
    sounds.play(Sfx.shuffle);
    notifyListeners();
  }

  /// A hand tile was picked up to be dragged to another place.
  void liftHandTile() => sounds.play(Sfx.tilePick);

  /// Moves the hand tile [id] to place [index] in the hand (0 is the first
  /// place); the tiles in between move up by one. Only how the hand looks:
  /// nothing of the game changes.
  void moveHandTile(int id, int index) {
    final from = handOrder.indexOf(id);
    if (from < 0) return;
    final to = index.clamp(0, handOrder.length - 1);
    if (to != from) {
      handOrder
        ..removeAt(from)
        ..insert(to, id);
    }
    sounds.play(Sfx.tileDrop);
    notifyListeners();
  }

  void toggleSwapMode() {
    swapMode = !swapMode;
    _selectedItem = null;
    _clearMessages();
    notifyListeners();
  }

  /// Swaps a hand tile for a new one (Blotter).
  void swap(int id) {
    final failed = _engine.swapTile(id);
    failure = failed;
    if (failed == null) {
      word.remove(id);
      playAs.remove(id);
      swapMode = false;
      // The new tile takes the old one's place in the hand.
      final p = state.activePlayer;
      final fresh = p.hand.where((x) => !handOrder.contains(x.id));
      final i = handOrder.indexOf(id);
      if (i >= 0 && fresh.isNotEmpty) {
        handOrder[i] = fresh.first.id;
      }
      handOrder.removeWhere((x) => handTile(x) == null);
      sounds.play(Sfx.draw);
      _changed();
    } else {
      sounds.play(Sfx.refuse);
      notifyListeners();
    }
  }

  void submitWord() {
    if (_engine.submitWord(List.of(word), playAs: Map.of(playAs)) == null) {
      _resetTurnUi();
      sounds.play(Sfx.submit);
      _changed();
    }
  }

  void pass() {
    if (_engine.pass() == null) {
      _resetTurnUi();
      sounds.play(Sfx.pass);
      _changed();
    }
  }

  /// The turn timer ran out while spelling: plays the word as it stands if
  /// it is a valid word, else passes.
  void timeUp() {
    if (state.phase != Phase.spell || isBotTurn) return;
    if (check.isOk) {
      submitWord();
    } else {
      pass();
    }
  }

  void continueFromShowdown() {
    if (_engine.continueFromShowdown() == null) {
      draftChoice = null;
      if (state.phase == Phase.draft) script?.draftStarted(_engine);
      if (state.phase == Phase.gameOver) sounds.play(Sfx.gameOver);
      _changed();
    }
  }

  // ----------------------------------------------------------------- draft

  /// True while the draft screen shows the picking player's tiles.
  bool showingDraftTiles = false;

  void toggleDraftTiles() {
    showingDraftTiles = !showingDraftTiles;
    sounds.play(Sfx.tilePick);
    notifyListeners();
  }

  void chooseDraftItem(String id) {
    draftChoice = draftChoice == id ? null : id;
    sounds.play(Sfx.tilePick);
    notifyListeners();
  }

  /// The picking player takes the chosen item.
  void takeDraftItem() {
    final id = draftChoice;
    if (id == null) return;
    if (_engine.draftPick(id) == null) {
      draftChoice = null;
      _resetTurnUi();
      sounds.play(Sfx.draft);
      _changed();
    }
  }

  /// Same players, new game.
  void rematch() {
    _engine = _makeEngine(
      assets,
      GameEngine.newGame(
        tuning: assets.tuning,
        seed: DateTime.now().microsecondsSinceEpoch,
        names: [for (final p in state.players) p.name],
        botLevels: [for (final p in state.players) p.botLevel],
      ),
    );
    _bots.clear();
    botDrafted = null;
    // A tutorial game set up only its own first rounds.
    script = null;
    resumeCurtain = false;
    _resetTurnUi();
    _changed();
  }

  // -------------------------------------------------------------- computer

  /// The computer plays its whole turn: shop, draw, spell. Nothing of it is
  /// shown; the showdown reveals its word like anyone's.
  Future<void> playBotTurn() async {
    if (_botBusy || !isBotTurn) return;
    if (script?.playComputerTurn(_engine) ?? false) {
      _resetTurnUi();
      sounds.play(Sfx.submit);
      _changed();
      return;
    }
    _botBusy = true;
    final finder = await assets.wordFinder();
    _botBusy = false;
    if (_disposed || !isBotTurn) return;
    final bot = _botFor(state.active, finder);
    if (state.phase == Phase.handoff) _engine.beginTurn();
    if (state.phase == Phase.shop) {
      bot.shop(_engine);
      _engine.endShop();
    }
    final play = state.phase == Phase.spell ? bot.spell(_engine) : null;
    _resetTurnUi();
    sounds.play(play == null ? Sfx.pass : Sfx.submit);
    _changed();
  }

  /// The computer takes its item in a draft.
  void playBotDraft() {
    if (!isBotPicking) return;
    final picker = state.draft!.picker;
    final round = state.round;
    // Picking needs no word index, so it need not wait for one.
    final p = state.players[picker];
    final bot = _bots[picker] ??
        assets.bots.botFor(p.botLevel!, seed: p.botSeed + round);
    final id = script?.computerDraftPick(_engine) ?? bot.pickDraft(_engine);
    if (_engine.draftPick(id) != null) return;
    // Picked last: the draft screen is gone, so the next screen says it.
    botDrafted = state.phase == Phase.draft ? null : (round, picker, id);
    draftChoice = null;
    _resetTurnUi();
    sounds.play(Sfx.draft);
    _changed();
  }

  /// What the computer took in the last draft if the person has not seen
  /// it yet: (player, item id).
  (int, String)? get unseenBotPick {
    final b = botDrafted;
    return b != null && b.$1 == state.round - 1 ? (b.$2, b.$3) : null;
  }

  /// The computer player [player], made once per game (its seed fixes its
  /// shop style and the words it knows).
  Bot _botFor(int player, WordFinder finder) {
    final p = state.players[player];
    return _bots[player] ??=
        assets.bots.botFor(p.botLevel!, finder: finder, seed: p.botSeed);
  }

  /// One person playing alone against the computer needs no "Pass to …"
  /// screen: their turn starts at once. Returns true if it did.
  bool _skipCurtain() {
    if (passesDevice ||
        state.phase != Phase.handoff ||
        state.activePlayer.isBot) {
      return false;
    }
    _beginTurn();
    return true;
  }

  /// Opens the active player's shop (see [GameScript.turnStarted]).
  void _beginTurn() {
    if (_engine.beginTurn() == null) script?.turnStarted(_engine);
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  // --------------------------------------------------------------- helpers

  /// Runs an engine action; plays [sound] if it worked (or the forge sound
  /// if a buy fused tiles), the refusal sound if not.
  void _act(Failure? Function() action, Sfx sound, {bool isBuy = false}) {
    final drawBefore = _engine.handSizeOf(state.activePlayer);
    drawWas = drawBefore;
    removedStarter = null;
    final failed = action();
    failure = failed;
    justFused = failed == null && isBuy ? List.of(_engine.lastFused) : const [];
    justReturned =
        justFused.isEmpty ? const [] : List.of(_engine.lastReturned);
    final drawAfter = _engine.handSizeOf(state.activePlayer);
    if (justFused.isNotEmpty) {
      upgrades = justFused;
      upgradeHandSize = drawAfter > drawBefore ? drawAfter : null;
    }
    if (failed == null) {
      if (selectedTile == null) _selectedId = null;
      sounds.play(justFused.isEmpty ? sound : Sfx.fuse);
      _changed();
    } else {
      sounds.play(Sfx.refuse);
      notifyListeners();
    }
  }

  void _clearMessages() {
    failure = null;
    justFused = const [];
    removedStarter = null;
  }

  void _resetTurnUi() {
    shuffles = 0;
    _selectedId = null;
    _selectedItem = null;
    swapMode = false;
    draftChoice = null;
    showingDraftTiles = false;
    _clearMessages();
    word.clear();
    playAs.clear();
    handOrder
      ..clear()
      ..addAll(state.activePlayer.hand.map((t) => t.id));
  }

  void _changed() {
    if (_skipCurtain()) _resetTurnUi();
    _persist();
    notifyListeners();
  }

  void _persist() {
    if (!saves) return;
    if (state.phase == Phase.gameOver) {
      store.clearGame();
    } else {
      store.saveGame(state);
    }
  }
}
