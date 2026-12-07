import 'package:material_ui/material_ui.dart';

import '../../engine/game_engine.dart';
import '../../engine/tile.dart';
import '../game_controller.dart';
import '../strings.dart';
import '../theme/game_layout.dart';
import '../theme/game_theme.dart';
import '../tutorial/tutorial_layer.dart';
import '../widgets/attach_flow.dart';
import '../widgets/coin_badge.dart';
import '../widgets/confirm_dialog.dart';
import '../widgets/game_button.dart';
import '../widgets/item_tile.dart';
import '../widgets/labelled_row.dart';
import '../widgets/motion.dart';
import '../widgets/starter_picker.dart';
import '../widgets/tile_view.dart';
import '../widgets/tiles_panel.dart';
import '../widgets/top_bar.dart';
import '../widgets/travel.dart';
import '../widgets/upgrade_reveal.dart';

/// The first part of a player's private turn: buy letters, forge, sell,
/// then draw a hand.
///
/// Tap a shop letter to buy it (it goes on top of the bag). Tap one of your
/// own tiles in the Bag row or the Drawn row to pick it, then Sell. Tap an
/// item in the item tray to pick it, then tap a tile to attach it, or Sell.
class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key, required this.controller, required this.onMenu});

  final GameController controller;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) =>
      AfterFirstFrame(
          builder: (context, started) =>
              TravelScope(child: _build(context, started)));

  /// [started] is false on the screen's first frame: tiles already owned
  /// then are shown as they are; a bought letter flies from the shop to
  /// the Bag row, and any other tile that arrives later pops in.
  Widget _build(BuildContext context, bool started) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final c = controller;
    final e = c.engine;
    final t = c.state.tuning;
    final p = c.state.activePlayer;
    final selected = c.selectedTile;
    final pad = layout.px('padding');
    final tileGap = layout.px('tileGap');

    // ------------------------------------------------------------ rows
    final badge = layout.px('coinBadge');
    final ownedInset = layout.px('ownedBadgeInset');
    final ownedLetters = p.ownedShopLetters;
    // For the tutorial's ring: something stands close on the right.
    const nextIsClose = {AxisDirection.right: TutorialTarget.close};
    final sellsItem = t.sellsItemsIn(c.state.round);
    // Each new offer turns over, left to right: the shop rolling.
    Widget offer(int slot) {
      final x = p.shop[slot];
      if (x == null) return const TileSlot();
      return TutorialTarget(
        id: TutorialIds.shopSlot(slot),
        // The price coin of what comes next sticks out towards this one.
        room: slot + 1 < t.shopSize || sellsItem ? nextIsClose : const {},
        child: Travel(
        key: ValueKey('roll-${x.id}'),
        id: x.id,
        zone: 'shop',
        entrance: Entrance.flip,
        order: slot,
        ghost: (size) => TileView.forTile(x, t, size: size),
        child: Stack(
        clipBehavior: Clip.none,
        children: [
          TileView.forTile(x, t,
              key: ValueKey('shop-${x.id}'),
              highlighted: e.wouldFuse(slot),
              dimmed: p.coins < e.costOf(x),
              onTap: () => c.buy(slot)),
          // Price sticker overhanging the top-left corner.
          Positioned(
            left: -badge / 2,
            top: -badge / 2,
            child: CoinBadge(amount: e.costOf(x)),
          ),
          // "You own this letter" inside the top-right corner: the price is
          // top-left, the item slot bottom-left and the value bottom-right.
          // The inset keeps it clear of the next letter's price sticker.
          if (ownedLetters.contains(x.letter))
            Positioned(
              key: ValueKey('owned-${x.id}'),
              right: ownedInset,
              top: ownedInset,
              child: OwnedBadge(size: layout.px('ownedBadge')),
            ),
        ],
      ),
      ),
      );
    }

    // Your own tiles. With an item picked, tapping one attaches it (tiles
    // that can take it are highlighted). Otherwise tapping picks a tile to
    // sell; starters can't be sold, so they don't respond.
    // A tile that just arrived pops in; a forged one flares.
    final pickedItem = c.selectedItemId;
    final fusedIds = {for (final f in c.justFused) f.id};
    Widget own(Tile x, String zone, {double? size}) {
      Widget tile = TileView.forTile(x, t,
          key: ValueKey('$zone-${x.id}'),
          size: size,
          highlighted:
              pickedItem == null ? x.id == selected?.id : c.canAttachTo(x),
          onTap: pickedItem != null
              ? () => attachPickedItemTo(context, c, x)
              : x.isStarter
                  ? null
                  : () => c.selectTile(x.id));
      if (fusedIds.contains(x.id)) {
        tile = Burst(
            key: ValueKey('fuse-${x.id}'),
            radius: theme.size('tileRadius') * (size ?? layout.unit),
            child: tile);
      }
      return Travel(
          key: ValueKey('in-$zone-${x.id}'),
          id: x.id,
          zone: zone,
          enabled: started,
          appear: started,
          ghost: (size) => TileView.forTile(x, t, size: size),
          child: tile);
    }

    // The item for sale, after the letters: tap to buy, once a dialog has
    // said what it does. An empty slot once bought.
    final itemSize = layout.px('itemTile');
    Widget itemOffer() {
      final id = p.shopItem;
      if (id == null) return TileSlot(size: itemSize);
      final cost = t.shopItemCost;
      Widget tile = ItemTile(
          key: const ValueKey('shop-item'),
          itemId: id,
          onTap: () => _confirmBuyItem(context, id));
      if (p.coins < cost) {
        tile = Opacity(opacity: theme.size('dimmedOpacity'), child: tile);
      }
      return TutorialTarget(
        id: TutorialIds.shopItem,
        child: Appear(
        // A reroll always shows a different item, so it turns over too.
        key: ValueKey('roll-item-$id'),
        entrance: Entrance.flip,
        order: t.shopSize,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            tile,
            Positioned(
              left: -badge / 2,
              top: -badge / 2,
              child: CoinBadge(amount: cost),
            ),
          ],
        ),
      ),
      );
    }

    final letterRow = TutorialTarget(
      id: TutorialIds.shopLetters,
      // The item for sale, with its price coin, comes right after.
      room: sellsItem ? nextIsClose : const {},
      child: TileRow(children: [
        for (var i = 0; i < t.shopSize; i++)
          if (i < p.shop.length) offer(i) else const TileSlot(),
      ]),
    );
    final shopRow = t.sellsItemsIn(c.state.round)
        ? Row(
            mainAxisSize: MainAxisSize.min,
            children: [letterRow, SizedBox(width: pad), itemOffer()],
          )
        : letterRow;

    // Every tile the player owns, starters included, in two rows with a
    // line between them: the tiles still in the bag, and the tiles already
    // drawn (out of the bag until it is refilled). No tile is dimmed, so
    // the highlight for "this tile can take the item" stays clear.
    final rowWidth = t.shopSize * layout.unit + (t.shopSize - 1) * tileGap;
    final small = layout.px('bagTile');
    Widget ownedRow(String zone, Iterable<Tile> tiles, String emptyText) {
      final shown = showOrder(tiles);
      return SizedBox(
        width: rowWidth,
        child: shown.isEmpty
            ? EmptyRowText(emptyText,
                lineHeight: small, textKey: ValueKey('empty-$zone'))
            : Wrap(
                spacing: tileGap,
                runSpacing: tileGap,
                children: [for (final x in shown) own(x, zone, size: small)],
              ),
      );
    }

    final inBag = [...p.hand, ...p.bag];
    final bagRow = ownedRow('bag', inBag, Strings.bagEmpty);
    final drawnRow = ownedRow('drawn', p.discard, Strings.drawnEmpty);

    // Each row's name is centred on the row's first line: the tiles, or the
    // text of an empty row.
    Widget labelled(String label, Widget row,
            {required double firstLine, String? note}) =>
        LabelledRow(label: label, firstLine: firstLine, note: note, child: row);

    // ---------------------------------------------------------- buttons
    final buttonWidth = layout.px('shopButtonWidth');
    // What the last showdown paid this player, part by part.
    final last = c.state.lastResult;
    final parts = last != null && last.round == c.state.round - 1
        ? last.incomeParts
        : null;
    final income = parts == null ? null : parts[c.state.active];
    final buttons = Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        TutorialTarget(
          id: TutorialIds.shopCoins,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Bump(
                trigger: p.coins,
                child:
                    CoinBadge(amount: p.coins, size: layout.px('coinBadgeLarge')),
              ),
              SizedBox(width: tileGap),
              Text(Strings.coins,
                  style: layout.textStyle('bodyText', theme.text,
                      weight: FontWeight.bold)),
            ],
          ),
        ),
        // The coins stand a little apart from the buttons.
        SizedBox(height: layout.px('shopCoinsGap')),
        TutorialTarget(
          id: TutorialIds.shopReroll,
          child: GameButton(
            width: buttonWidth,
            kind: GameButtonKind.secondary,
            label: p.freeRerolls > 0
                ? Strings.rerollFree
                : Strings.reroll(t.rerollCost),
            onPressed: c.reroll,
          ),
        ),
        SizedBox(height: tileGap),
        TutorialTarget(
          id: TutorialIds.shopLock,
          child: GameButton(
            width: buttonWidth,
            kind: GameButtonKind.secondary,
            label: p.shopLocked ? Strings.unlockShop : Strings.lockShop,
            onPressed: c.toggleLock,
          ),
        ),
        SizedBox(height: tileGap),
        TutorialTarget(
          id: TutorialIds.shopSell,
          child: GameButton(
            width: buttonWidth,
            kind: GameButtonKind.secondary,
            // Sells the picked tile, or the item picked in the tray.
            label: pickedItem != null
                ? Strings.sellFor(e.itemSellValue(pickedItem))
                : selected == null
                    ? Strings.sell
                    : Strings.sellFor(e.sellValue(selected)),
            onPressed: pickedItem != null
                ? () => _confirmSellItem(context, pickedItem)
                : selected == null
                    ? null
                    : () => _confirmSell(context, selected),
          ),
        ),
      ],
    );

    // ------------------------------------------------------------ items
    final trayRow = TutorialTarget(
      id: TutorialIds.shopTray,
      child: ItemTray(
        items: p.itemTray,
        width: rowWidth,
        selected: c.selectedItemIndex,
        onTap: c.selectItem,
        emptyText: Strings.noItemsYet(t.draftRounds),
        // As high as the empty Drawn row, not a full item: the shop is
        // tall enough when it is full.
        emptyHeight: small,
      ),
    );

    // ---------------------------------------------------------- message
    final anyMatch = [for (var i = 0; i < p.shop.length; i++) e.wouldFuse(i)]
        .any((x) => x);
    final anyOwned =
        p.shop.whereType<Tile>().any((x) => ownedLetters.contains(x.letter));
    final fusedTile = c.justFused.isEmpty ? null : c.justFused.last;
    final botPick = c.unseenBotPick;
    final (String message, Color color) = switch (c.failure) {
      Failure.notEnoughCoins => (Strings.notEnoughCoins, theme.danger),
      Failure.noFreeSlot => (Strings.noFreeSlot, theme.danger),
      Failure.cannotHoldItems => (Strings.startersNoItems, theme.danger),
      Failure.sameItemOnTile when pickedItem != null =>
        (Strings.sameItemOnTile(Strings.itemName(pickedItem)), theme.danger),
      Failure() => (Strings.cannotDoThat, theme.danger),
      null when fusedTile != null => (
          Strings.fused(fusedTile.letter, fusedTile.star,
              returned: c.justReturned, slots: fusedTile.itemSlots(t)),
          theme.highlight
        ),
      null when c.removedStarter != null => (
          Strings.starterRemoved(c.removedStarter!),
          theme.highlight
        ),
      null when pickedItem != null => (
          Strings.attachOrSellHint(Strings.itemName(pickedItem)),
          theme.highlight
        ),
      null when selected != null => (
          e.boughtThisTurn(selected)
              ? Strings.sellFullHint
              : Strings.sellHalfHint,
          theme.textMuted
        ),
      null when p.shopLocked => (Strings.lockedHint, theme.textMuted),
      null when anyMatch => (Strings.forgeHint, theme.highlight),
      null when p.bagRefilled => (Strings.bagRefilled, theme.textMuted),
      // Items added more tiles than a player can draw (very rare).
      null when e.extraDrawLost(p) > 0 => (
          Strings.drawLimit(t.maxDraw, e.extraDrawLost(p)),
          theme.textMuted
        ),
      // The computer picked last in the draft, after the draft screen.
      null when botPick != null => (
          Strings.draftTook(c.state.players[botPick.$1].name,
              Strings.itemName(botPick.$2)),
          theme.highlight
        ),
      null when p.itemTray.isNotEmpty => (Strings.itemTrayHint, theme.textMuted),
      null when anyOwned => (Strings.ownedHint, theme.textMuted),
      null => (Strings.tapToBuy(p.name), theme.textMuted),
    };

    final screen = Column(
      children: [
        TopBar(state: c.state, onMenu: onMenu),
        Expanded(
          child: Center(
            child: SingleChildScrollView(
              // A gap under the top bar when the shop is full (an empty
              // bag, two lines of drawn tiles, the income line).
              padding: EdgeInsets.only(top: layout.px('padding')),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // What the last showdown paid: a coin with the total, then
                  // its parts in words. Above the message, away from the
                  // price coins on the shop's letters.
                  if (income != null) ...[
                    TutorialTarget(
                      id: TutorialIds.shopIncome,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          CoinBadge(
                              amount: income.total,
                              size: layout.px('incomeCoin')),
                          SizedBox(width: layout.px('incomeGap')),
                          Flexible(
                            child: Text(Strings.incomeLine(income),
                                key: const ValueKey('income'),
                                style: layout.textStyle(
                                    'smallText', theme.textMuted)),
                          ),
                        ],
                      ),
                    ),
                    SizedBox(height: layout.px('incomeGap')),
                  ],
                  Text(message,
                      textAlign: TextAlign.center,
                      style: layout.textStyle('bodyText', color,
                          weight: FontWeight.bold)),
                  // The gap down to the shop's letters. The price coins stick
                  // out above the letters by half a coin; the right-hand
                  // column (coins and buttons) starts level with the tops of
                  // the price coins, not of the letters.
                  SizedBox(height: layout.px('shopMessageGap') - badge / 2),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(height: badge / 2),
                          labelled(Strings.shopRow, shopRow,
                              firstLine: layout.unit),
                          SizedBox(height: pad),
                          // The tutorial lights up both rows with their
                          // names and the count of tiles left.
                          TutorialTarget(
                            id: TutorialIds.shopBag,
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                labelled(Strings.bagRow, bagRow,
                                    firstLine: small,
                                    note: Strings.bagLeft(p.tilesLeft,
                                        p.ownedTiles.length)),
                                Container(
                                  key: const ValueKey('rows-divider'),
                                  width: layout.px('rowLabel') + rowWidth,
                                  height: layout.px('dividerLine'),
                                  margin: EdgeInsets.symmetric(
                                      vertical: layout.px('dividerGap')),
                                  color: theme.color('divider'),
                                ),
                                labelled(Strings.drawnRow, drawnRow,
                                    firstLine: small),
                              ],
                            ),
                          ),
                          SizedBox(height: pad),
                          labelled(Strings.itemsRow, trayRow,
                              firstLine:
                                  p.itemTray.isEmpty ? small : itemSize),
                        ],
                      ),
                      SizedBox(width: layout.px('shopColumnGap')),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          buttons,
                          // Draw stands apart from the shop's own buttons.
                          SizedBox(height: layout.px('shopDrawGap')),
                          TutorialTarget(
                            id: TutorialIds.shopDraw,
                            child: GameButton(
                              width: buttonWidth,
                              label: Strings.drawCount(e.drawCountOf(p)),
                              onPressed: c.endShop,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );

    // A forged tile is also shown big in the middle of the screen. Always a
    // Stack, so the screen under it is not rebuilt when the reveal comes
    // and goes.
    return Stack(
      children: [
        screen,
        if (c.upgrades.isNotEmpty)
          Positioned.fill(
            child: UpgradeReveal(
              key: ValueKey('upgrade-${c.upgrades.last.id}'),
              tiles: c.upgrades,
              tuning: t,
              note: c.upgradeHandSize != null
                  ? Strings.tileDrawGrows(c.upgradeHandSize!, from: c.drawWas)
                  : c.upgradeOffersStarterRemoval
                      ? Strings.goldRemovesStarter
                      : null,
              onDone: c.dismissUpgrade,
            ),
          ),
        // Then a Gold's reward: which starting tile to remove, if any.
        if (c.offersStarterRemoval)
          Positioned.fill(
            child: StarterPicker(
              key: const ValueKey('starter-picker'),
              starters: c.starters,
              tuning: t,
              onRemove: c.removeStarter,
              onKeep: c.keepStarters,
            ),
          ),
      ],
    );
  }

  Future<void> _confirmBuyItem(BuildContext context, String id) async {
    final c = controller;
    final cost = c.state.tuning.shopItemCost;
    final def = c.itemDef(id);
    // Too few coins: the shop says so, no need to ask.
    if (c.state.activePlayer.coins < cost || def == null) {
      c.buyItem();
      return;
    }
    if (await confirmAction(context,
        title: Strings.buyItemTitle(Strings.itemName(id), cost),
        body: Strings.buyItemBody(Strings.itemText(def, t: c.state.tuning)),
        confirmLabel: Strings.buy)) {
      c.buyItem();
    }
  }

  Future<void> _confirmSell(BuildContext context, Tile tile) async {
    final e = controller.engine;
    if (await confirmAction(context,
        title: Strings.sellTitle(
            Strings.tileName(tile.letter, tile.star), e.sellValue(tile)),
        body: e.boughtThisTurn(tile) ? Strings.sellFullBody : Strings.sellHalfBody,
        confirmLabel: Strings.sell)) {
      controller.sellSelected();
    }
  }

  Future<void> _confirmSellItem(BuildContext context, String itemId) async {
    final e = controller.engine;
    if (await confirmAction(context,
        title: Strings.sellTitle(
            Strings.itemName(itemId), e.itemSellValue(itemId)),
        body: e.boughtItemThisTurn(itemId)
            ? Strings.sellItemFullBody
            : Strings.sellItemHalfBody,
        confirmLabel: Strings.sell)) {
      controller.sellSelectedItem();
    }
  }
}
