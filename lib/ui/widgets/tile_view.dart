import 'dart:async';

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:material_ui/material_ui.dart';

import '../../engine/item.dart';
import '../../engine/tile.dart';
import '../../engine/tuning.dart';
import '../item_book.dart';
import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';

/// The only widget that draws a letter tile.
///
/// Uses the theme's tile-face image when one is set, otherwise draws a
/// rounded square. Colour comes from rarity (null = starter), border from
/// star. Item slots show as small dots in the top-right corner: filled for
/// an attached item, hollow for a free slot.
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
    this.dimmed = false,
    this.showValue = true,
    this.size,
    this.onTap,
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
    bool dimmed = false,
    double? size,
    VoidCallback? onTap,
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
        dimmed: dimmed,
        size: size,
        onTap: onTap,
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
        : (isStarter ? theme.color('starterEdge') : theme.starBorder(star));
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
          if (slots > 0)
            Positioned(
              right: theme.size('slotPipInset') * s,
              top: theme.size('slotPipInset') * s,
              child: _SlotPips(slots: slots, filled: items.length, tileSize: s),
            ),
          if (showValue)
            Positioned(
              right: border + theme.size('tileValueInset') * s,
              bottom: border,
              child: Text(
                Strings.number(value),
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
    if (onTap == null && items.isEmpty) return tile;
    return _TileTouch(
      onTap: onTap,
      peek: items.isEmpty
          ? null
          : (context) => ItemPeekCard(
              title: name ?? letter, items: items, freeSlots: slots - items.length),
      child: tile,
    );
  }
}

/// A column of dots, one per item slot: filled for each attached item.
class _SlotPips extends StatelessWidget {
  const _SlotPips(
      {required this.slots, required this.filled, required this.tileSize});

  final int slots;
  final int filled;
  final double tileSize;

  @override
  Widget build(BuildContext context) {
    final theme = context.gameTheme;
    final d = theme.size('slotPip') * tileSize;
    final gap = theme.size('slotPipGap') * tileSize;
    final edge = theme.size('slotPipBorder') * tileSize;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < slots; i++) ...[
          if (i > 0) SizedBox(height: gap),
          Container(
            width: d,
            height: d,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i < filled ? theme.color('item') : null,
              border: Border.all(
                color: i < filled
                    ? theme.color('itemEdge')
                    : theme.color('slotPipEmpty'),
                width: edge,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

/// Taps and item peeking for a tile.
///
/// - Mouse: a click acts at once; hovering shows the item card.
/// - Touch, tile without items: acts on touch-down (instant; fast taps are
///   never dropped).
/// - Touch, tile with items: a short tap acts on release; pressing and
///   holding shows the item card until the finger lifts, and does not tap.
class _TileTouch extends StatefulWidget {
  const _TileTouch({required this.child, this.onTap, this.peek});

  final Widget child;
  final VoidCallback? onTap;

  /// Builds the item card, or null if there is nothing to show.
  final WidgetBuilder? peek;

  @override
  State<_TileTouch> createState() => _TileTouchState();
}

class _TileTouchState extends State<_TileTouch> {
  final _portal = OverlayPortalController();
  Timer? _hold;
  bool _holdPeeking = false;

  @override
  void dispose() {
    _hold?.cancel();
    super.dispose();
  }

  void _down(PointerDownEvent e) {
    if (widget.peek == null || e.kind == PointerDeviceKind.mouse) {
      widget.onTap?.call();
      return;
    }
    _hold?.cancel();
    _hold = Timer(context.gameTheme.duration('peekHold'), () {
      if (!mounted) return;
      _holdPeeking = true;
      _portal.show();
    });
  }

  void _up(PointerUpEvent e) {
    final waiting = _hold?.isActive ?? false;
    _endHold();
    if (waiting && e.kind != PointerDeviceKind.mouse) widget.onTap?.call();
  }

  void _endHold() {
    _hold?.cancel();
    _hold = null;
    if (_holdPeeking) {
      _holdPeeking = false;
      _portal.hide();
    }
  }

  @override
  Widget build(BuildContext context) {
    Widget w = Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _down,
      onPointerUp: _up,
      onPointerCancel: (_) => _endHold(),
      child: widget.child,
    );
    final peek = widget.peek;
    if (peek == null) return w;
    w = OverlayPortal(
      controller: _portal,
      overlayChildBuilder: (overlayContext) => _placePeek(peek),
      child: w,
    );
    return MouseRegion(
      onEnter: (_) => _portal.show(),
      onExit: (_) => _portal.hide(),
      child: w,
    );
  }

  /// The item card above the tile (below it if there is no room), kept on
  /// screen.
  Widget _placePeek(WidgetBuilder peek) {
    final layout = GameLayout.of(context);
    final box = context.findRenderObject() as RenderBox?;
    final overlay = Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (box == null || overlay == null || !box.hasSize) {
      return const SizedBox.shrink();
    }
    final target =
        box.localToGlobal(Offset.zero, ancestor: overlay) & box.size;
    return Positioned.fill(
      child: IgnorePointer(
        child: CustomSingleChildLayout(
          delegate: _PeekLayout(
            target: target,
            gap: layout.px('peekGap'),
            margin: layout.px('peekMargin'),
          ),
          child: peek(context),
        ),
      ),
    );
  }
}

class _PeekLayout extends SingleChildLayoutDelegate {
  _PeekLayout({required this.target, required this.gap, required this.margin});

  final Rect target;
  final double gap;
  final double margin;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) =>
      constraints.loosen().deflate(EdgeInsets.all(margin));

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final x = (target.center.dx - childSize.width / 2)
        .clamp(margin, size.width - childSize.width - margin);
    var y = target.top - gap - childSize.height;
    if (y < margin) y = target.bottom + gap;
    y = y.clamp(margin, size.height - childSize.height - margin);
    return Offset(x, y);
  }

  @override
  bool shouldRelayout(_PeekLayout old) =>
      old.target != target || old.gap != gap || old.margin != margin;
}

/// The card listing a tile's items and what they do.
class ItemPeekCard extends StatelessWidget {
  const ItemPeekCard({
    super.key,
    required this.title,
    required this.items,
    required this.freeSlots,
  });

  final String title;
  final List<String> items;
  final int freeSlots;

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final book = ItemBook.of(context);
    final gap = SizedBox(height: layout.px('tileGap') / 2);
    return Material(
      type: MaterialType.transparency,
      child: Container(
        constraints: BoxConstraints(maxWidth: layout.px('peekWidth')),
        padding: EdgeInsets.all(layout.px('peekPadding')),
        decoration: BoxDecoration(
          color: theme.color('peek'),
          borderRadius: BorderRadius.circular(layout.px('peekRadius')),
          border: Border.all(
              color: theme.color('peekEdge'), width: layout.px('peekBorder')),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title,
                style: layout.textStyle('bodyText', theme.text,
                    weight: FontWeight.bold)),
            for (final id in items) ...[
              gap,
              Text(Strings.itemName(id),
                  style: layout.textStyle('smallText', theme.color('item'),
                      weight: FontWeight.bold)),
              if (book[id] case final ItemDef d)
                Text(Strings.itemText(d),
                    style: layout.textStyle('smallText', theme.text)),
            ],
            if (freeSlots > 0) ...[
              gap,
              Text(Strings.freeSlots(freeSlots),
                  style: layout.textStyle('smallText', theme.textMuted)),
            ],
          ],
        ),
      ),
    );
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
