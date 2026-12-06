import 'package:material_ui/material_ui.dart';

import '../theme/game_layout.dart';
import '../theme/game_theme.dart';

enum GameButtonKind { primary, secondary }

/// The game's button, one size everywhere (theme sizes `buttonHeight`,
/// `buttonPadding`, `buttonText`). Disabled when [onPressed] is null.
///
/// A button that can be pressed stands a little above the table: its face
/// is lit from above and it has a lower edge in a darker shade (theme sizes
/// `buttonEdge`, `buttonEdgeShade`, `buttonFaceTop`, `buttonFaceBottom`).
/// While pressed, the face moves down onto the edge. A disabled button is
/// flat. The edge is drawn below the button's own box, so it changes no
/// layout.
class GameButton extends StatefulWidget {
  const GameButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.kind = GameButtonKind.primary,
    this.width,
  });

  final String label;
  final VoidCallback? onPressed;
  final GameButtonKind kind;

  /// Pixel width; defaults to fitting the label.
  final double? width;

  @override
  State<GameButton> createState() => _GameButtonState();
}

class _GameButtonState extends State<GameButton> {
  bool _down = false;

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final enabled = widget.onPressed != null;

    final Color fill;
    final Color text;
    if (!enabled) {
      fill = theme.color('buttonDisabled');
      text = theme.color('buttonDisabledText');
    } else if (widget.kind == GameButtonKind.primary) {
      fill = theme.button;
      text = theme.buttonText;
    } else {
      fill = theme.color('buttonSecondary');
      text = theme.color('buttonSecondaryText');
    }
    final radius = BorderRadius.circular(layout.px('buttonRadius'));
    // How far the face stands above its edge now.
    final edge = enabled ? layout.px('buttonEdge') : 0.0;
    final raised = enabled && _down ? 0.0 : edge;

    return Transform.translate(
      offset: Offset(0, edge - raised),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: enabled ? null : fill,
          gradient: enabled ? theme.face(fill, 'buttonFace') : null,
          borderRadius: radius,
          boxShadow: [
            if (raised > 0)
              BoxShadow(
                color: GameTheme.shade(fill, theme.size('buttonEdgeShade')),
                offset: Offset(0, raised),
              ),
          ],
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: radius,
            onTap: widget.onPressed,
            onHighlightChanged: (down) {
              if (mounted) setState(() => _down = down);
            },
            child: Container(
              width: widget.width,
              height: layout.px('buttonHeight'),
              padding:
                  EdgeInsets.symmetric(horizontal: layout.px('buttonPadding')),
              // widthFactor 1: as wide as the label, not the whole parent.
              child: Center(
                widthFactor: 1,
                child: Text(
                  widget.label,
                  maxLines: 1,
                  style: layout.textStyle('buttonText', text,
                      weight: FontWeight.bold),
                ),
              ),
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
