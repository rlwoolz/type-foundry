import 'package:material_ui/material_ui.dart';

import '../../engine/game_state.dart';
import '../game_controller.dart';
import '../theme/game_theme.dart';
import '../widgets/motion.dart';
import 'bot_turn_screen.dart';
import 'curtain_screen.dart';
import 'draft_screen.dart';
import 'game_over_screen.dart';
import 'shop_screen.dart';
import 'showdown_screen.dart';
import 'turn_screen.dart';

/// Hosts a game: shows the right screen for the current phase.
/// "Menu" returns to the title screen; the game is already saved.
class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.controller});

  final GameController controller;

  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  @override
  void dispose() {
    widget.controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    void toMenu() => Navigator.of(context).pop();

    return Scaffold(
      backgroundColor: context.gameTheme.table,
      body: ListenableBuilder(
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
      ),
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
