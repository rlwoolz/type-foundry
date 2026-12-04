import 'package:material_ui/material_ui.dart';

import '../../engine/game_engine.dart';
import '../game_controller.dart';
import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';
import '../widgets/game_button.dart';
import '../widgets/tile_view.dart';
import '../widgets/top_bar.dart';

/// A player's private turn: build a word from the hand and lock it in.
/// Tap a hand tile to add it to the word; tap a word tile to take it back.
class TurnScreen extends StatelessWidget {
  const TurnScreen({super.key, required this.controller, required this.onMenu});

  final GameController controller;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final c = controller;
    final state = c.state;
    final tuning = state.tuning;
    final check = c.check;
    final gap = SizedBox(height: layout.px('padding'));

    final maxWord = tuning.handSize + tuning.maxExtraDraw;
    final wordRow = TileRow(children: [
      for (var i = 0; i < maxWord; i++)
        if (i < c.word.length)
          TileView.forTile(c.handTile(c.word[i])!, tuning,
              key: ValueKey('word-${c.word[i]}'),
              onTap: () => c.toggleTile(c.word[i]))
        else
          const TileSlot(),
    ]);

    final handRow = TileRow(children: [
      for (final id in c.handOrder)
        if (c.word.contains(id) || c.handTile(id) == null)
          const TileSlot()
        else
          TileView.forTile(c.handTile(id)!, tuning,
              key: ValueKey('hand-$id'), onTap: () => c.toggleTile(id)),
    ]);

    final (String message, Color color) = switch (check.status) {
      WordStatus.empty => (Strings.tapToSpell, theme.textMuted),
      WordStatus.tooShort => (Strings.tooShort(tuning.minWordLength), theme.textMuted),
      WordStatus.notAWord => (Strings.notAWord(check.word), theme.danger),
      WordStatus.alreadyPlayed => (Strings.alreadyPlayed(check.word), theme.danger),
      WordStatus.ok => (Strings.wordScore(check.word, check.preview!.total), theme.color('ok')),
    };

    return Column(
      children: [
        TopBar(state: state, onMenu: onMenu),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('${state.activePlayer.name}: ${Strings.yourTurn}',
                      style: layout.textStyle('bodyText', theme.textMuted)),
                  gap,
                  wordRow,
                  gap,
                  Text(message,
                      style: layout.textStyle('bodyText', color,
                          weight: FontWeight.bold)),
                  gap,
                  handRow,
                  SizedBox(height: layout.px('sectionGap')),
                  ButtonRow(children: [
                    GameButton(
                      label: Strings.clear,
                      kind: GameButtonKind.secondary,
                      onPressed: c.word.isEmpty ? null : c.clearWord,
                    ),
                    GameButton(
                      label: Strings.shuffle,
                      kind: GameButtonKind.secondary,
                      onPressed: c.shuffleHand,
                    ),
                    GameButton(
                      label: Strings.pass,
                      kind: GameButtonKind.secondary,
                      onPressed: () => _confirmPass(context),
                    ),
                    GameButton(
                      label: Strings.playWord,
                      onPressed: check.isOk ? c.submitWord : null,
                    ),
                  ]),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _confirmPass(BuildContext context) async {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: theme.panel,
        title: Text(Strings.passConfirmTitle,
            style: layout.textStyle('headingText', theme.text)),
        content: Text(Strings.passConfirmBody,
            style: layout.textStyle('bodyText', theme.textMuted)),
        actions: [
          GameButton(
            label: Strings.cancel,
            kind: GameButtonKind.secondary,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          GameButton(
            label: Strings.pass,
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
      ),
    );
    if (ok == true) controller.pass();
  }
}
