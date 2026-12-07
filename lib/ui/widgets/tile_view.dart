import 'package:material_ui/material_ui.dart';

import '../../engine/tile.dart';
import '../../engine/tuning.dart';
import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';
import '../theme/marks.dart';
import 'item_tile.dart';
import 'peek.dart';

/// The only widget that draws a letter tile.
///
/// Uses the theme's tile-face image when one is set, otherwise draws a
/// rounded square. Colour comes from rarity (null = starter), border from
/// star; a Silver or Gold tile has the theme's metal face in place of its
/// rarity colour, so it stands out from plain tiles. The face keeps each
/// mark in its own corner:
///
///     ★★          star pips (Silver, Gold)
///        K        the letter, in the middle, clear of the pips
///     ▪▪▫      27 item slots (picture = item, outline = free), value
///
/// A tile with items describes them in a small card: on hover with a mouse,
/// or while pressed and held on a touch screen.
class TileView extends StatelessWidget {
  const TileView({
    super.key,
    required this.letter,
    required this.value,
    this.rarityId,
    this.star = 0,
    this.slots = 0,
    this.items = const [],
    this.name,
    this.highlighted = false,
    this.ring = true,
    this.dimmed = false,
    this.showValue = true,
    this.showSlots = true,
    this.size,
    this.onTap,
    this.drag,
  });

  /// A view of an engine [Tile]. [letter] and [value] override what is shown
  /// (a Chameleon tile played as a vowel, a value boosted by items).
  factory TileView.forTile(
    Tile tile,
    Tuning tuning, {
    Key? key,
    String? letter,
    num? value,
    bool highlighted = false,
    bool ring = true,
    bool dimmed = false,
    bool showSlots = true,
    double? size,
    VoidCallback? onTap,
    TileDrag? drag,
  }) =>
      TileView(
        key: key,
        letter: letter ?? tile.letter,
        value: value ?? tile.baseValue(tuning),
        rarityId: tile.isStarter ? null : tuning.rarities[tile.rarity].id,
        star: tile.star,
        slots: tile.itemSlots(tuning),
        items: tile.items,
        name: Strings.tileName(tile.letter, tile.star),
        highlighted: highlighted,
        ring: ring,
        dimmed: dimmed,
        showSlots: showSlots,
        size: size,
        onTap: onTap,
        drag: drag,
      );

  final String letter;
  final num value;

  /// Null for starter tiles.
  final String? rarityId;
  final int star;

  /// Item slots (0 for starters) and the ids of the items attached.
  final int slots;
  final List<String> items;

  /// Heading of the item card ("Silver K"); defaults to the letter.
  final String? name;
  final bool highlighted;

  /// Whether a highlighted tile also gets a ring around it. Off where a
  /// whole row is highlighted at once (the showdown), where the rings of
  /// neighbours would run together.
  final bool ring;
  final bool dimmed;
  final bool showValue;

  /// Off where the value may be wide (the showdown). The item card still
  /// works.
  final bool showSlots;

  /// Pixel size; defaults to one layout unit.
  final double? size;
  final VoidCallback? onTap;

  /// What dragging the tile does, if it can be dragged (the hand).
  final TileDrag? drag;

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
        : (isStarter ? theme.color('starterEdge') : theme.starBorder(star));
    final border = theme.starBorderWidth(isStarter ? 0 : star) * s;
    // Silver and Gold: the theme's metal face, if it has one.
    final metal = isStarter ? null : theme.starFace(star);
    // Positions below are inside the border.
    final inset = theme.size('tileInset') * s;
    // A theme may give tiles a soft glow (0 = none); a highlighted tile
    // glows in the highlight colour.
    final glow = dimmed ? 0.0 : theme.size('tileGlow') * s;
    // A highlighted tile also has a ring in the highlight colour around
    // it, outside its border, so the highlight shows on any face.
    final letterLift = theme.size('tileLetterLift') * s;
    final ringWidth =
        highlighted && ring ? theme.size('highlightRing') * s : 0.0;

    TextStyle style(String sizeKey, Color color, {bool bold = false}) {
      final weight = bold ? FontWeight.bold : FontWeight.normal;
      return TextStyle(
        fontFamily: theme.fontFor(sizeKey),
        fontSize: theme.size(sizeKey) * s,
        color: color,
        fontWeight: weight,
        fontVariations: GameTheme.weightAxis(weight),
        height: 1.0,
      );
    }

    // A plain face is lit from above; a metal face keeps its own sheen.
    final plain = metal == null
        ? theme.tileFill(rarityId)
        : (metal.length == 1 ? metal.single : null);

    Widget tile = Container(
      width: s,
      height: s,
      decoration: BoxDecoration(
        gradient: plain != null
            ? theme.face(plain, 'tileFace')
            : LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: metal!),
        borderRadius: BorderRadius.circular(theme.size('tileRadius') * s),
        border: Border.all(color: borderColor, width: border),
        boxShadow: [
          // The tile is a piece with some thickness: a short shadow on the
          // table and, over it, a lower edge in a darker shade of the
          // border.
          ...tileDepth(theme, s, borderColor),
          if (ringWidth > 0)
            BoxShadow(color: theme.highlight, spreadRadius: ringWidth),
          if (glow > 0)
            BoxShadow(
              color: highlighted ? theme.highlight : theme.color('tileGlow'),
              spreadRadius: ringWidth,
              blurRadius: glow,
            ),
        ],
        image: imagePath == null
            ? null
            : DecorationImage(image: AssetImage(imagePath), fit: BoxFit.cover),
      ),
      child: Stack(
        children: [
          Padding(
            // Above the middle of the tile, or below it for a negative
            // lift: clear of the star pips above and the value below.
            padding: letterLift >= 0
                ? EdgeInsets.only(bottom: letterLift)
                : EdgeInsets.only(top: -letterLift),
            child: Center(
              child: Text(letter,
                  style: style('tileLetter', theme.tileText, bold: true)),
            ),
          ),
          // One pip per star above the first: Silver ★, Gold ★★.
          if (!isStarter && star > 0)
            Positioned(
              left: inset,
              top: inset,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var i = 0; i < star; i++)
                    Icon(starPipIcon,
                        size: theme.size('tilePip') * s,
                        color: theme.starPip(star)),
                ],
              ),
            ),
          if (showSlots && slots > 0)
            Positioned(
              left: inset,
              bottom: inset,
              child: _SlotMarks(slots: slots, items: items, tileSize: s),
            ),
          if (showValue)
            Positioned(
              right: inset,
              bottom: inset,
              child:
                  Text(Strings.number(value), style: style('tileValue', theme.tileText)),
            ),
        ],
      ),
    );

    if (dimmed) {
      tile = Opacity(opacity: theme.size('dimmedOpacity'), child: tile);
    }
    if (onTap == null && items.isEmpty && drag == null) return tile;
    return PeekTouch(
      onTap: onTap,
      drag: drag,
      peek: items.isEmpty
          ? null
          : (context) => ItemPeekCard(
              title: name ?? letter,
              items: items,
              freeSlots: slots - items.length,
              star: star),
      child: tile,
    );
  }
}

/// What makes a square piece of [size] look thick: its shadow on the table,
/// then its lower edge, a darker shade of [border]. Letter tiles and item
/// tiles share it (amounts from the theme; 0 switches a part off).
List<BoxShadow> tileDepth(GameTheme theme, double size, Color border) {
  final edge = theme.size('tileEdge') * size;
  final drop = theme.size('tileShadowDrop') * size;
  return [
    if (drop > 0)
      BoxShadow(
        color: theme.color('tileShadow'),
        offset: Offset(0, drop),
        blurRadius: theme.size('tileShadowBlur') * size,
      ),
    if (edge > 0)
      BoxShadow(
        color: GameTheme.shade(border, theme.size('tileEdgeShade')),
        offset: Offset(0, edge),
      ),
  ];
}

/// A row of small squares, one per item slot: the item's picture for each
/// attached item, an outline for each free slot.
class _SlotMarks extends StatelessWidget {
  const _SlotMarks(
      {required this.slots, required this.items, required this.tileSize});

  final int slots;
  final List<String> items;
  final double tileSize;

  @override
  Widget build(BuildContext context) {
    final theme = context.gameTheme;
    final d = theme.size('slotMark') * tileSize;
    final gap = theme.size('slotMarkGap') * tileSize;
    final radius = BorderRadius.circular(theme.size('slotMarkRadius') * tileSize);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < slots; i++) ...[
          if (i > 0) SizedBox(width: gap),
          if (i < items.length)
            Container(
              width: d,
              height: d,
              alignment: Alignment.center,
              decoration:
                  BoxDecoration(color: theme.color('item'), borderRadius: radius),
              child: ItemIcon(
                  itemId: items[i], size: theme.size('slotMarkIcon') * d),
            )
          else
            Container(
              width: d,
              height: d,
              decoration: BoxDecoration(
                borderRadius: radius,
                border: Border.all(
                  color: theme.color('slotMarkEmpty'),
                  width: theme.size('slotMarkBorder') * tileSize,
                ),
              ),
            ),
        ],
      ],
    );
  }
}

/// An empty place where a tile can go: sunken into the table, darker at
/// the top where the rim casts its shadow.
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
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [theme.color('slotTop'), theme.color('slotBottom')],
        ),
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
