import 'package:material_ui/material_ui.dart';

import '../../engine/item.dart';
import '../item_book.dart';
import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';
import '../theme/item_glyphs.dart';
import 'labelled_row.dart';
import 'peek.dart';
import 'tile_view.dart' show tileDepth;

/// An item's picture: the theme's image for it if there is one, otherwise
/// the default drawing (see item_glyphs.dart).
class ItemIcon extends StatelessWidget {
  const ItemIcon({super.key, required this.itemId, required this.size});

  final String itemId;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = context.gameTheme;
    final image = theme.itemImagePath(itemId);
    if (image != null) {
      return Image.asset(image, width: size, height: size, fit: BoxFit.contain);
    }
    final color = theme.color('itemIcon');
    return SizedBox.square(
      dimension: size,
      child: switch (glyphFor(itemId)) {
        IconGlyph g =>
          Center(child: Icon(g.icon, size: size * g.scale, color: color)),
        TextGlyph g => Center(
            child: Text(
              g.text,
              textScaler: TextScaler.noScaling,
              style: TextStyle(
                fontFamily: theme.fontFamily,
                fontSize: size * g.scale,
                fontWeight: FontWeight.bold,
                fontVariations: GameTheme.weightAxis(FontWeight.bold),
                color: color,
                height: 1,
              ),
            ),
          ),
        PaintedGlyph g => CustomPaint(painter: _GlyphPainter(g, color)),
      },
    );
  }
}

class _GlyphPainter extends CustomPainter {
  _GlyphPainter(this.glyph, this.color);

  final PaintedGlyph glyph;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) => glyph.paint(canvas, size, color);

  @override
  bool shouldRepaint(_GlyphPainter old) =>
      old.glyph != glyph || old.color != color;
}

/// An item that is not on a tile yet: a small square tile with its picture.
/// Hover (mouse) or press and hold (touch) to read its name and effect.
class ItemTile extends StatelessWidget {
  const ItemTile({
    super.key,
    required this.itemId,
    this.size,
    this.selected = false,
    this.onTap,
    this.explain = true,
    this.cardBelow = false,
  });

  final String itemId;

  /// Pixel size; defaults to the theme's `itemTile`.
  final double? size;
  final bool selected;
  final VoidCallback? onTap;

  /// Whether hovering or holding shows the item card.
  final bool explain;

  /// Shows the card below the item rather than above it.
  final bool cardBelow;

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final s = size ?? layout.px('itemTile');
    final tile = Container(
      width: s,
      height: s,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        gradient: theme.face(theme.color('item'), 'itemFace'),
        borderRadius: BorderRadius.circular(theme.size('itemTileRadius') * s),
        border: Border.all(
          color: selected ? theme.highlight : theme.color('itemEdge'),
          width: theme.size(selected ? 'itemTileBorderSelected' : 'itemTileBorder') *
              s,
        ),
        // A piece with thickness, like a letter tile.
        boxShadow: tileDepth(theme, s,
            selected ? theme.highlight : theme.color('itemEdge')),
      ),
      child: ItemIcon(itemId: itemId, size: theme.size('itemIcon') * s),
    );
    if (onTap == null && !explain) return tile;
    return PeekTouch(
      onTap: onTap,
      peek: explain ? (context) => ItemPeekCard(items: [itemId]) : null,
      below: cardBelow,
      child: tile,
    );
  }
}

/// The player's items not yet on a tile, in rows of [width] pixels. Tap one
/// to pick it; [selected] is the picked index. With no items, shows
/// [emptyText] (or nothing).
class ItemTray extends StatelessWidget {
  const ItemTray({
    super.key,
    required this.items,
    required this.width,
    required this.onTap,
    this.selected,
    this.emptyText,
    this.emptyHeight,
  });

  /// Item ids, in tray order.
  final List<String> items;
  final double width;
  final void Function(int index) onTap;
  final int? selected;
  final String? emptyText;

  /// Pixel height of the row while it is empty; defaults to an item's
  /// size.
  final double? emptyHeight;

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final gap = layout.px('tileGap');
    return SizedBox(
      width: width,
      child: items.isEmpty
          ? EmptyRowText(emptyText ?? '',
              lineHeight: emptyHeight ?? layout.px('itemTile'))
          : Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (var i = 0; i < items.length; i++)
                  ItemTile(
                    key: ValueKey('tray-$i'),
                    itemId: items[i],
                    selected: selected == i,
                    onTap: () => onTap(i),
                    // The tiles to attach to are above the tray (the Bag row
                    // or the hand): keep the card off them.
                    cardBelow: true,
                  ),
              ],
            ),
    );
  }
}

/// The card that explains items: each one's picture, name and effect.
/// Its greatest width, padding, corners and text sizes are the dialogs'
/// (`GameDialog`), so the card reads as one of them.
/// For a letter tile, [title] names the tile and [freeSlots] says how many
/// more items it can take.
class ItemPeekCard extends StatelessWidget {
  const ItemPeekCard({
    super.key,
    this.title,
    required this.items,
    this.freeSlots = 0,
    this.star,
  });

  final String? title;
  final List<String> items;
  final int freeSlots;

  /// The star of the tile the items are on (null: not on a tile), for the
  /// numbers of items that add points.
  final int? star;

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final book = ItemBook.of(context);
    final gap = SizedBox(height: layout.px('peekGap'));
    final rows = <Widget>[
      if (title case final String t)
        Text(t,
            style: layout.textStyle('dialogTitleText', theme.text,
                weight: FontWeight.bold)),
      for (final id in items)
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ItemTile(itemId: id, size: layout.px('peekIcon'), explain: false),
            SizedBox(width: layout.px('peekIconGap')),
            Flexible(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(Strings.itemName(id),
                      style: layout.textStyle(
                          'dialogText', theme.color('itemName'),
                          weight: FontWeight.bold)),
                  if (book[id] case final ItemDef d)
                    Text(
                        Strings.itemText(d,
                            t: ItemBook.tuningOf(context), star: star),
                        style: layout.textStyle('dialogText', theme.text)),
                ],
              ),
            ),
          ],
        ),
      if (items.any((id) => book[id]?.effect.scoreLevel != null))
        // A reminder for the first few games: smaller than the rest.
        Text(Strings.scoreRuleShort,
            key: const ValueKey('peek-note'),
            style: layout.textStyle('peekNote', theme.textMuted)),
      if (freeSlots > 0)
        Text(Strings.freeSlots(freeSlots),
            style: layout.textStyle('dialogText', theme.textMuted)),
    ];
    return Material(
      type: MaterialType.transparency,
      child: Container(
        constraints: BoxConstraints(maxWidth: layout.px('dialogWidth')),
        padding: EdgeInsets.all(layout.px('padding')),
        decoration: BoxDecoration(
          color: theme.color('peek'),
          borderRadius: BorderRadius.circular(layout.px('panelRadius')),
          border: Border.all(
              color: theme.color('peekEdge'), width: layout.px('peekBorder')),
          boxShadow: [
            BoxShadow(
              color: theme.color('shadow'),
              blurRadius: layout.px('panelShadowBlur'),
              offset: Offset(0, layout.px('panelShadowDrop')),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < rows.length; i++) ...[
              if (i > 0) gap,
              rows[i],
            ],
          ],
        ),
      ),
    );
  }
}
