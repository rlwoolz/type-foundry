import 'package:material_ui/material_ui.dart';

import '../../engine/tile.dart';
import '../../engine/tuning.dart';
import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';

/// The only widget that draws a letter tile.
///
/// Uses the theme's tile-face image when one is set, otherwise draws a
/// rounded square. Colour comes from rarity (null = starter), border from star.
class TileView extends StatelessWidget {
  const TileView({
    super.key,
    required this.letter,
    required this.value,
    this.rarityId,
    this.star = 0,
    this.highlighted = false,
    this.dimmed = false,
    this.showValue = true,
    this.size,
    this.onTap,
  });

  /// A view of an engine [Tile].
  factory TileView.forTile(
    Tile tile,
    Tuning tuning, {
    Key? key,
    bool highlighted = false,
    bool dimmed = false,
    double? size,
    VoidCallback? onTap,
  }) =>
      TileView(
        key: key,
        letter: tile.letter,
        value: tile.baseValue(tuning),
        rarityId: tile.isStarter ? null : tuning.rarities[tile.rarity].id,
        star: tile.star,
        highlighted: highlighted,
        dimmed: dimmed,
        size: size,
        onTap: onTap,
      );

  final String letter;
  final int value;

  /// Null for starter tiles.
  final String? rarityId;
  final int star;
  final bool highlighted;
  final bool dimmed;
  final bool showValue;

  /// Pixel size; defaults to one layout unit.
  final double? size;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final s = size ?? layout.unit;
    final isStarter = rarityId == null;

    final imagePath = isStarter
        ? theme.imagePath('starterFace')
        : theme.imagePath('tileFaces', index: star);

    final borderColor = highlighted
        ? theme.highlight
        : (isStarter ? theme.tileFill(null) : theme.starBorder(star));
    final border = theme.starBorderWidth(isStarter ? 0 : star) * s;

    Widget tile = Container(
      width: s,
      height: s,
      decoration: BoxDecoration(
        color: theme.tileFill(rarityId),
        borderRadius: BorderRadius.circular(theme.size('tileRadius') * s),
        border: Border.all(color: borderColor, width: border),
        image: imagePath == null
            ? null
            : DecorationImage(image: AssetImage(imagePath), fit: BoxFit.cover),
      ),
      child: Stack(
        children: [
          Center(
            child: Text(
              letter,
              style: TextStyle(
                fontFamily: theme.fontFamily,
                fontSize: theme.size('tileLetter') * s,
                color: theme.tileText,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          // One pip per star above the first: Silver ★, Gold ★★.
          if (!isStarter && star > 0)
            Positioned(
              left: border,
              top: 0,
              child: Text(
                Strings.starPip * star,
                style: TextStyle(
                  fontFamily: theme.fontFamily,
                  fontSize: theme.size('tilePip') * s,
                  color: theme.starBorder(star),
                ),
              ),
            ),
          if (showValue)
            Positioned(
              right: border * 2,
              bottom: border,
              child: Text(
                '$value',
                style: TextStyle(
                  fontFamily: theme.fontFamily,
                  fontSize: theme.size('tileValue') * s,
                  color: theme.tileText,
                ),
              ),
            ),
        ],
      ),
    );

    if (dimmed) {
      tile = Opacity(opacity: theme.size('dimmedOpacity'), child: tile);
    }
    if (onTap != null) {
      // React on touch-down: instant, and quick successive taps are never
      // swallowed by gesture disambiguation.
      tile = Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => onTap!(),
        child: tile,
      );
    }
    return tile;
  }
}

/// An empty place where a tile can go.
class TileSlot extends StatelessWidget {
  const TileSlot({super.key, this.size});

  final double? size;

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final s = size ?? layout.unit;
    return Container(
      width: s,
      height: s,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(theme.size('tileRadius') * s),
        border: Border.all(
            color: theme.color('slot'), width: theme.size('slotBorder') * s),
      ),
    );
  }
}

/// A row of tiles/slots with the theme's tile gap between them.
class TileRow extends StatelessWidget {
  const TileRow({super.key, required this.children, this.size});

  final List<Widget> children;
  final double? size;

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final s = size ?? layout.unit;
    final gap = layout.theme.size('tileGap') * s;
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
