import 'package:material_ui/material_ui.dart';

import '../engine/item.dart';

/// Makes the item definitions (items.json) available to every widget, so a
/// tile can describe the items attached to it.
class ItemBook extends InheritedWidget {
  const ItemBook({super.key, required this.items, required super.child});

  /// Item definitions by id.
  final Map<String, ItemDef> items;

  static Map<String, ItemDef> of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ItemBook>()?.items ??
      const {};

  @override
  bool updateShouldNotify(ItemBook oldWidget) =>
      !identical(items, oldWidget.items);
}
