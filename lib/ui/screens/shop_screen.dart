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
import '../widgets/motion.dart';
import '../widgets/starter_picker.dart';
import '../widgets/tile_view.dart';
import '../widgets/tiles_panel.dart';
import '../widgets/top_bar.dart';
import '../widgets/upgrade_reveal.dart';

/// The first part of a player's private turn: buy letters, match 3, sell,
/// then draw a hand.
///
/// Tap a shop letter to buy it (it goes to the bench). Tap one of your own
/// tiles (bench or in play) to pick it, then Put into play or Sell.
class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key, required this.controller, required this.onMenu});

  final GameController controller;
  final VoidCallback onMenu;

  @override
  Widget build(BuildContext context) =>
      AfterFirstFrame(builder: (context, started) => _build(context, started));

  /// [started] is false on the screen's first frame: tiles already owned
  /// then are shown as they are; tiles that arrive later pop in.
  Widget _build(BuildContext context, bool started) {
    final layout = GameLayout.of(context);
    final theme = context.gameTheme;
    final c = controller;
    final e = c.engine;
    final t = c.state.tuning;
    final p = c.state.activePlayer;
    final selected = c.selectedTile;
    final onBench = c.selectedOnBench;
    final pad = layout.px('padding');
    final tileGap = layout.px('tileGap');

    // ------------------------------------------------------------ rows
    final badge = layout.px('coinBadge');
    final ownedInset = layout.px('ownedBadgeInset');
    final ownedLetters = p.ownedShopLetters;
    // Each new offer turns over, left to right: the shop rolling.
    Widget offer(int slot) {
      final x = p.shop[slot];
      if (x == null) return const TileSlot();
      return TutorialTarget(
        id: TutorialIds.shopSlot(slot),
        child: Appear(
        key: ValueKey('roll-${x.id}'),
        entrance: Entrance.flip,
        order: slot,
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
    // put into play or sell; starters can't be either, so they don't respond.
    // A tile that just arrived pops in; one made by match 3 flares.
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
      return Appear(key: ValueKey('in-$zone-${x.id}'), enabled: started, child: tile);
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

    final benchRow = TutorialTarget(
      id: TutorialIds.shopBench,
      child: TileRow(children: [
        for (var i = 0; i < t.benchSize; i++)
          if (i < p.bench.length) own(p.bench[i], 'bench') else const TileSlot(),
      ]),
    );

    // Everything you draw from, starters included.
    final inPlay = showOrder(p.deck);
    final rowWidth = t.shopSize * layout.unit + (t.shopSize - 1) * tileGap;
    final small = layout.px('inPlayTile');
    final inPlayRow = TutorialTarget(
      id: TutorialIds.shopInPlay,
      child: SizedBox(
        width: rowWidth,
        child: inPlay.isEmpty
            ? Text(Strings.noneInPlay,
                style: layout.textStyle('bodyText', theme.textMuted))
            : Wrap(
                spacing: tileGap,
                runSpacing: tileGap,
                children: [for (final x in inPlay) own(x, 'deck', size: small)],
              ),
      ),
    );

    Widget labelled(String label, Widget row,
            {String? note, bool top = false}) =>
        Row(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: note == null && !top
              ? CrossAxisAlignment.center
              : CrossAxisAlignment.start,
          children: [
            SizedBox(
              width: layout.px('rowLabel'),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: layout.textStyle('bodyText', theme.textMuted,
                          weight: FontWeight.bold)),
                  if (note != null)
                    Text(note,
                        style: layout.textStyle('smallText', theme.textMuted)),
                ],
              ),
            ),
            row,
          ],
        );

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
        SizedBox(height: tileGap),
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
          id: TutorialIds.shopPutIntoPlay,
          child: GameButton(
            width: buttonWidth,
            kind: GameButtonKind.secondary,
            label: Strings.putIntoPlay,
            onPressed: onBench && selected != null
                ? () => _confirmPutIntoPlay(context, selected)
                : null,
          ),
        ),
        SizedBox(height: tileGap),
        TutorialTarget(
          id: TutorialIds.shopSell,
          child: GameButton(
            width: buttonWidth,
            kind: GameButtonKind.secondary,
            label: selected == null
                ? Strings.sell
                : Strings.sellFor(e.sellValue(selected, onBench: onBench)),
            onPressed: selected == null
                ? null
                : () => _confirmSell(context, selected, onBench: onBench),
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
      Failure.benchFull => (Strings.benchFull, theme.danger),
      Failure.noFreeSlot => (Strings.noFreeSlot, theme.danger),
      Failure.cannotHoldItems => (Strings.startersNoItems, theme.danger),
      Failure.sameItemOnTile when pickedItem != null =>
        (Strings.sameItemOnTile(Strings.itemName(pickedItem)), theme.danger),
      Failure() => (Strings.cannotDoThat, theme.danger),
      null when fusedTile != null => (
          Strings.fused(fusedTile.letter, fusedTile.star,
              onBench: p.bench.contains(fusedTile),
              returnedItems: c.justReturnedItems),
          theme.highlight
        ),
      null when c.removedStarter != null => (
          Strings.starterRemoved(c.removedStarter!),
          theme.highlight
        ),
      null when c.drawGrewTo != null => (
          Strings.tileDrawGrows(c.drawGrewTo!, from: c.drawWas),
          theme.highlight
        ),
      null when pickedItem != null => (
          Strings.attachHint(Strings.itemName(pickedItem)),
          theme.highlight
        ),
      null when selected != null => (
          onBench ? Strings.benchTileHint : Strings.inPlayTileHint,
          theme.textMuted
        ),
      null when p.shopLocked => (Strings.lockedHint, theme.textMuted),
      null when anyMatch => (Strings.matchHint, theme.highlight),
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
                  // Room for the price coins, which stick out above the
                  // shop's letters.
                  SizedBox(height: layout.px('shopMessageGap')),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          labelled(Strings.shopRow, shopRow),
                          SizedBox(height: pad),
                          labelled(Strings.benchRow, benchRow),
                          SizedBox(height: pad),
                          labelled(Strings.inPlayRow, inPlayRow,
                              note: Strings.tileCount(inPlay.length)),
                          SizedBox(height: pad),
                          labelled(Strings.itemsRow, trayRow, top: true),
                        ],
                      ),
                      SizedBox(width: layout.px('shopColumnGap')),
                      Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          buttons,
                          SizedBox(height: layout.px('sectionGap')),
                          TutorialTarget(
                            id: TutorialIds.shopDraw,
                            child: GameButton(
                              width: buttonWidth,
                              label: Strings.drawCount(e.handSizeOf(p) +
                                  p.extraDraw.clamp(0, t.maxExtraDraw)),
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

    // A match 3 is also shown big in the middle of the screen. Always a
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
              note: switch ((c.upgradeHandSize, c.upgradeHandSizeIfInPlay)) {
                (final int n, _) => Strings.tileDrawGrows(n, from: c.drawWas),
                (null, final int n) =>
                  Strings.tileDrawIfInPlay(n, from: e.handSizeOf(p)),
                (null, null) => null,
              },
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

  Future<void> _confirmPutIntoPlay(BuildContext context, Tile tile) async {
    if (await confirmAction(context,
        title: Strings.putIntoPlayTitle(Strings.tileName(tile.letter, tile.star)),
        body: Strings.putIntoPlayBody,
        confirmLabel: Strings.putIntoPlay)) {
      controller.putSelectedIntoPlay();
    }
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
        body: Strings.buyItemBody(Strings.itemText(def)),
        confirmLabel: Strings.buy)) {
      c.buyItem();
    }
  }

  Future<void> _confirmSell(BuildContext context, Tile tile,
      {required bool onBench}) async {
    final coins = controller.engine.sellValue(tile, onBench: onBench);
    if (await confirmAction(context,
        title: Strings.sellTitle(Strings.tileName(tile.letter, tile.star), coins),
        body: onBench ? Strings.sellBenchBody : Strings.sellInPlayBody,
        confirmLabel: Strings.sell)) {
      controller.sellSelected();
    }
  }
}
