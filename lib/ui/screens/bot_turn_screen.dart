import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../game_controller.dart';
import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';
import '../widgets/bot_thinking.dart';
import '../widgets/top_bar.dart';

/// The computer's turn: a short wait while it shops and spells in secret.
/// Its word is revealed at the showdown, like a person's.
class BotTurnScreen extends StatelessWidget {
  const BotTurnScreen({super.key, required this.controller, required this.onMenu});

  final GameController controller;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final state = controller.state;
    final name = state.activePlayer.name;
    final gap = SizedBox(height: layout.px('padding'));
    final pick = controller.unseenBotPick;

    return Column(
      children: [
        TopBar(state: state, onMenu: onMenu),
        Expanded(
          child: Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(Strings.round(state.round),
                    style: layout.textStyle('bodyText', theme.textMuted)),
                gap,
                Text(Strings.botTurn(name),
                    style: layout.textStyle('titleText', theme.text,
                        weight: FontWeight.bold)),
                gap,
                Text(Strings.botThinking,
                    style: layout.textStyle('bodyText', theme.textMuted)),
                SizedBox(height: layout.px('sectionGap')),
                BotThinking(
                  // A new bar for each turn: two computer players can
                  // play one after the other.
                  key: ValueKey('bot-turn-${state.round}-${state.active}'),
                  durationKey: 'botThink',
                  onDone: () => unawaited(controller.playBotTurn()),
                ),
                if (pick != null) ...[
                  SizedBox(height: layout.px('sectionGap')),
                  Text(
                      Strings.draftTook(state.players[pick.$1].name,
                          Strings.itemName(pick.$2)),
                      style: layout.textStyle('bodyText', theme.highlight,
                          weight: FontWeight.bold)),
                ],
              ],
            ),
          ),
        ),
      ],
    );
  }
}
