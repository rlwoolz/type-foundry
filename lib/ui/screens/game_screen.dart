import 'package:material_ui/material_ui.dart';

import '../../engine/game_state.dart';
import '../game_controller.dart';
import '../theme/game_theme.dart';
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
          final phase = c.state.phase;
          if (c.resumeCurtain || phase == Phase.handoff) {
            return CurtainScreen(controller: c, onMenu: toMenu);
          }
          switch (phase) {
            case Phase.shop:
              return ShopScreen(controller: c, onMenu: toMenu);
            case Phase.spell:
              return TurnScreen(controller: c, onMenu: toMenu);
            case Phase.showdown:
              // Keyed by round so the animation restarts each round.
              return ShowdownScreen(
                  key: ValueKey(c.state.round), controller: c);
            case Phase.gameOver:
              return GameOverScreen(controller: c, onMenu: toMenu);
            case Phase.draft:
              return DraftScreen(controller: c, onMenu: toMenu);
            case Phase.handoff:
              return CurtainScreen(controller: c, onMenu: toMenu);
          }
        },
      ),
    );
  }
}
