import 'package:material_ui/material_ui.dart';

import '../game_controller.dart';
import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';
import '../widgets/game_button.dart';
import '../widgets/top_bar.dart';

/// "Pass to …" screen between turns. Shows nothing secret.
class CurtainScreen extends StatelessWidget {
  const CurtainScreen({super.key, required this.controller, required this.onMenu});

  final GameController controller;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final state = controller.state;
    final name = state.activePlayer.name;
    final gap = SizedBox(height: layout.px('padding'));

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
                Text(Strings.passTo(name),
                    style: layout.textStyle('titleText', theme.text,
                        weight: FontWeight.bold)),
                gap,
                Text(Strings.noPeeking,
                    style: layout.textStyle('bodyText', theme.textMuted)),
                SizedBox(height: layout.px('sectionGap')),
                GameButton(
                  label: Strings.readyButton(name),
                  onPressed: controller.startTurn,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
