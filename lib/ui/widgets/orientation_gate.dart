import 'package:material_ui/material_ui.dart';

import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';

/// The game is landscape only. In portrait, show a "turn sideways" message
/// over the game (web on iPad cannot lock orientation).
///
/// The game stays in place under the message, so turning the device to
/// portrait and back loses nothing: the tutorial, the screen in view, a
/// word being spelled and any open dialog all stay as they were. While
/// hidden, the game is laid out as if the device were sideways, takes no
/// taps and pauses its animations.
class OrientationGate extends StatelessWidget {
  const OrientationGate({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final portrait = layout.isPortrait;
    final media = MediaQuery.of(context);
    final gameSize = portrait ? media.size.flipped : media.size;
    final theme = context.gameTheme;
    // The same widgets in both orientations, so the game is never rebuilt.
    return Stack(
      fit: StackFit.expand,
      children: [
        Offstage(
          offstage: portrait,
          child: TickerMode(
            enabled: !portrait,
            child: MediaQuery(
              data: media.copyWith(size: gameSize),
              child: OverflowBox(
                alignment: Alignment.topLeft,
                minWidth: gameSize.width,
                maxWidth: gameSize.width,
                minHeight: gameSize.height,
                maxHeight: gameSize.height,
                child: child,
              ),
            ),
          ),
        ),
        if (portrait)
          // Material supplies the default text style (it sits above the
          // Scaffold).
          Material(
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
          ),
      ],
    );
  }
}
