import 'package:material_ui/material_ui.dart';

import '../../engine/player_state.dart';
import '../../engine/tile.dart';
import '../../engine/tuning.dart';
import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';
import 'game_button.dart';
import 'tile_view.dart';

/// Tiles in the order the game shows them: A to Z, and within a letter the
/// strongest first, starters last.
List<Tile> showOrder(Iterable<Tile> tiles) {
  int rank(Tile x) => x.isStarter ? -1 : x.star;
  return tiles.toList()
    ..sort((a, b) => a.letter == b.letter
        ? rank(b) - rank(a)
        : a.letter.compareTo(b.letter));
}

/// A look at every tile [player] owns, over the screen it was opened from
/// (dimmed behind it): what they draw from, and their bench. Each tile shows
/// its item slots; hover or hold one to read its items. Close, or a tap
/// outside the panel, hides it.
class TilesPanel extends StatelessWidget {
  const TilesPanel({
    super.key,
    required this.player,
    required this.tuning,
    required this.onClose,
  });

  final PlayerState player;
  final Tuning tuning;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final pad = layout.px('padding');
    final gap = layout.px('tileGap');
    final width = layout.px('overlayPanelWidth');
    final label = layout.px('rowLabel');
    final size = layout.px('panelTile');

    Widget row(String name, List<Tile> tiles) => Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: label,
              child: Text(name,
                  style: layout.textStyle('bodyText', theme.textMuted,
                      weight: FontWeight.bold)),
            ),
            SizedBox(
              width: width - label,
              child: Wrap(
                spacing: gap,
                runSpacing: gap,
                children: [
                  for (final x in tiles)
                    TileView.forTile(x, tuning,
                        key: ValueKey('panel-${x.id}'), size: size),
                ],
              ),
            ),
          ],
        );

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onClose,
      child: ColoredBox(
        color: theme.color('scrim'),
        child: Center(
          // Taps inside the panel don't close it.
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () {},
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
                  Text(Strings.tilesOf(player.name),
                      textAlign: TextAlign.center,
                      style: layout.textStyle('headingText', theme.highlight,
                          weight: FontWeight.bold)),
                  SizedBox(height: layout.px('sectionGap')),
                  row(Strings.inPlayRow, showOrder(player.deck)),
                  if (player.bench.isNotEmpty) ...[
                    SizedBox(height: pad),
                    row(Strings.benchRow, player.bench),
                  ],
                  SizedBox(height: layout.px('sectionGap')),
                  GameButton(
                    kind: GameButtonKind.secondary,
                    label: Strings.close,
                    onPressed: onClose,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
