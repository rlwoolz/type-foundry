import 'package:material_ui/material_ui.dart';

import '../../engine/game_state.dart';
import '../game_controller.dart';
import '../strings.dart';
import '../theme/game_theme.dart';
import '../tutorial/tutorial.dart';
import '../tutorial/tutorial_director.dart';
import '../tutorial/tutorial_layer.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/motion.dart';
import '../widgets/table_background.dart';
import 'bot_turn_screen.dart';
import 'curtain_screen.dart';
import 'draft_screen.dart';
import 'game_over_screen.dart';
import 'shop_screen.dart';
import 'showdown_screen.dart';
import 'turn_screen.dart';

/// Hosts a game: shows the right screen for the current phase.
/// "Menu" returns to the title screen; the game is already saved.
///
/// With a [tutorial], its steps run over the game (see [TutorialDirector]).
class GameScreen extends StatefulWidget {
  const GameScreen({
    super.key,
    required this.controller,
    this.tutorial,
    this.hasSavedGame = false,
  });

  final GameController controller;
  final Tutorial? tutorial;

  /// Keeping the tutorial's game replaces a saved game: ask first.
  final bool hasSavedGame;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  TutorialDirector? _director;
  TutorialLayerState? _layer;

  @override
  void initState() {
    super.initState();
    if (widget.tutorial case final Tutorial t) {
      _director = TutorialDirector(
        tutorial: t,
        controller: widget.controller,
        onLeave: _leave,
        onKeepPlaying: _keep,
      )..addListener(_tutorialChanged);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final d = _director;
    if (d == null || _layer != null) return;
    _layer = TutorialLayer.of(context);
    // Shown once this screen has been built, so the layer is not rebuilt
    // while the app is building.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && d.step != null) _layer?.attach(d);
    });
  }

  @override
  void dispose() {
    final d = _director;
    if (d != null) {
      // Not while the tree is being torn down: after this frame.
      final layer = _layer;
      WidgetsBinding.instance.addPostFrameCallback((_) => layer?.detach(d));
      d.dispose();
    }
    widget.controller.dispose();
    super.dispose();
  }

  /// The tutorial is over: stop showing it.
  void _tutorialChanged() {
    final d = _director;
    if (d != null && d.step == null) _layer?.detach(d);
  }

  void _leave() {
    if (mounted) Navigator.of(context).pop();
  }

  Future<bool> _keep() async {
    if (widget.hasSavedGame &&
        !await confirmAction(context,
            title: Strings.keepGameTitle,
            body: Strings.keepGameBody,
            confirmLabel: Strings.keepPlaying)) {
      return false;
    }
    widget.controller.keepGame();
    return true;
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    void toMenu() => Navigator.of(context).pop();

    return Scaffold(
      backgroundColor: context.gameTheme.table,
      body: TableBackground(child: ListenableBuilder(
        listenable: c,
        builder: (context, _) {
          final s = c.state;
          final curtain = c.resumeCurtain || s.phase == Phase.handoff;
          // Each new screen fades in from the table. Only the new screen
          // is shown: the old one never lingers, so a player's tiles are
          // never visible to the next player.
          return Appear(
            key: ValueKey(
                'screen-${s.round}-${s.active}-${s.phase.name}-$curtain'),
            entrance: Entrance.fade,
            child: _screen(c, curtain, toMenu),
          );
        },
      )),
    );
  }

  Widget _screen(GameController c, bool curtain, VoidCallback toMenu) {
    if (c.isBotTurn) return BotTurnScreen(controller: c, onMenu: toMenu);
    if (curtain) return CurtainScreen(controller: c, onMenu: toMenu);
    switch (c.state.phase) {
      case Phase.shop:
        return ShopScreen(controller: c, onMenu: toMenu);
      case Phase.spell:
        return TurnScreen(controller: c, onMenu: toMenu);
      case Phase.showdown:
        // Keyed by round so the animation restarts each round.
        return ShowdownScreen(key: ValueKey(c.state.round), controller: c);
      case Phase.gameOver:
        return GameOverScreen(controller: c, onMenu: toMenu);
      case Phase.draft:
        return DraftScreen(controller: c, onMenu: toMenu);
      case Phase.handoff:
        return CurtainScreen(controller: c, onMenu: toMenu);
    }
  }
}
