import 'package:material_ui/material_ui.dart';

import '../game_controller.dart';
import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';
import '../widgets/effects.dart';
import '../widgets/game_button.dart';
import '../widgets/motion.dart';

/// The winner (or the players who share the win), with three players
/// what everyone has left, then every round's words and scores.
class GameOverScreen extends StatelessWidget {
  const GameOverScreen({super.key, required this.controller, required this.onMenu});

  final GameController controller;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final state = controller.state;
    final winners = [for (final w in state.winners) state.players[w].name];
    // What everyone has left, the most first (worth showing only when the
    // game has more than a winner and a loser).
    final byHp = [...state.players]..sort((a, b) => b.hp.compareTo(a.hp));
    final standing = [for (final p in byHp) (p.name, p.hp < 0 ? 0 : p.hp)];
    final gap = SizedBox(height: layout.px('padding'));

    TextStyle cell(bool bold, {bool win = false}) => layout.textStyle(
        'smallText', win ? theme.highlight : theme.text,
        weight: bold ? FontWeight.bold : null);

    String entry(int round, int p) {
      final s = state.history[round].scores[p];
      return s.isPass ? '${Strings.passed} (0)' : '${s.word} (${s.total})';
    }

    return Center(
      child: SizedBox(
        width: layout.px('contentWidth'),
        child: Column(
          children: [
            SizedBox(height: layout.px('sectionGap')),
            Sparks(
              child: Appear(
                child: Text(
                    winners.length == 1
                        ? Strings.winsGame(winners.single)
                        : Strings.shareWin(winners),
                    textAlign: TextAlign.center,
                    style: layout.textStyle('titleText', theme.highlight,
                        weight: FontWeight.bold)),
              ),
            ),
            Text(Strings.afterRounds(state.history.length),
                style: layout.textStyle('bodyText', theme.textMuted)),
            if (state.players.length > 2)
              Text(Strings.hpLeft(standing),
                  key: const ValueKey('hp-left'),
                  textAlign: TextAlign.center,
                  style: layout.textStyle('bodyText', theme.text)),
            gap,
            Expanded(
              child: SingleChildScrollView(
                child: Table(
                  columnWidths: const {0: IntrinsicColumnWidth()},
                  children: [
                    TableRow(children: [
                      const SizedBox.shrink(),
                      for (final p in state.players)
                        Padding(
                          padding: EdgeInsets.only(left: layout.px('padding')),
                          child: Text(p.name, style: cell(true)),
                        ),
                    ]),
                    for (var r = 0; r < state.history.length; r++)
                      TableRow(children: [
                        Text(Strings.round(state.history[r].round),
                            style: layout.textStyle('smallText', theme.textMuted)),
                        for (var p = 0; p < state.players.length; p++)
                          Padding(
                            padding: EdgeInsets.only(left: layout.px('padding')),
                            child: Text(entry(r, p),
                                style: cell(false,
                                    win: !state.history[r].isTie &&
                                        state.history[r].best.contains(p))),
                          ),
                      ]),
                  ],
                ),
              ),
            ),
            gap,
            ButtonRow(children: [
              GameButton(
                label: Strings.titleScreen,
                kind: GameButtonKind.secondary,
                onPressed: onMenu,
              ),
              GameButton(label: Strings.rematch, onPressed: controller.rematch),
            ]),
            SizedBox(height: layout.px('sectionGap')),
          ],
        ),
      ),
    );
  }
}
