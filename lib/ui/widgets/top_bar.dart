import 'package:material_ui/material_ui.dart';

import '../../engine/game_state.dart';
import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';
import '../tutorial/tutorial_layer.dart';
import 'game_button.dart';
import 'hp_bar.dart';

/// Always-visible game info: menu, round, both HP bars and last round's
/// words. Shows nothing secret from the current round.
class TopBar extends StatelessWidget {
  const TopBar({super.key, required this.state, required this.onMenu});

  final GameState state;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final last = state.lastResult;
    final gap = SizedBox(width: layout.px('sectionGap'));

    return Container(
      height: layout.px('topBarHeight'),
      color: theme.panel,
      padding: EdgeInsets.symmetric(horizontal: layout.px('padding')),
      child: Row(
        children: [
          GameButton(
            label: Strings.menu,
            onPressed: onMenu,
            kind: GameButtonKind.secondary,
          ),
          gap,
          Text(Strings.round(state.round),
              style: layout.textStyle('bodyText', theme.text,
                  weight: FontWeight.bold)),
          gap,
          if (last != null)
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  for (final p in last.order)
                    Text(
                      Strings.lastWord(state.players[p].name,
                          last.scores[p].word, last.scores[p].total),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: layout.textStyle('smallText', theme.textMuted),
                    ),
                ],
              ),
            )
          else
            const Spacer(),
          TutorialTarget(
            id: TutorialIds.topBarHp,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                for (var i = 0; i < state.players.length; i++) ...[
                  gap,
                  HpBar(
                    name: state.players[i].name,
                    hp: state.players[i].hp,
                    maxHp: state.tuning.startingHp,
                    highlighted: i == state.active &&
                        (state.phase == Phase.handoff ||
                            state.phase == Phase.shop ||
                            state.phase == Phase.spell),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
