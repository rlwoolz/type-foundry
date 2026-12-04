import 'package:material_ui/material_ui.dart';

import '../../engine/tile.dart';
import '../game_controller.dart';
import '../strings.dart';
import 'confirm_dialog.dart';

/// The player has picked an item and tapped [tile]: ask, then attach it.
/// If the tile cannot take the item, say why instead.
Future<void> attachPickedItemTo(
    BuildContext context, GameController c, Tile tile) async {
  final itemId = c.selectedItemId;
  if (itemId == null) return;
  if (!c.canAttachTo(tile)) {
    c.refuseAttach(tile);
    return;
  }
  if (await confirmAction(context,
      title: Strings.attachTitle(
          Strings.itemName(itemId), Strings.tileName(tile.letter, tile.star)),
      body: Strings.attachBody,
      confirmLabel: Strings.attach)) {
    c.attachSelectedTo(tile.id);
  }
}
