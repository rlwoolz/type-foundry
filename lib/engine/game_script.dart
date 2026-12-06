import 'game_engine.dart';
import 'game_state.dart';

/// Sets up parts of a game by hand instead of by chance (the tutorial).
/// The app calls these at the matching moments; each does nothing when the
/// script has nothing for that moment.
abstract class GameScript {
  /// The active player's shop has just opened.
  void turnStarted(GameEngine e) {}

  /// The active player is about to draw their hand.
  void beforeDraw(GameEngine e) {}

  /// The active player has just rerolled.
  void afterReroll(GameEngine e) {}

  /// A draft has just been put face up.
  void draftStarted(GameEngine e) {}

  /// Plays the computer's whole turn, if the script says how. False lets
  /// the computer play it itself.
  bool playComputerTurn(GameEngine e) => false;

  /// The item the computer takes in this draft, or null to let it choose.
  String? computerDraftPick(GameEngine e) => null;
}

/// What a script sets up in one round.
class ScriptedRound {
  const ScriptedRound({
    required this.round,
    this.shop,
    this.shopItem,
    this.rerollShop,
    this.rerollItem,
    this.draw,
    this.word,
    this.computer,
    this.draftOffers,
    this.computerPick,
  });

  final int round;

  /// The person's shop letters when the turn starts (null: chance, or what
  /// a locked shop kept), and the item for sale.
  final List<String>? shop;
  final String? shopItem;

  /// The person's shop after a reroll, and the item for sale then.
  final List<String>? rerollShop;
  final String? rerollItem;

  /// Letters the person draws, in the order the hand shows them (see
  /// [GameEngine.stageDraw]).
  final List<String>? draw;

  /// The word the person is asked to spell (null: their choice).
  final String? word;

  /// The computer's turn, if scripted.
  final ScriptedTurn? computer;

  /// Items put face up in this round's draft, and the one the computer
  /// takes.
  final List<String>? draftOffers;
  final String? computerPick;

  static List<String>? _letters(dynamic v) => v == null
      ? null
      : [for (final x in v as List) (x as String).toUpperCase()];

  factory ScriptedRound.fromJson(Map<String, dynamic> j) => ScriptedRound(
        round: j['round'] as int,
        shop: _letters(j['shop']),
        shopItem: j['shopItem'] as String?,
        rerollShop: _letters(j['rerollShop']),
        rerollItem: j['rerollItem'] as String?,
        draw: _letters(j['draw']),
        word: (j['word'] as String?)?.toUpperCase(),
        computer: j['computer'] == null
            ? null
            : ScriptedTurn.fromJson(
                Map<String, dynamic>.from(j['computer'] as Map),
              ),
        draftOffers: j['draftOffers'] == null
            ? null
            : List<String>.from(j['draftOffers'] as List),
        computerPick: j['computerPick'] as String?,
      );
}

/// The computer's turn in a script: its shop, what it buys, what it draws
/// and the word it plays.
class ScriptedTurn {
  const ScriptedTurn({
    this.shop = const [],
    this.buy = const [],
    this.draw = const [],
    required this.word,
  });

  final List<String> shop;
  final List<String> buy;
  final List<String> draw;
  final String word;

  factory ScriptedTurn.fromJson(Map<String, dynamic> j) => ScriptedTurn(
        shop: ScriptedRound._letters(j['shop']) ?? const [],
        buy: ScriptedRound._letters(j['buy']) ?? const [],
        draw: ScriptedRound._letters(j['draw']) ?? const [],
        word: (j['word'] as String).toUpperCase(),
      );
}

/// The tutorial's game: who plays, and what each scripted round sets up
/// (`assets/config/tutorial.json`).
class TutorialScript extends GameScript {
  TutorialScript({
    required this.seed,
    required this.computerLevel,
    required this.starters,
    required this.rounds,
  });

  final int seed;

  /// Both players' starting tiles (the script's draws name them, so chance
  /// does not pick them).
  final List<String> starters;

  /// The computer's level, for the rounds it plays itself.
  final int computerLevel;
  final Map<int, ScriptedRound> rounds;

  /// The person is player 0 and goes first; the computer is player 1.
  static const person = 0;
  static const computer = 1;

  factory TutorialScript.fromJson(Map<String, dynamic> j) {
    final rounds = [
      for (final r in j['rounds'] as List)
        ScriptedRound.fromJson(Map<String, dynamic>.from(r as Map)),
    ];
    return TutorialScript(
      seed: j['seed'] as int,
      computerLevel: j['computerLevel'] as int,
      starters: ScriptedRound._letters(j['starters'])!,
      rounds: {for (final r in rounds) r.round: r},
    );
  }

  ScriptedRound? _now(GameEngine e) => rounds[e.state.round];

  bool _personActive(GameEngine e) => e.state.active == person;

  @override
  void turnStarted(GameEngine e) {
    final r = _now(e);
    if (r?.shop == null || !_personActive(e)) return;
    e.stageShop(e.state.activePlayer, r!.shop!, item: r.shopItem);
  }

  @override
  void beforeDraw(GameEngine e) {
    final r = _now(e);
    if (r?.draw == null || !_personActive(e)) return;
    e.stageDraw(e.state.activePlayer, r!.draw!);
  }

  @override
  void afterReroll(GameEngine e) {
    final r = _now(e);
    if (r?.rerollShop == null || !_personActive(e)) return;
    e.stageShop(e.state.activePlayer, r!.rerollShop!, item: r.rerollItem);
  }

  @override
  void draftStarted(GameEngine e) {
    final offers = _now(e)?.draftOffers;
    if (offers != null) e.stageDraft(offers);
  }

  @override
  String? computerDraftPick(GameEngine e) {
    final id = _now(e)?.computerPick;
    return id != null && (e.state.draft?.remaining.contains(id) ?? false)
        ? id
        : null;
  }

  @override
  bool playComputerTurn(GameEngine e) {
    final turn = _now(e)?.computer;
    if (turn == null || e.state.active != computer) return false;
    if (e.state.phase == Phase.handoff) e.beginTurn();
    if (e.state.phase != Phase.shop) return false;
    final p = e.state.activePlayer;
    e.stageShop(p, turn.shop);
    for (final letter in turn.buy) {
      final slot = p.shop.indexWhere((x) => x?.letter == letter);
      if (slot >= 0) e.buy(slot);
    }
    e.stageDraw(p, turn.draw);
    e.endShop();
    if (e.submitLetters(turn.word) != null) e.pass();
    return true;
  }
}
