import 'package:material_ui/material_ui.dart';

import '../theme/game_layout.dart';
import '../theme/game_theme.dart';

enum GameButtonKind { primary, secondary }

/// The game's button. Disabled when [onPressed] is null.
class GameButton extends StatelessWidget {
  const GameButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = GameButtonKind.primary,
    this.width,
    this.small = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final GameButtonKind kind;

  /// Pixel width; defaults to fitting the label.
  final double? width;

  /// A lower button with smaller text (the tutorial's buttons).
  final bool small;

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final enabled = onPressed != null;

    final Color fill;
    final Color text;
    if (!enabled) {
      fill = theme.color('buttonDisabled');
      text = theme.color('buttonDisabledText');
    } else if (kind == GameButtonKind.primary) {
      fill = theme.button;
      text = theme.buttonText;
    } else {
      fill = theme.color('buttonSecondary');
      text = theme.color('buttonSecondaryText');
    }
    final radius = BorderRadius.circular(layout.px('buttonRadius'));

    return Material(
      color: fill,
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onPressed,
        child: Container(
          width: width,
          height: layout.px(small ? 'smallButtonHeight' : 'buttonHeight'),
          padding: EdgeInsets.symmetric(
              horizontal:
                  layout.px(small ? 'smallButtonPadding' : 'buttonPadding')),
          // widthFactor 1: as wide as the label, not the whole parent.
          child: Center(
            widthFactor: 1,
            child: Text(
              label,
              maxLines: 1,
              style: layout.textStyle(
                  small ? 'smallButtonText' : 'buttonText', text,
                  weight: FontWeight.bold),
            ),
          ),
        ),
      ),
    );
  }
}

/// A row of buttons with the theme's section gap between them.
class ButtonRow extends StatelessWidget {
  const ButtonRow({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final gap = GameLayout.of(context).px('padding');
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < children.length; i++) ...[
          if (i > 0) SizedBox(width: gap),
          children[i],
        ],
      ],
    );
  }
}
