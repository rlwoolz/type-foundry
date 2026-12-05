import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../engine/tile.dart';
import '../../engine/tuning.dart';
import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';
import 'confirm_dialog.dart';
import 'game_button.dart';
import 'tile_view.dart';

/// A Gold's reward: asks which starting tile to remove from the game, or
/// none. Tap a starter to pick it, then Remove; Keep them all declines.
/// Shown over the shop (dimmed behind it) until the player decides, as a
/// [GameDialog], as wide as the row of starters needs.
class StarterPicker extends StatefulWidget {
  const StarterPicker({
    super.key,
    required this.starters,
    required this.tuning,
    required this.onRemove,
    required this.onKeep,
  });

  /// The player's starters, in the order shown.
  final List<Tile> starters;
  final Tuning tuning;
  final ValueChanged<int> onRemove;
  final VoidCallback onKeep;

  @override
  State<StarterPicker> createState() => _StarterPickerState();
}

class _StarterPickerState extends State<StarterPicker> {
  int? _picked;

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final pad = layout.px('padding');
    final size = layout.px('panelTile');
    final gap = layout.theme.size('tileGap') * size;
    final n = widget.starters.length;
    // One row of starters, plus the panel's padding (a little spare so the
    // row never wraps from rounding).
    final row = n * size + (n - 1) * gap + gap;
    final width = math.max(layout.px('dialogWidth'), row + pad + pad);
    final picked = [
      for (final x in widget.starters)
        if (x.id == _picked) x
    ];
    // The dimming takes taps outside the panel, so the shop under it
    // stays still until the player decides.
    return Stack(
      fit: StackFit.expand,
      children: [
        ColoredBox(color: theme.color('scrim')),
        GameDialog(
          width: width,
          title: GameDialog.titleText(context, Strings.removeStarterTitle),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                  Strings.removeStarterBody(
                      Strings.starName(widget.tuning.maxStar)),
                  style: layout.textStyle('dialogText', theme.textMuted)),
              SizedBox(height: pad),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final x in widget.starters)
                    TileView.forTile(x, widget.tuning,
                        key: ValueKey('remove-${x.id}'),
                        size: size,
                        highlighted: x.id == _picked,
                        onTap: () => setState(
                            () => _picked = _picked == x.id ? null : x.id)),
                ],
              ),
            ],
          ),
          actions: [
            GameButton(
              kind: GameButtonKind.secondary,
              label: Strings.keepStarters,
              onPressed: widget.onKeep,
            ),
            GameButton(
              label: picked.isEmpty
                  ? Strings.removeStarter
                  : Strings.removeStarterNamed(picked.first.letter),
              onPressed:
                  picked.isEmpty ? null : () => widget.onRemove(picked.first.id),
            ),
          ],
        ),
      ],
    );
  }
}
