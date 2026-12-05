import 'package:flutter/foundation.dart';

import '../../engine/game_script.dart';
import '../../engine/game_state.dart';
import '../../engine/player_state.dart';
import '../game_controller.dart';
import '../strings.dart';
import 'tutorial.dart';

/// Runs a tutorial over a game: which step is current, when it is done,
/// and its text. Listens to the game, and to [event]s from the screens.
class TutorialDirector extends ChangeNotifier {
  TutorialDirector({
    required this.tutorial,
    required this.controller,
    required this.onLeave,
    required this.onKeepPlaying,
  }) {
    controller.addListener(_check);
    _enterStep();
  }

  final Tutorial tutorial;
  final GameController controller;

  /// The player ended the tutorial: leave the game.
  final VoidCallback onLeave;

  /// The player chose to finish this game; resolves to true if it is now
  /// kept (they may decline replacing a saved game).
  final Future<bool> Function() onKeepPlaying;

  int _index = 0;
  bool _finished = false;
  bool _disposed = false;
  bool _asking = false;

  /// True while the game asks whether to keep playing (it replaces a saved
  /// game): the tutorial steps aside so the question can be answered.
  bool get asking => _asking;

  /// Events seen, as "event@round".
  final Set<String> _events = {};

  /// Rerolls done when the current step began.
  int _rerollsAtStep = 0;

  static const me = TutorialScript.person;

  /// The current step, or null once the tutorial is over.
  TutorialStep? get step => _finished ? null : tutorial.steps[_index];

  /// The current step's text.
  String get text {
    final s = step;
    return s == null ? '' : Strings.tutorialText(s.id, facts);
  }

  /// What the step texts are built from.
  TutorialFacts get facts {
    final c = controller;
    final round = tutorial.script.rounds[c.state.round];
    final check = c.state.phase == Phase.spell ? c.check : null;
    return TutorialFacts(
      state: c.state,
      items: c.assets.itemBook,
      word: round?.word,
      preview: check?.preview,
      drawCount: c.engine.drawCountOf(_me),
    );
  }

  PlayerState get _me => controller.state.players[me];

  /// A screen reports something that happened (see `TutorialEvents`).
  void event(String name) {
    _events.add('$name@${controller.state.round}');
    _check();
  }

  /// The player tapped Next.
  void next() {
    if (step?.until == TutorialUntil.next) _advance();
  }

  /// The player ended the tutorial early, or left at the end.
  void leave() {
    _finish();
    onLeave();
  }

  /// The player chose to finish the game against the computer. If the game
  /// asks first, the tutorial is hidden until the player answers; if they
  /// cancel, its last step comes back.
  Future<void> keepPlaying() async {
    if (_asking) return;
    _asking = true;
    if (!_disposed) notifyListeners();
    final kept = await onKeepPlaying();
    _asking = false;
    if (kept) {
      _finish();
    } else if (!_disposed) {
      notifyListeners();
    }
  }

  void _finish() {
    if (_finished) return;
    _finished = true;
    if (!_disposed) notifyListeners();
  }

  void _advance() {
    if (_index >= tutorial.steps.length - 1) {
      _finish();
      return;
    }
    _index++;
    _enterStep();
    _check(notify: true);
  }

  void _enterStep() {
    _rerollsAtStep = controller.rerolls;
  }

  /// Moves past every step that is already done.
  void _check({bool notify = false}) {
    if (_disposed) return;
    var moved = notify;
    while (!_finished && _done(tutorial.steps[_index])) {
      if (_index >= tutorial.steps.length - 1) {
        _finished = true;
      } else {
        _index++;
        _enterStep();
      }
      moved = true;
    }
    // The game changed: the text may say something new.
    if (moved || !_finished) notifyListeners();
  }

  bool _done(TutorialStep s) {
    final c = controller;
    final st = c.state;
    final p = _me;
    final mine = st.active == me;
    switch (s.until) {
      case TutorialUntil.next:
      case TutorialUntil.end:
        return false;
      case TutorialUntil.owns:
        return p.ownedTiles
                .where((x) => x.letter == s.letter && !x.isStarter)
                .length >=
            (s.count ?? 1);
      case TutorialUntil.star:
        return p.ownedTiles.any(
          (x) => x.letter == s.letter && x.star >= (s.star ?? 1),
        );
      case TutorialUntil.spelling:
        return st.phase == Phase.spell && mine;
      case TutorialUntil.word:
        final word = tutorial.script.rounds[st.round]?.word;
        return st.phase == Phase.spell &&
            c.check.isOk &&
            (word == null || c.check.word == word);
      case TutorialUntil.submitted:
        return !(st.phase == Phase.spell && mine);
      case TutorialUntil.showdownDone:
        return _events.contains('${TutorialEvents.showdownDone}@${st.round}');
      case TutorialUntil.tileExplained:
        return _events.contains('${TutorialEvents.tileExplained}@${st.round}');
      case TutorialUntil.round:
        return st.round >= (s.round ?? st.round);
      case TutorialUntil.myShop:
        return st.phase == Phase.shop && mine;
      case TutorialUntil.revealDone:
        return c.upgrades.isEmpty;
      case TutorialUntil.rerolled:
        return c.rerolls > _rerollsAtStep;
      case TutorialUntil.itemInTray:
        return p.itemTray.contains(s.item);
      case TutorialUntil.attached:
        return p.ownedTiles.fold<int>(0, (n, x) => n + x.items.length) >=
            (s.count ?? 1);
      case TutorialUntil.locked:
        return p.shopLocked;
      case TutorialUntil.drafting:
        return st.phase == Phase.draft;
      case TutorialUntil.myDraftPick:
        return st.phase == Phase.draft && st.draft?.picker == me;
      case TutorialUntil.draftChosen:
        return c.draftChoice != null;
      case TutorialUntil.draftTaken:
        return st.phase != Phase.draft;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    controller.removeListener(_check);
    super.dispose();
  }
}

/// The event names the screens send (kept here so the director does not
/// depend on the layer).
abstract final class TutorialEvents {
  static const showdownDone = 'showdownDone';
  static const tileExplained = 'tileExplained';
}
