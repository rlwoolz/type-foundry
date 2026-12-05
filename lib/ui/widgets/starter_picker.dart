import 'package:material_ui/material_ui.dart';

import '../../engine/tile.dart';
import '../../engine/tuning.dart';
import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';
import 'game_button.dart';
import 'tile_view.dart';

/// A Gold's reward: asks which starting tile to remove from the game, or
/// none. Tap a starter to pick it, then Remove; Keep them all declines.
/// Shown over the shop (dimmed behind it) until the player decides.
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
    final width = layout.px('starterPickerWidth');
    final picked = [
      for (final x in widget.starters)
        if (x.id == _picked) x
    ];
    return ColoredBox(
      color: theme.color('scrim'),
      child: Center(
        child: Container(
          width: width + pad + pad,
          padding: EdgeInsets.all(pad),
          decoration: BoxDecoration(
            color: theme.panel,
            borderRadius: BorderRadius.circular(layout.px('panelRadius')),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(Strings.removeStarterTitle,
                  textAlign: TextAlign.center,
                  style: layout.textStyle('headingText', theme.highlight,
                      weight: FontWeight.bold)),
              SizedBox(height: layout.px('tileGap')),
              Text(
                  Strings.removeStarterBody(
                      Strings.starName(widget.tuning.maxStar)),
                  textAlign: TextAlign.center,
                  style: layout.textStyle('bodyText', theme.textMuted)),
              SizedBox(height: layout.px('sectionGap')),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: layout.px('tileGap'),
                runSpacing: layout.px('tileGap'),
                children: [
                  for (final x in widget.starters)
                    TileView.forTile(x, widget.tuning,
                        key: ValueKey('remove-${x.id}'),
                        highlighted: x.id == _picked,
                        onTap: () => setState(
                            () => _picked = _picked == x.id ? null : x.id)),
                ],
              ),
              SizedBox(height: layout.px('sectionGap')),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  GameButton(
                    kind: GameButtonKind.secondary,
                    label: Strings.keepStarters,
                    onPressed: widget.onKeep,
                  ),
                  SizedBox(width: pad),
                  GameButton(
                    label: picked.isEmpty
                        ? Strings.removeStarter
                        : Strings.removeStarterNamed(picked.first.letter),
                    onPressed: picked.isEmpty
                        ? null
                        : () => widget.onRemove(picked.first.id),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
