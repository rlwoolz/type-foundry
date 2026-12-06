import 'package:material_ui/material_ui.dart';

import '../engine/item.dart';
import '../engine/tuning.dart';

/// Makes the item definitions (items.json) available to every widget, so a
/// tile can describe the items attached to it, with the tuning their texts
/// take numbers from.
class ItemBook extends InheritedWidget {
  const ItemBook(
      {super.key, required this.items, this.tuning, required super.child});

  /// Item definitions by id.
  final Map<String, ItemDef> items;

  /// For item texts that depend on the rules (see [Strings.itemText]).
  final Tuning? tuning;

  static Map<String, ItemDef> of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ItemBook>()?.items ??
      const {};

  static Tuning? tuningOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<ItemBook>()?.tuning;

  @override
  bool updateShouldNotify(ItemBook oldWidget) =>
      !identical(items, oldWidget.items) ||
      !identical(tuning, oldWidget.tuning);
}
