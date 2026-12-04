import 'package:material_ui/material_ui.dart';

import '../../engine/item.dart';
import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';

/// The player's items not yet on a tile, as chips in rows of [width] pixels.
/// Tap one to pick it; [selected] is the picked index. With no items, shows
/// [emptyText] (or nothing).
class ItemTray extends StatelessWidget {
  const ItemTray({
    super.key,
    required this.items,
    required this.width,
    required this.onTap,
    this.selected,
    this.emptyText,
  });

  final List<ItemDef> items;
  final double width;
  final void Function(int index) onTap;
  final int? selected;
  final String? emptyText;

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final gap = layout.px('tileGap');
    return SizedBox(
      width: width,
      child: items.isEmpty
          ? Text(emptyText ?? '',
              style: layout.textStyle('smallText', theme.textMuted))
          : Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (var i = 0; i < items.length; i++)
                  ItemChip(
                    key: ValueKey('tray-$i'),
                    item: items[i],
                    selected: selected == i,
                    onTap: () => onTap(i),
                  ),
              ],
            ),
    );
  }
}

/// An item that is not on a tile yet: its name and what it does. Used in
/// the item tray and the draft. Tap to pick it.
class ItemChip extends StatelessWidget {
  const ItemChip({
    super.key,
    required this.item,
    this.selected = false,
    this.onTap,
    this.widthKey = 'itemChipWidth',
  });

  final ItemDef item;
  final bool selected;
  final VoidCallback? onTap;

  /// Theme size key for the chip's width.
  final String widthKey;

  @override
  Widget build(BuildContext context) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final radius = BorderRadius.circular(layout.px('itemChipRadius'));
    return Material(
      color: theme.color('item'),
      borderRadius: radius,
      child: InkWell(
        borderRadius: radius,
        onTap: onTap,
        child: Container(
          width: layout.px(widthKey),
          padding: EdgeInsets.all(layout.px('itemChipPadding')),
          decoration: BoxDecoration(
            borderRadius: radius,
            border: Border.all(
              color: selected ? theme.highlight : theme.color('itemEdge'),
              width: layout.px('itemChipBorder'),
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(Strings.itemName(item.id),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: layout.textStyle('bodyText', theme.color('itemText'),
                      weight: FontWeight.bold)),
              Text(Strings.itemText(item),
                  style: layout.textStyle(
                      'itemText', theme.color('itemTextMuted'))),
            ],
          ),
        ),
      ),
    );
  }
}
