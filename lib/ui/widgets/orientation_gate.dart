import 'package:material_ui/material_ui.dart';

import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';

/// The game is landscape only. In portrait, show a "turn sideways" message
/// instead of the game (web on iPad cannot lock orientation).
class OrientationGate extends StatelessWidget {
  const OrientationGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    if (!layout.isPortrait) return child;
    final theme = context.gameTheme;
    // Material supplies the default text style (it sits above the Scaffold).
    return Material(
      color: theme.table,
      child: Center(
        child: Padding(
          padding: EdgeInsets.all(layout.px('padding')),
          child: Text(
            Strings.rotateDevice,
            textAlign: TextAlign.center,
            style: layout.textStyle('titleText', theme.text),
          ),
        ),
      ),
    );
  }
}
