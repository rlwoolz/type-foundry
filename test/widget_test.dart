import 'dart:convert';
import 'dart:io';

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter/services.dart' show LogicalKeyboardKey;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:type_foundry/engine/bot.dart';
import 'package:type_foundry/engine/dictionary.dart';
import 'package:type_foundry/engine/word_finder.dart';
import 'package:type_foundry/engine/word_list.dart';
import 'package:type_foundry/ui/screens/bot_turn_screen.dart';
import 'package:type_foundry/ui/screens/game_screen.dart';
import 'package:type_foundry/engine/game_engine.dart';
import 'package:type_foundry/engine/item.dart';
import 'package:type_foundry/engine/tile.dart';
import 'package:type_foundry/engine/tuning.dart';
import 'package:type_foundry/main.dart';
import 'package:type_foundry/engine/game_state.dart';
import 'package:type_foundry/ui/game_assets.dart';
import 'package:type_foundry/ui/game_controller.dart';
import 'package:type_foundry/ui/save_store.dart';
import 'package:type_foundry/ui/screens/settings_screen.dart';
import 'package:type_foundry/ui/screens/shop_screen.dart';
import 'package:type_foundry/ui/screens/showdown_screen.dart';
import 'package:type_foundry/ui/screens/turn_screen.dart';
import 'package:type_foundry/ui/settings.dart';
import 'package:type_foundry/ui/sound/sounds.dart';
import 'package:type_foundry/ui/strings.dart';
import 'package:type_foundry/ui/theme/game_layout.dart';
import 'package:type_foundry/ui/theme/game_theme.dart';
import 'package:type_foundry/ui/tutorial/tutorial.dart';
import 'package:type_foundry/ui/tutorial/tutorial_layer.dart';
import 'package:type_foundry/ui/widgets/coin_badge.dart';
import 'package:type_foundry/ui/widgets/confirm_dialog.dart';
import 'package:type_foundry/ui/widgets/effects.dart';
import 'package:type_foundry/ui/widgets/game_button.dart';
import 'package:type_foundry/ui/widgets/help_tables.dart';
import 'package:type_foundry/ui/widgets/hp_bar.dart';
import 'package:type_foundry/ui/widgets/item_tile.dart';
import 'package:type_foundry/ui/widgets/labelled_row.dart';
import 'package:type_foundry/ui/widgets/motion.dart';
import 'package:type_foundry/ui/widgets/table_background.dart';
import 'package:type_foundry/ui/widgets/tile_view.dart';
import 'package:type_foundry/ui/widgets/top_bar.dart';
import 'package:type_foundry/ui/widgets/turn_countdown.dart';

WordList? _words;
WordFinder? _finder;

GameAssets _testAssets({bool allItems = false}) {
  dynamic json(String path) => jsonDecode(File(path).readAsStringSync());
  final tuning = Tuning.fromJson(json('assets/config/tuning.json'));
  final itemsJson = json('assets/config/items.json') as List;
  // allItems: the switched-off items too, for tests of their effects.
  final items = allItems
      ? [
          for (final e in itemsJson)
            ItemDef.fromJson(Map<String, dynamic>.from(e as Map))
        ]
      : parseItems(itemsJson);
  final app = json('assets/config/app.json') as Map;
  final themes = {
    for (final id in app['themes'] as List)
      id as String: GameTheme.fromJson(json('assets/themes/$id/theme.json'),
          basePath: 'assets/themes/$id/'),
  };
  final words = _words ??=
      WordList.parse(File('assets/words/words.txt').readAsStringSync());
  return GameAssets(
    tuning: tuning,
    items: items,
    theme: themes[app['theme']]!,
    themes: themes,
    dictionary: Dictionary(words.words),
    wordList: words,
    bots: BotConfig.fromJson(
        Map<String, dynamic>.from(json('assets/config/bots.json') as Map)),
    // Built once for every test, ready at once.
    wordFinder: _finder ??= WordFinder.fromList(words),
    tutorial: Tutorial.fromJson(Map<String, dynamic>.from(
        json('assets/config/tutorial.json') as Map)),
    maxNameLength: (app['maxNameLength'] as num).toInt(),
    turnTimer: TurnTimerConfig.fromJson(
        Map<String, dynamic>.from(app['turnTimer'] as Map)),
  );
}

/// Records the sounds asked for, instead of playing them.
class _SoundLog extends Sounds {
  final played = <Sfx>[];

  @override
  void play(Sfx sfx) => played.add(sfx);
}

/// An engine for a new game with the shipped items (so drafts happen).
GameEngine _engine(GameAssets assets) => GameEngine(
    GameEngine.newGame(tuning: assets.tuning, seed: 3, names: ['Ann', 'Bob']),
    dictionary: assets.dictionary,
    items: assets.items);

Finder _keyed(String prefix) => find.byWidgetPredicate((w) =>
    w.key is ValueKey<String> &&
    (w.key! as ValueKey<String>).value.startsWith(prefix));

/// One of the player's own tiles in the shop, in the Bag row or the Drawn
/// row.
Finder _ownTile(int id) => find.byWidgetPredicate((w) =>
    w.key == ValueKey('bag-$id') || w.key == ValueKey('drawn-$id'));

/// The height of the middle of [f]'s first line on screen: for a text, half
/// a line below its top (the test font is wide, so names and notes may
/// wrap); for anything else, its middle.
double _firstLineMid(WidgetTester tester, Finder f) {
  final w = tester.widget(f);
  if (w is! Text) return tester.getCenter(f).dy;
  return tester.getTopLeft(f).dy +
      lineHeightOf(tester.element(f), w.data!, w.style!) / 2;
}

/// Closes the forge reveal: lets the tile finish turning, then taps.
Future<void> _closeReveal(WidgetTester tester) async {
  await tester.pumpAndSettle();
  await tester.tap(find.text(Strings.upgradeHeading));
  await tester.pumpAndSettle();
}

void _landscape(WidgetTester tester) {
  tester.view.physicalSize = const Size(1180, 820);
  tester.view.devicePixelRatio = 1.0;
  addTearDown(tester.view.reset);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('title menu shows New game and How to play, no Continue',
      (tester) async {
    _landscape(tester);
    await tester.pumpWidget(
        ForgewordApp(assets: _testAssets(), store: SaveStore()));
    await tester.pumpAndSettle();

    expect(find.text(Strings.newGame), findsOneWidget);
    expect(find.text(Strings.howToPlay), findsOneWidget);
    expect(find.text(Strings.continueGame), findsNothing);
  });

  testWidgets('portrait shows the rotate message', (tester) async {
    tester.view.physicalSize = const Size(820, 1180);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
        ForgewordApp(assets: _testAssets(), store: SaveStore()));
    await tester.pumpAndSettle();

    expect(find.text(Strings.rotateDevice), findsOneWidget);
    expect(find.text(Strings.newGame), findsNothing);
  });

  testWidgets('turning to portrait and back keeps the tutorial where it was',
      (tester) async {
    _landscape(tester);
    await tester.pumpWidget(
        ForgewordApp(assets: _testAssets(), store: SaveStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.howToPlay));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.tutorial).first);
    await tester.pumpAndSettle();
    final layer = tester.state<TutorialLayerState>(find.byType(TutorialLayer));
    final c = tester.widget<GameScreen>(find.byType(GameScreen)).controller;
    await tester.tap(find.text(Strings.tutorialNext));
    await tester.pumpAndSettle();
    final step = layer.director.value!.step!.id;

    tester.view.physicalSize = const Size(820, 1180);
    await tester.pumpAndSettle();
    expect(find.text(Strings.rotateDevice), findsOneWidget);
    expect(find.text(Strings.tutorialNext), findsNothing);

    tester.view.physicalSize = const Size(1180, 820);
    await tester.pumpAndSettle();
    expect(find.text(Strings.rotateDevice), findsNothing);
    expect(tester.state<TutorialLayerState>(find.byType(TutorialLayer)),
        same(layer));
    expect(layer.director.value?.step?.id, step);
    expect(tester.widget<GameScreen>(find.byType(GameScreen)).controller,
        same(c));
    expect(find.text(Strings.tutorialNext), findsOneWidget);
  });

  testWidgets('new game → curtain → shop → buy → spell; Continue appears',
      (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    await tester.pumpWidget(ForgewordApp(assets: assets, store: SaveStore()));
    await tester.pumpAndSettle();

    await tester.tap(find.text(Strings.newGame));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.start));
    await tester.pumpAndSettle();

    // Curtain for whoever starts.
    final ready = find.textContaining("I'm ");
    expect(ready, findsOneWidget);
    await tester.tap(ready);
    await tester.pumpAndSettle();

    // The turn starts in the shop. A bought letter goes into the bag.
    Finder keyed(String prefix) => find.byWidgetPredicate((w) =>
        w.key is ValueKey<String> &&
        (w.key! as ValueKey<String>).value.startsWith(prefix));
    final starters = assets.tuning.starterCount;
    expect(keyed('shop-'), findsNWidgets(assets.tuning.shopSize));
    expect(keyed('owned-'), findsNothing);
    // The coin total sits level with the tops of the price coins, which
    // stick out above the shop's letters.
    Finder badgeIn(String targetId) => find.descendant(
        of: find.byWidgetPredicate(
            (w) => w is TutorialTarget && w.id == targetId),
        matching: find.byType(CoinBadge));
    final priceTop = tester.getTopLeft(badgeIn(TutorialIds.shopSlot(0))).dy;
    expect(tester.getTopLeft(badgeIn(TutorialIds.shopCoins)).dy,
        closeTo(priceTop, 0.5));
    expect(tester.getTopLeft(keyed('shop-').first).dy, greaterThan(priceTop));
    // A letter for sale shows its item slot, as it will once bought.
    expect(
        tester
            .widgetList<TileView>(keyed('shop-'))
            .every((w) => w.showSlots && w.slots > 0),
        isTrue);
    // The Bag row shows every tile the player owns: the starters to begin
    // with, all still to draw.
    expect(keyed('bag-'), findsNWidgets(starters));
    expect(find.text(Strings.bagLeft(starters, starters)), findsOneWidget);
    // Under it, after a line, the Drawn row: nothing was drawn yet.
    expect(find.text(Strings.drawnRow), findsOneWidget);
    expect(find.text(Strings.drawnEmpty), findsOneWidget);
    expect(keyed('drawn-'), findsNothing);
    final line = find.byKey(const ValueKey('rows-divider'));
    expect(tester.getCenter(line).dy,
        greaterThan(tester.getBottomLeft(keyed('bag-').first).dy));
    expect(tester.getCenter(line).dy,
        lessThan(tester.getTopLeft(find.text(Strings.drawnRow)).dy));
    // Each row's name is centred on the row's first line: the tiles, or
    // the text of an empty row.
    double mid(Finder f) => _firstLineMid(tester, f);
    expect(mid(find.text(Strings.shopRow)),
        closeTo(mid(keyed('shop-').first), 0.5));
    expect(mid(find.text(Strings.bagRow)),
        closeTo(mid(keyed('bag-').first), 0.5));
    expect(mid(find.text(Strings.drawnRow)),
        closeTo(mid(find.text(Strings.drawnEmpty)), 0.5));
    expect(mid(find.text(Strings.itemsRow)),
        closeTo(mid(find.text(Strings.noItemsYet(assets.tuning.draftRounds))),
            0.5));
    // The count sits a little below the row's name, its lines close.
    final note = find.byKey(const ValueKey('row-note'));
    final noteLayout = GameLayout.of(tester.element(note));
    expect(
        tester.getTopLeft(note).dy -
            tester.getBottomLeft(find.text(Strings.bagRow)).dy,
        closeTo(noteLayout.px('rowNoteGap'), 0.5));
    expect(tester.widget<Text>(note).style?.height,
        assets.theme.size('rowNoteLineHeight'));
    final bought = tester.widget<TileView>(keyed('shop-').first).letter;
    await tester.tap(keyed('shop-').first);
    await tester.pumpAndSettle();
    expect(keyed('shop-'), findsNWidgets(assets.tuning.shopSize - 1));
    expect(keyed('bag-'), findsNWidgets(starters + 1));
    expect(find.text(Strings.bagLeft(starters + 1, starters + 1)),
        findsOneWidget);

    // Every remaining offer of the letter just bought is marked as owned.
    final sameLetter = tester
        .widgetList<TileView>(keyed('shop-'))
        .where((w) => w.letter == bought)
        .length;
    expect(keyed('owned-'), findsNWidgets(sameLetter));

    // The bought tile is the only one in the bag with an item slot. Picked,
    // it says it sells for full price; Sell asks first, and Cancel keeps it.
    final mine = find.byWidgetPredicate((w) =>
        w is TileView &&
        w.key is ValueKey<String> &&
        (w.key! as ValueKey<String>).value.startsWith('bag-') &&
        w.slots > 0);
    expect(mine, findsOneWidget);
    await tester.tap(mine);
    await tester.pumpAndSettle();
    expect(find.text(Strings.sellFullHint), findsOneWidget);
    await tester.tap(find.textContaining('${Strings.sell}: '));
    await tester.pumpAndSettle();
    expect(find.text(Strings.sellFullBody), findsOneWidget);
    // The question is a small panel, as wide as the theme says.
    final panel = find
        .descendant(of: find.byType(GameDialog), matching: find.byType(Material))
        .first;
    final layout = GameLayout.of(tester.element(panel));
    expect(tester.getSize(panel).width, layout.px('dialogWidth'));
    expect(tester.getSize(panel).width,
        lessThan(tester.view.physicalSize.width / tester.view.devicePixelRatio / 2));
    await tester.tap(find.text(Strings.cancel));
    await tester.pumpAndSettle();
    expect(keyed('bag-'), findsNWidgets(starters + 1));

    await tester.tap(find.text(Strings.drawCount(assets.tuning.handSize)));
    await tester.pumpAndSettle();
    expect(find.text(Strings.tapToSpell), findsOneWidget);
    expect(find.text(Strings.playWord), findsOneWidget);
    // The word row has one place for each tile in the hand, no more.
    expect(keyed('hand-'), findsNWidgets(assets.tuning.handSize));
    expect(find.byType(TileSlot), findsNWidgets(assets.tuning.handSize));

    // Back to the title: the game was saved, so Continue is offered.
    await tester.tap(find.text(Strings.menu));
    await tester.pumpAndSettle();
    expect(find.text(Strings.continueGame), findsOneWidget);

    // Continue picks up where the game was left (spelling, with the bought
    // tile), not where it began.
    await tester.tap(find.text(Strings.continueGame));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining("I'm "));
    await tester.pumpAndSettle();
    expect(find.text(Strings.playWord), findsOneWidget);
  });

  testWidgets('after a finished game the title offers no Continue',
      (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    await tester.pumpWidget(ForgewordApp(assets: assets, store: SaveStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.newGame));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.start));
    await tester.pumpAndSettle();

    // Both players pass; then the game is decided at the showdown.
    final c = tester.widget<GameScreen>(find.byType(GameScreen)).controller;
    for (var turn = 0; turn < 2; turn++) {
      c.startTurn();
      c.endShop();
      c.pass();
    }
    expect(c.state.phase, Phase.showdown);
    c.state.winners = [0];
    c.continueFromShowdown();
    await tester.pumpAndSettle();
    expect(find.text(Strings.titleScreen), findsOneWidget);

    await tester.tap(find.text(Strings.titleScreen));
    await tester.pumpAndSettle();
    expect(find.text(Strings.newGame), findsOneWidget);
    expect(find.text(Strings.continueGame), findsNothing);
  });

  testWidgets('draft: choose, take, one each; then the next round',
      (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    final e = _engine(assets);
    for (var round = 1; round <= assets.tuning.draftRounds.first; round++) {
      for (var turn = 0; turn < 2; turn++) {
        e.beginTurn();
        e.endShop();
        e.pass();
      }
      e.continueFromShowdown();
    }
    final offers = List.of(e.state.draft!.offers);
    await SaveStore().saveGame(e.state);

    await tester.pumpWidget(ForgewordApp(assets: assets, store: SaveStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.continueGame));
    await tester.pumpAndSettle();

    expect(find.text(Strings.draftHeading), findsOneWidget);
    expect(_keyed('draft-'), findsNWidgets(assets.tuning.draftSize));
    expect(find.textContaining(Strings.draftRule), findsOneWidget);

    // The picker may look at their tiles first; Close hides them.
    final picker = e.state.players[e.state.draft!.picker];
    await tester.tap(find.text(Strings.seeMyTiles));
    await tester.pumpAndSettle();
    expect(find.text(Strings.tilesOf(picker.name)), findsOneWidget);
    expect(_keyed('panel-'), findsNWidgets(picker.ownedTiles.length));
    await tester.tap(find.text(Strings.close));
    await tester.pumpAndSettle();
    expect(_keyed('panel-'), findsNothing);

    for (final id in offers.take(2)) {
      await tester.tap(find.byKey(ValueKey('draft-$id')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Strings.takeItem(Strings.itemName(id))));
      await tester.pumpAndSettle();
    }
    expect(find.text(Strings.draftHeading), findsNothing);
    expect(find.textContaining('Pass to'), findsOneWidget);
  });

  testWidgets(
      'draft: choosing an item moves nothing, and a short screen shrinks the '
      'draft to fit', (tester) async {
    final assets = _testAssets();
    final e = _engine(assets);
    for (var round = 1; round <= assets.tuning.draftRounds.first; round++) {
      for (var turn = 0; turn < 2; turn++) {
        e.beginTurn();
        e.endShop();
        e.pass();
      }
      e.continueFromShowdown();
    }
    final offers = List.of(e.state.draft!.offers);
    await SaveStore().saveGame(e.state);

    // A tablet, then a phone lying on its side (short: the test's wide
    // font makes every item text several lines long).
    for (final size in const [Size(1180, 820), Size(930, 327)]) {
      tester.view.physicalSize = size;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(ForgewordApp(
          key: ValueKey(size), assets: assets, store: SaveStore()));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Strings.continueGame));
      await tester.pumpAndSettle();

      // Everything is on the screen, down to the buttons.
      final take = find.text(Strings.take);
      final heading = find.text(Strings.draftHeading);
      expect(tester.getRect(take).bottom, lessThanOrEqualTo(size.height));
      expect(tester.getRect(heading).top, greaterThanOrEqualTo(0));
      // Choosing each item in turn moves neither the items nor the
      // heading, and the buttons stay at their height (they move sideways
      // as Take gets the item's name).
      final headingAt = tester.getRect(heading);
      final seeTiles = tester.getRect(find.text(Strings.seeMyTiles)).top;
      final itemsAt = [
        for (final id in offers) tester.getRect(find.byKey(ValueKey('draft-$id'))),
      ];
      for (final id in offers) {
        await tester.tap(find.byKey(ValueKey('draft-$id')));
        await tester.pumpAndSettle();
        expect(
            find.text(Strings.itemSummary(
                Strings.itemName(id),
                Strings.itemText(assets.items.firstWhere((d) => d.id == id),
                    t: assets.tuning))),
            findsOneWidget);
        expect(tester.getRect(heading), headingAt, reason: id);
        expect(tester.getRect(find.text(Strings.seeMyTiles)).top, seeTiles,
            reason: id);
        // (To a hair: the chosen item swells for a moment and settles.)
        for (final (i, o) in offers.indexed) {
          final at = tester.getRect(find.byKey(ValueKey('draft-$o')));
          expect(at.top, closeTo(itemsAt[i].top, 0.01), reason: id);
          expect(at.left, closeTo(itemsAt[i].left, 0.01), reason: id);
          expect(at.height, closeTo(itemsAt[i].height, 0.01), reason: id);
        }
        final button = find.text(Strings.takeItem(Strings.itemName(id)));
        expect(tester.getRect(button).bottom, lessThanOrEqualTo(size.height));
      }
    }
  });

  testWidgets('an item for sale: tap, read what it does, buy; into the tray',
      (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    final selling =
        Tuning.fromJson({...assets.tuning.toJson(), 'shopItemFromRound': 1});
    final e = GameEngine(
        GameEngine.newGame(tuning: selling, seed: 3, names: ['Ann', 'Bob']),
        dictionary: assets.dictionary,
        items: assets.items);
    e.beginTurn();
    final p = e.state.activePlayer;
    p.coins = 20;
    final id = p.shopItem!;
    await SaveStore().saveGame(e.state);

    await tester.pumpWidget(ForgewordApp(assets: assets, store: SaveStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.continueGame));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining("I'm "));
    await tester.pumpAndSettle();

    const offer = ValueKey('shop-item');
    expect(find.byKey(offer), findsOneWidget);
    expect(_keyed('tray-'), findsNothing);
    await tester.tap(find.byKey(offer));
    await tester.pumpAndSettle();
    final name = Strings.itemName(id);
    expect(find.text(Strings.buyItemTitle(name, selling.shopItemCost)),
        findsOneWidget);
    await tester.tap(find.text(Strings.buy));
    await tester.pumpAndSettle();
    expect(find.byKey(offer), findsNothing);
    expect(_keyed('tray-'), findsOneWidget);
    final c = tester.widget<GameScreen>(find.byType(GameScreen)).controller;
    expect(c.state.activePlayer.coins, 20 - selling.shopItemCost);
    expect(c.state.activePlayer.itemTray, [id]);

    // Bought this turn, it sells back for the full price: pick it in the
    // tray, then Sell, which asks first.
    expect(find.text(Strings.itemTrayHint), findsOneWidget);
    expect(find.text(Strings.sell), findsOneWidget);
    await tester.tap(_keyed('tray-'));
    await tester.pumpAndSettle();
    expect(find.text(Strings.attachOrSellHint(name)), findsOneWidget);
    await tester.tap(find.text(Strings.sellFor(selling.shopItemCost)));
    await tester.pumpAndSettle();
    expect(find.text(Strings.sellTitle(name, selling.shopItemCost)),
        findsOneWidget);
    expect(find.text(Strings.sellItemFullBody), findsOneWidget);
    await tester.tap(find.descendant(
        of: find.byType(GameDialog), matching: find.text(Strings.sell)));
    await tester.pumpAndSettle();
    expect(_keyed('tray-'), findsNothing);
    expect(c.state.activePlayer.coins, 20);
    expect(c.state.activePlayer.itemTray, isEmpty);
    // Nothing is picked any more: the button is plain Sell again.
    expect(find.text(Strings.sell), findsOneWidget);
    expect(c.selectedItemId, isNull);
  });

  testWidgets('an item from a draft sells for half the shop price',
      (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    final t = assets.tuning;
    final e = _engine(assets);
    e.beginTurn();
    final p = e.state.activePlayer;
    p.itemTray.addAll(['serif', 'double_strike']);
    final coins = p.coins;
    await SaveStore().saveGame(e.state);

    await tester.pumpWidget(ForgewordApp(assets: assets, store: SaveStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.continueGame));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining("I'm "));
    await tester.pumpAndSettle();
    final c = tester.widget<GameScreen>(find.byType(GameScreen)).controller;
    final half = t.itemSellValue(boughtThisTurn: false);
    expect(half, lessThan(t.shopItemCost));

    // Pick the second item: Sell names its coins. Cancel keeps it.
    await tester.tap(_keyed('tray-').last);
    await tester.pumpAndSettle();
    final name = Strings.itemName('double_strike');
    await tester.tap(find.text(Strings.sellFor(half)));
    await tester.pumpAndSettle();
    expect(find.text(Strings.sellTitle(name, half)), findsOneWidget);
    expect(find.text(Strings.sellItemHalfBody), findsOneWidget);
    await tester.tap(find.text(Strings.cancel));
    await tester.pumpAndSettle();
    expect(c.state.activePlayer.itemTray, ['serif', 'double_strike']);
    expect(c.state.activePlayer.coins, coins);

    // Sell it: the coins arrive and the other item stays.
    await tester.tap(find.text(Strings.sellFor(half)));
    await tester.pumpAndSettle();
    await tester.tap(find.descendant(
        of: find.byType(GameDialog), matching: find.text(Strings.sell)));
    await tester.pumpAndSettle();
    expect(c.state.activePlayer.itemTray, ['serif']);
    expect(c.state.activePlayer.coins, coins + half);
    expect(_keyed('tray-'), findsOneWidget);

    // While spelling, an item cannot be sold: there is no Sell button.
    await tester.tap(find.textContaining('Draw '));
    await tester.pumpAndSettle();
    await tester.tap(_keyed('tray-'));
    await tester.pumpAndSettle();
    expect(find.text(Strings.attachHint(Strings.itemName('serif'))),
        findsOneWidget);
    expect(find.textContaining('${Strings.sell}: '), findsNothing);
    expect(c.state.activePlayer.itemTray, ['serif']);
  });

  testWidgets('attach an item in the shop; hover or hold shows what it does',
      (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    final e = _engine(assets);
    e.beginTurn();
    final p = e.state.activePlayer;
    final k = Tile(
        id: e.state.nextTileId++,
        letter: 'K',
        kind: TileKind.shop,
        rarity: assets.tuning.rarityIndexOf('K'));
    p.bag.add(k);
    p.itemTray.add('double_strike');
    await SaveStore().saveGame(e.state);

    await tester.pumpWidget(ForgewordApp(assets: assets, store: SaveStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.continueGame));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining("I'm "));
    await tester.pumpAndSettle();

    // Hovering the item in the tray says what it is.
    final pointer = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await pointer.addPointer(location: Offset.zero);
    await pointer.moveTo(tester.getCenter(_keyed('tray-')));
    await tester.pump();
    expect(find.byType(ItemPeekCard), findsOneWidget);
    expect(find.text(Strings.itemName('double_strike')), findsOneWidget);
    await pointer.moveTo(Offset.zero);
    await tester.pump();
    await pointer.removePointer();
    expect(find.byType(ItemPeekCard), findsNothing);

    // Pick the item, tap the tile, confirm.
    await tester.tap(_keyed('tray-'));
    await tester.pumpAndSettle();
    final name = Strings.itemName('double_strike');
    expect(find.text(Strings.attachOrSellHint(name)), findsOneWidget);
    await tester.tap(find.byKey(ValueKey('bag-${k.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.attach));
    await tester.pumpAndSettle();
    expect(_keyed('tray-'), findsNothing);
    final inBag = find.byKey(ValueKey('bag-${k.id}'));
    expect(tester.widget<TileView>(inBag).items, ['double_strike']);

    // Hovering with a mouse shows the item card; leaving hides it.
    expect(find.byType(ItemPeekCard), findsNothing);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(inBag));
    await tester.pump();
    expect(find.byType(ItemPeekCard), findsOneWidget);
    expect(find.text(name), findsOneWidget);
    await mouse.moveTo(Offset.zero);
    await tester.pump();
    expect(find.byType(ItemPeekCard), findsNothing);

    // Pressing and holding shows it too, without picking the tile.
    final hold = assets.theme.duration('peekHold');
    final finger = await tester.startGesture(tester.getCenter(inBag));
    await tester.pump(hold * 2);
    expect(find.byType(ItemPeekCard), findsOneWidget);
    await finger.up();
    await tester.pump();
    expect(find.byType(ItemPeekCard), findsNothing);
    expect(find.text(Strings.sellHalfHint), findsNothing);

    // A short tap still picks it (owned before this turn: half price).
    await tester.tap(inBag);
    await tester.pumpAndSettle();
    expect(find.text(Strings.sellHalfHint), findsOneWidget);
  });

  testWidgets('a Chameleon tile asks which letter to play it as',
      (tester) async {
    _landscape(tester);
    final assets = _testAssets(allItems: true);
    final t = assets.tuning;
    final e = _engine(assets);
    e.beginTurn();
    e.endShop();
    final p = e.state.activePlayer;
    Tile tile(String letter, [List<String>? items]) => Tile(
        id: e.state.nextTileId++,
        letter: letter,
        kind: TileKind.shop,
        rarity: t.rarityIndexOf(letter),
        items: items);
    final k = tile('K', ['chameleon']);
    p.discard.addAll(p.hand);
    p.hand
      ..clear()
      ..addAll([tile('T'), tile('E'), k]);
    await SaveStore().saveGame(e.state);

    await tester.pumpWidget(ForgewordApp(assets: assets, store: SaveStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.continueGame));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining("I'm "));
    await tester.pumpAndSettle();

    for (final x in p.hand.take(2)) {
      await tester.tap(find.byKey(ValueKey('hand-${x.id}')));
      await tester.pumpAndSettle();
    }
    await tester.tap(find.byKey(ValueKey('hand-${k.id}')));
    await tester.pumpAndSettle();
    expect(find.text(Strings.playAsTitle('K')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('as-A')));
    await tester.pumpAndSettle();

    expect(tester.widget<TileView>(find.byKey(ValueKey('word-${k.id}'))).letter,
        'A');
    expect(find.textContaining('TEA scores'), findsOneWidget);
  });

  testWidgets('a keyboard spells too: letters add tiles, Backspace takes '
      'the last one back, Enter plays the word', (tester) async {
    _landscape(tester);
    final assets = _testAssets(allItems: true);
    final t = assets.tuning;
    final e = _engine(assets);
    e.beginTurn();
    e.endShop();
    final p = e.state.activePlayer;
    Tile tile(String letter, [List<String>? items]) => Tile(
        id: e.state.nextTileId++,
        letter: letter,
        kind: TileKind.shop,
        rarity: t.rarityIndexOf(letter),
        items: items);
    final t1 = tile('T'), ee = tile('E'), t2 = tile('T');
    final k = tile('K', ['chameleon']);
    p.discard.addAll(p.hand);
    p.hand
      ..clear()
      ..addAll([t1, ee, t2, k]);
    await SaveStore().saveGame(e.state);

    await tester.pumpWidget(ForgewordApp(assets: assets, store: SaveStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.continueGame));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining("I'm "));
    await tester.pumpAndSettle();

    Future<void> key(LogicalKeyboardKey k, [String? character]) async {
      await tester.sendKeyEvent(k, character: character);
      await tester.pumpAndSettle();
    }

    bool inWord(Tile x) =>
        find.byKey(ValueKey('word-${x.id}')).evaluate().isNotEmpty;

    // The first T in the hand, then the E. No X in the hand: nothing.
    await key(LogicalKeyboardKey.keyT, 't');
    expect(inWord(t1), isTrue);
    expect(inWord(t2), isFalse);
    await key(LogicalKeyboardKey.keyE, 'e');
    await key(LogicalKeyboardKey.keyX, 'x');
    expect(inWord(ee), isTrue);
    expect(_keyed('word-'), findsNWidgets(2));
    // No A either, but the Chameleon K may be played as one.
    await key(LogicalKeyboardKey.keyA, 'a');
    expect(tester.widget<TileView>(find.byKey(ValueKey('word-${k.id}'))).letter,
        'A');
    expect(find.textContaining('TEA scores'), findsOneWidget);
    // The next T is the second one.
    await key(LogicalKeyboardKey.keyT, 't');
    expect(inWord(t2), isTrue);
    // Backspace takes back the last tile, then the one before.
    await key(LogicalKeyboardKey.backspace);
    expect(inWord(t2), isFalse);
    await key(LogicalKeyboardKey.backspace);
    expect(inWord(k), isFalse);
    expect(inWord(ee), isTrue);
    // A key with Ctrl is left to the browser.
    await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
    await key(LogicalKeyboardKey.keyT, 't');
    await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
    await tester.pumpAndSettle();
    expect(inWord(t2), isFalse);
    // Tapping still works alongside.
    await tester.tap(find.byKey(ValueKey('hand-${t2.id}')));
    await tester.pumpAndSettle();
    expect(inWord(t2), isTrue);
    await key(LogicalKeyboardKey.backspace);
    expect(inWord(t2), isFalse);
    // Enter plays a valid word only: TE is not one, TEA is.
    await key(LogicalKeyboardKey.enter);
    expect(find.text(Strings.playWord), findsOneWidget);
    await key(LogicalKeyboardKey.keyA, 'a');
    await key(LogicalKeyboardKey.enter);
    expect(find.text(Strings.playWord), findsNothing);
    final saved = await SaveStore().loadGame();
    expect(saved!.players[e.state.active].wordsPlayed, ['tea']);
  });

  testWidgets('how to play uses tuning numbers', (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    await tester.pumpWidget(ForgewordApp(assets: assets, store: SaveStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.howToPlay));
    await tester.pumpAndSettle();
    // The shop's chapter (the list builds lazily: an early paragraph).
    await tester.tap(find.byKey(const ValueKey('help-chapter-1')));
    await tester.pumpAndSettle();
    final rarities = assets.tuning.rarities;
    expect(
        find.textContaining('Letters cost ${rarities.first.cost} to '
            '${rarities.last.cost} coins.'),
        findsOneWidget);
  });

  testWidgets('how to play: one chapter at a time, and links open the tables',
      (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    final t = assets.tuning;
    await tester.pumpWidget(ForgewordApp(assets: assets, store: SaveStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.howToPlay));
    await tester.pumpAndSettle();
    final chapters = Strings.howToPlayChapters(t, items: assets.items);
    int chapterOf(HelpTable table) => chapters.indexWhere(
        (c) => c.sections.first.tables.contains(table) ||
            c.sections[1].tables.contains(table));
    Future<void> open(int chapter) async {
      await tester.tap(find.byKey(ValueKey('help-chapter-$chapter')));
      await tester.pumpAndSettle();
    }

    Future<void> openTable(HelpTable table) async {
      final chapter = chapterOf(table);
      await open(chapter);
      // The list builds lazily: scroll to a link further down.
      final link = find.text(Strings.helpTableLink(table));
      if (link.evaluate().isEmpty) {
        await tester.scrollUntilVisible(link, 100,
            scrollable: find
                .descendant(
                    of: find.byKey(ValueKey('help-chapter-text-$chapter')),
                    matching: find.byType(Scrollable))
                .first);
        await tester.pumpAndSettle();
      }
      await tester.tap(link.first);
      await tester.pumpAndSettle();
      expect(find.byKey(ValueKey('help-table-${table.name}')), findsOneWidget);
      expect(find.text(Strings.helpTableTitle(table)), findsWidgets);
    }

    Future<void> close() async {
      await tester.tap(find.text(Strings.close));
      await tester.pumpAndSettle();
      expect(find.text(Strings.close), findsNothing);
    }

    // The first chapter shows; the next one's sections do not.
    expect(find.text(chapters[0].sections.first.heading), findsOneWidget);
    expect(find.text(chapters[1].sections.first.heading), findsNothing);
    await open(1);
    expect(find.text(chapters[0].sections.first.heading), findsNothing);
    expect(find.text(chapters[1].sections.first.heading), findsOneWidget);
    // Every chapter has a button, and Back and the tutorial stay on screen.
    for (final c in chapters) {
      expect(find.text(c.name), findsOneWidget);
    }
    expect(find.text(Strings.back), findsOneWidget);
    expect(find.text(Strings.tutorial), findsOneWidget);

    // Every letter, with its price, points and copies.
    await openTable(HelpTable.letters);
    for (final r in t.rarities) {
      for (final letter in r.letters.split('')) {
        expect(find.byKey(ValueKey('help-letter-$letter')), findsOneWidget);
      }
      expect(find.text(Strings.coinCount(r.cost)), findsOneWidget);
      expect(find.text(Strings.pointCount(r.baseValue)), findsOneWidget);
    }
    for (final h in Strings.lettersTableHeaders) {
      expect(find.text(h), findsOneWidget);
    }
    for (final note in Strings.lettersTableNotes(t)) {
      expect(find.text(note), findsOneWidget);
    }
    await close();

    // Round by round: one line for each round, the last for every later
    // round.
    final rows = roundsRows(t);
    expect([for (final r in rows) Strings.roundsLabel(r.from, r.to)], [
      '1', '2', '3', '4', '5', '6', '7', '8', '9', '10', '11', '12',
      '13 and later', //
    ]);
    expect([for (final r in rows) r.coins],
        [4, 4, 4, 5, 5, 5, 6, 6, 6, 7, 7, 7, 8]);
    expect([for (final r in rows) r.damage],
        [5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 16, 17]);
    expect(rows.first.odds, [73, 25, 2, 0]);
    expect(rows.last.odds, [20, 30, 30, 20]);
    await openTable(HelpTable.rounds);
    for (final h in Strings.roundsTableHeaders(t)) {
      expect(find.text(h), findsOneWidget);
    }
    for (final r in rows) {
      expect(find.text(Strings.roundsLabel(r.from, r.to)), findsWidgets);
    }
    expect(find.text(Strings.fromAmount(rows.last.damage)), findsOneWidget);
    expect(find.text(Strings.percent(73)), findsNWidgets(2));
    await close();

    // Every item, with its name and what it does.
    await openTable(HelpTable.items);
    for (final d in assets.items) {
      expect(find.byKey(ValueKey('help-item-${d.id}')), findsOneWidget);
      expect(find.text(Strings.itemName(d.id)), findsOneWidget);
      expect(find.text(Strings.itemText(d, t: t)), findsOneWidget);
    }
    // The items stand A to Z by name, from top to bottom.
    final sorted = itemsByName(assets.items);
    final names = [for (final d in sorted) Strings.itemName(d.id)];
    expect(names, [...names]..sort());
    expect(names.first, 'Ampersand');
    expect(names.last, 'Shorthand');
    final tops = [
      for (final d in sorted)
        tester.getTopLeft(find.byKey(ValueKey('help-item-${d.id}'))).dy,
    ];
    expect(tops, [...tops]..sort());
    await close();
  });

  testWidgets('settings: pick another look and turn sound off; both saved',
      (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    await tester.pumpWidget(ForgewordApp(assets: assets, store: SaveStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.settings));
    await tester.pumpAndSettle();

    GameTheme current() =>
        tester.element(find.byType(SettingsScreen)).gameTheme;
    expect(current().id, assets.theme.id);
    final other = assets.themes.keys.firstWhere((id) => id != assets.theme.id);
    await tester.tap(find.byKey(ValueKey('theme-$other')));
    await tester.pumpAndSettle();
    expect(current().id, other);

    await tester.tap(find.byKey(const ValueKey('sound-off')));
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('type_foundry.theme'), other);
    expect(prefs.getBool('type_foundry.soundOn'), isFalse);

    // Next time the app starts, the choices are back.
    final loaded = await Settings.load(SaveStore(),
        defaultTheme: assets.theme.id, themes: assets.themes.keys);
    expect(loaded.theme, other);
    expect(loaded.soundOn, isFalse);
  });

  testWidgets('settings: the turn timer is off at first; a choice is saved',
      (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    final timer = assets.turnTimer;
    expect(timer.defaultSeconds, 0);
    final choice = timer.optionsSeconds.firstWhere((s) => s > 0);
    await tester.pumpWidget(ForgewordApp(assets: assets, store: SaveStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.settings));
    await tester.pumpAndSettle();

    // Every choice has a button, named in words.
    for (final s in timer.optionsSeconds) {
      expect(find.byKey(ValueKey('timer-$s')), findsOneWidget);
    }
    expect(Strings.turnTimerOption(0), 'Off');
    expect(Strings.turnTimerOption(30), '30 seconds');
    expect(Strings.turnTimerOption(60), '1 minute');
    expect(Strings.turnTimerOption(300), '5 minutes');
    expect(Strings.timeLeft(65), 'Time left: 1:05');

    await tester.ensureVisible(find.byKey(ValueKey('timer-$choice')));
    await tester.tap(find.byKey(ValueKey('timer-$choice')));
    await tester.pumpAndSettle();
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt('type_foundry.turnTimer'), choice);
    Future<Settings> load() => Settings.load(SaveStore(),
        defaultTheme: assets.theme.id,
        themes: assets.themes.keys,
        timer: timer);
    expect((await load()).turnTimer, choice);

    // A saved limit that is no longer offered falls back to the default.
    await prefs.setInt('type_foundry.turnTimer', 7);
    expect((await load()).turnTimer, timer.defaultSeconds);
  });

  testWidgets('settings scroll on a short screen, by finger and by mouse',
      (tester) async {
    tester.view.physicalSize = const Size(900, 420);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
        ForgewordApp(assets: _testAssets(), store: SaveStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.settings));
    await tester.pumpAndSettle();

    final scroll = tester.state<ScrollableState>(find.descendant(
        of: find.byType(SettingsScreen), matching: find.byType(Scrollable)));
    expect(scroll.position.maxScrollExtent, greaterThan(0));
    expect(scroll.position.pixels, 0);

    await tester.drag(find.byType(SettingsScreen), const Offset(0, -150));
    await tester.pumpAndSettle();
    final byFinger = scroll.position.pixels;
    expect(byFinger, greaterThan(0));

    await tester.drag(find.byType(SettingsScreen), const Offset(0, -150),
        kind: PointerDeviceKind.mouse);
    await tester.pumpAndSettle();
    expect(scroll.position.pixels, greaterThan(byFinger));

    // The last button can be reached.
    scroll.position.jumpTo(scroll.position.maxScrollExtent);
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.back));
    await tester.pumpAndSettle();
    expect(find.byType(SettingsScreen), findsNothing);
  });

  testWidgets('turn timer: plays a valid word when time runs out, else passes',
      (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    final t = assets.tuning;
    final limit = assets.turnTimer.optionsSeconds.firstWhere((s) => s > 0);
    final e = _engine(assets);
    e.beginTurn();
    e.endShop();
    // The first player holds T, E, A and letters that spell nothing else.
    final p = e.state.activePlayer;
    Tile tile(String letter) => Tile(
        id: e.state.nextTileId++,
        letter: letter,
        kind: TileKind.shop,
        rarity: t.rarityIndexOf(letter));
    final tea = [tile('T'), tile('E'), tile('A')];
    p.discard.addAll(p.hand);
    p.hand
      ..clear()
      ..addAll(tea);
    await SaveStore().saveGame(e.state);

    final store = SaveStore();
    final settings =
        Settings(store: store, theme: assets.theme.id, turnTimer: limit);
    addTearDown(settings.dispose);
    await tester.pumpWidget(
        ForgewordApp(assets: assets, store: store, settings: settings));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.continueGame));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining("I'm "));
    await tester.pumpAndSettle();
    final c = tester.widget<GameScreen>(find.byType(GameScreen)).controller;
    final first = c.state.active;
    expect(c.state.phase, Phase.spell);
    expect(find.byType(TurnCountdown), findsOneWidget);
    expect(find.text(Strings.timeLeft(limit)), findsOneWidget);

    // Spell TEA, open the Pass dialog and let the time run out: the dialog
    // closes and TEA is played.
    for (final x in tea) {
      await tester.tap(find.byKey(ValueKey('hand-${x.id}')));
      await tester.pump(const Duration(milliseconds: 300));
    }
    expect(c.check.isOk, isTrue);

    // Turning the device to portrait and back keeps the word, and the
    // countdown goes on from where it was.
    final countdown = tester.state(find.byType(TurnCountdown));
    String shown() => tester
        .widget<Text>(find.descendant(
            of: find.byType(TurnCountdown), matching: find.byType(Text)))
        .data!;
    final before = shown();
    tester.view.physicalSize = const Size(820, 1180);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(Strings.rotateDevice), findsOneWidget);
    tester.view.physicalSize = const Size(1180, 820);
    await tester.pump();
    expect(find.text(Strings.rotateDevice), findsNothing);
    expect(c.check.word, 'TEA');
    expect(tester.state(find.byType(TurnCountdown)), same(countdown));
    printOnFailure('before $before, after ${shown()}');
    expect(shown(), isNot(before));
    expect(shown(), isNot(Strings.timeLeft(limit)));

    await tester.tap(find.text(Strings.pass));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text(Strings.passConfirmTitle), findsOneWidget);
    for (var s = 0; s < limit; s++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pumpAndSettle();
    expect(find.text(Strings.passConfirmTitle), findsNothing);
    expect(c.state.players[first].submission?.word, 'TEA');
    expect(c.state.active, isNot(first));

    // The second player spells nothing: when the time runs out, they pass
    // and the showdown begins.
    await tester.tap(find.textContaining("I'm "));
    await tester.pumpAndSettle();
    c.endShop();
    await tester.pumpAndSettle();
    expect(c.state.phase, Phase.spell);
    expect(find.text(Strings.timeLeft(limit)), findsOneWidget);
    await tester.pump(const Duration(seconds: 1));
    expect(find.text(Strings.timeLeft(limit - 1)), findsOneWidget);
    for (var s = 1; s < limit; s++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.pump();
    expect(c.state.phase, Phase.showdown);
    expect(c.state.lastResult!.scores[first].word, 'TEA');
    expect(c.state.lastResult!.scores[1 - first].word, isEmpty);
  });

  testWidgets('showdown: tiles score one at a time, then damage; tap skips',
      (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    final t = assets.tuning;
    final e = _engine(assets);
    // The first player spells TEA, the second passes.
    e.beginTurn();
    e.endShop();
    final speller = e.state.active;
    final p = e.state.activePlayer;
    Tile tile(String letter) => Tile(
        id: e.state.nextTileId++,
        letter: letter,
        kind: TileKind.shop,
        rarity: t.rarityIndexOf(letter));
    // A Silver E with Double Strike, to look at after the reveal.
    final silverE = Tile(
        id: e.state.nextTileId++,
        letter: 'E',
        kind: TileKind.shop,
        rarity: t.rarityIndexOf('E'),
        star: 1,
        items: ['double_strike']);
    final word = [tile('T'), silverE, tile('A')];
    p.discard.addAll(p.hand);
    p.hand
      ..clear()
      ..addAll(word);
    expect(e.submitWord([for (final x in word) x.id]), isNull);
    e.beginTurn();
    e.endShop();
    expect(e.pass(), isNull);
    expect(e.state.phase, Phase.showdown);
    final result = e.state.lastResult!;
    final firstPoints = Strings.plus(result.scores[speller].tileValues.first);
    await SaveStore().saveGame(e.state);

    final log = _SoundLog();
    await tester.pumpWidget(
        ForgewordApp(assets: assets, store: SaveStore(), sounds: log));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.continueGame));
    // A new page is built offstage for its first frame.
    await tester.pump();
    await tester.pump();
    expect(find.byType(ShowdownScreen), findsOneWidget);
    expect(find.text(Strings.tapToSkip), findsOneWidget);

    // Wait for the first word's first step: its first tile scores, and its
    // points rise off it with a tick. (The order of the words may put the
    // pass first.)
    final theme = assets.theme;
    final passFirst = result.order.first != speller;
    await tester.pump(theme.duration('scoreStep'));
    if (passFirst) await tester.pump(theme.duration('showdownPause'));
    expect(find.text(firstPoints), findsOneWidget);
    expect(log.played, contains(Sfx.scoreTile));
    expect(find.text(Strings.nextRound), findsNothing);
    // Enter does nothing while the words are scored.
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pump();
    expect(find.text(Strings.nextRound), findsNothing);
    expect(find.byType(ShowdownScreen), findsOneWidget);

    // A tap shows the rest at once: the result, the damage, the button.
    await tester.tap(find.byType(ShowdownScreen));
    await tester.pumpAndSettle();
    expect(find.text(Strings.nextRound), findsOneWidget);
    // A word against a pass is the biggest kind of win: the round's damage
    // and the extra damage each have a label.
    final baseDamage = t.damageForRound(result.round);
    final extra = result.damage - baseDamage;
    expect(extra, t.marginBonuses.last.bonus);
    expect(find.text(Strings.minus(baseDamage)), findsOneWidget);
    expect(find.text(Strings.bigWinDamage(extra, t.marginBonuses.length)),
        findsOneWidget);
    expect(log.played.last, Sfx.damage);

    // Then a tap on a tile shows how it scored.
    expect(find.text(Strings.tapTileHint), findsOneWidget);
    final scored = result.scores[speller];
    final i = scored.tiles.indexWhere((x) => x.id == silverE.id);
    await tester.tap(find.byKey(ValueKey('showdown-tile-${silverE.id}')));
    await tester.pumpAndSettle();
    expect(find.text(Strings.tapTileHint), findsNothing);
    expect(
        find.text(Strings.tileScored(
            Strings.tileName('E', 1), scored.tileValues[i])),
        findsOneWidget);
    final base = t.rarities[t.rarityIndexOf('E')].baseValue;
    expect(
        find.text([
          Strings.starWorth(base, t.stars[1].valueMultiplier, 1),
          Strings.byItem(Strings.multiplier(2), 'double_strike'),
          Strings.equals(scored.tileValues[i]),
        ].join(Strings.detailSeparator)),
        findsOneWidget);

    // The next shop shows what the showdown paid, part by part.
    // (Who played second in round 1 plays first in round 2.)
    // Enter does what Next round does.
    final next = result.order[1];
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byType(ShowdownScreen), findsNothing);
    await tester.tap(find.text(Strings.readyButton(e.state.players[next].name)));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('income')), findsOneWidget);
    expect(find.text(Strings.incomeLine(result.incomeParts![next])),
        findsOneWidget);
  });

  testWidgets(
      'showdown: a big win shows the damage of the round first, then the extra '
      'damage with its reason', (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    final t = assets.tuning;
    final theme = assets.theme;
    final e = _engine(assets);
    // The first player spells a word of 18 points, the second passes.
    e.beginTurn();
    e.endShop();
    final p = e.state.activePlayer;
    final word = [
      for (final letter in ['F', 'O', 'X'])
        Tile(
            id: e.state.nextTileId++,
            letter: letter,
            kind: TileKind.shop,
            rarity: t.rarityIndexOf(letter)),
    ];
    p.discard.addAll(p.hand);
    p.hand
      ..clear()
      ..addAll(word);
    expect(e.submitWord([for (final x in word) x.id]), isNull);
    e.beginTurn();
    e.endShop();
    expect(e.pass(), isNull);
    final r = e.state.lastResult!;
    final loser = r.loser!, winner = r.winner!;
    final base = t.damageForRound(r.round);
    final extra = r.damage - base;
    final tier = t.marginTierFor(r.scores[winner].total, r.scores[loser].total)!;
    expect(extra, tier.bonus);
    expect(extra, greaterThan(0));
    // A pass counts as 3 points for this: 18 points is the biggest kind of
    // win.
    expect(t.marginCountsPass(r.scores[loser].total), isTrue);
    final level =
        t.marginLevelFor(r.scores[winner].total, r.scores[loser].total);
    expect(level, t.marginBonuses.length);
    expect(Strings.winName(level), Strings.winNames.last);
    final names = [for (final x in e.state.players) x.name];
    await SaveStore().saveGame(e.state);

    final log = _SoundLog();
    await tester.pumpWidget(
        ForgewordApp(assets: assets, store: SaveStore(), sounds: log));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.continueGame));
    await tester.pump();
    await tester.pump();

    int hits() => log.played.where((x) => x == Sfx.damage).length;
    int loserHp() => tester
        .widgetList<HpBar>(find.byType(HpBar))
        .firstWhere((b) => b.name == names[loser])
        .hp;
    final baseLabel = find.byKey(const ValueKey('damage-base'));
    final bigWinLabel = find.byKey(const ValueKey('damage-big-win'));
    Opacity bigWinLine() => tester.widget<Opacity>(find
        .ancestor(
            of: find.byKey(const ValueKey('big-win')),
            matching: find.byType(Opacity))
        .first);

    // Nothing is lost while the words are scored.
    expect(loserHp(), r.hpBefore[loser]);
    // The result: the round's own damage, said and shown.
    for (var i = 0; i < 200 && baseLabel.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(baseLabel, findsOneWidget);
    expect(find.text(Strings.roundWinner(names[winner], names[loser], base)),
        findsOneWidget);
    expect(find.text(Strings.minus(base)), findsOneWidget);
    expect(loserHp(), r.hpBefore[loser] - base);
    expect(hits(), 1);
    // The big win has not shown yet, and the round cannot be left.
    expect(bigWinLabel, findsNothing);
    expect(bigWinLine().opacity, 0);
    expect(find.text(Strings.nextRound), findsNothing);

    // Then the extra damage: its own label, line, drop and sound.
    // The bigger the win, the longer the wait and the larger the label.
    final wait = theme.levelDuration('bonusDamagePause', level);
    expect(wait, greaterThan(theme.duration('bonusDamagePause')));
    await tester.pump(theme.duration('bonusDamagePause'));
    expect(bigWinLabel, findsNothing);
    await tester.pump(wait - theme.duration('bonusDamagePause'));
    expect(bigWinLabel, findsOneWidget);
    final label = find.text(Strings.bigWinDamage(extra, level));
    expect(label, findsOneWidget);
    expect(
        tester.widget<Text>(label).style!.fontSize! /
            tester.widget<Text>(find.text(Strings.minus(base))).style!.fontSize!,
        closeTo(theme.levelSize('bigWinLabelScale', level), 0.001));
    expect(theme.levelSize('bigWinLabelScale', level),
        greaterThan(theme.levelSize('bigWinLabelScale', 1)));
    // The result's line now names the win and gives the HP as a sum,
    // which is underlined.
    final line = find.text(
        Strings.roundBigWin(names[winner], names[loser], base, extra, level));
    expect(line, findsOneWidget);
    expect(bigWinLine().opacity, 1);
    expect([
      for (final s in (tester.widget<Text>(line).textSpan! as TextSpan).children!)
        if (s.style?.decoration == TextDecoration.underline)
          (s as TextSpan).text,
    ], [
      Strings.hpSum(base, extra)
    ]);
    expect(loserHp(), r.hpAfter[loser]);
    expect(hits(), 2);
    expect(find.text(Strings.nextRound), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text('${Strings.hp} ${r.hpAfter[loser]}'), findsOneWidget);

    // A tap on that line says what makes such a win and what a pass counts
    // as, where a tile's score shows.
    final what = find.text(Strings.bigWinShort(names[loser], extra, level));
    expect(find.text(Strings.tapTileHint), findsOneWidget);
    expect(what, findsNothing);
    await tester.tap(line);
    await tester.pump();
    expect(find.text(Strings.tapTileHint), findsNothing);
    expect(what, findsOneWidget);
    expect(
        find.text('${Strings.bigWinReason(tier.ratio, level)}'
            '${Strings.sentenceGap}'
            '${Strings.passCounts(t.marginPassScore)}'),
        findsOneWidget);
    // A tap on a tile shows that tile's score in its place.
    await tester.tap(find
        .descendant(
            of: find.byType(ShowdownScreen), matching: find.byType(TileView))
        .first);
    await tester.pump();
    expect(what, findsNothing);
    expect(find.text(Strings.tapTileHint), findsNothing);
  });

  testWidgets(
      'showdown: a half point while counting stays on one line, so nothing '
      'below it moves', (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    final t = assets.tuning;
    final e = _engine(assets);
    // The first player spells TRAIN with shop letters: the length bonus
    // for 5 letters makes a half point, shown until the total rounds it.
    // The second player passes.
    e.beginTurn();
    e.endShop();
    final speller = e.state.active;
    final p = e.state.activePlayer;
    final word = [
      for (final letter in 'TRAIN'.split(''))
        Tile(
            id: e.state.nextTileId++,
            letter: letter,
            kind: TileKind.shop,
            rarity: t.rarityIndexOf(letter)),
    ];
    p.discard.addAll(p.hand);
    p.hand
      ..clear()
      ..addAll(word);
    expect(e.submitWord([for (final x in word) x.id]), isNull);
    e.beginTurn();
    e.endShop();
    expect(e.pass(), isNull);
    final half = e.state.lastResult!.scores[speller].steps
        .where((s) => s.changesTotal && s.running % 1 != 0)
        .first
        .running
        .toStringAsFixed(1);
    await SaveStore().saveGame(e.state);

    await tester.pumpWidget(ForgewordApp(assets: assets, store: SaveStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.continueGame));
    await tester.pump();
    await tester.pump();
    expect(find.byType(ShowdownScreen), findsOneWidget);

    // Step by step to the end, the HP bars stay where they started.
    double hpTop() => tester.getTopLeft(find.byType(HpBar).first).dy;
    final top = hpTop();
    var sawHalf = false;
    while (find.text(Strings.nextRound).evaluate().isEmpty) {
      await tester.pump(assets.theme.duration('scoreStep'));
      sawHalf |= find.text(half).evaluate().isNotEmpty;
      expect(hpTop(), top);
    }
    expect(sawHalf, isTrue);
    await tester.pumpAndSettle();
  });

  testWidgets('forging in the shop flares the new tile, with its sound',
      (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    final e = _engine(assets);
    e.beginTurn();
    final p = e.state.activePlayer;
    final offer = p.shop.first!;
    for (var i = 0; i < 2; i++) {
      p.discard.add(Tile(
          id: e.state.nextTileId++,
          letter: offer.letter,
          kind: TileKind.shop,
          rarity: offer.rarity));
    }
    await SaveStore().saveGame(e.state);

    final log = _SoundLog();
    await tester.pumpWidget(
        ForgewordApp(assets: assets, store: SaveStore(), sounds: log));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.continueGame));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining("I'm "));
    await tester.pumpAndSettle();
    expect(_keyed('fuse-'), findsNothing);

    await tester.tap(find.byKey(ValueKey('shop-${offer.id}')));
    await tester.pump();
    expect(_keyed('fuse-'), findsOneWidget);
    expect(find.text(Strings.fused(offer.letter, 1)), findsOneWidget);
    expect(log.played.last, Sfx.fuse);

    // The new tile is also shown big in the middle: it turns over from
    // a plain letter to a Silver one, then stays until a tap.
    final silverName = Strings.tileName(offer.letter, 1);
    expect(find.text(Strings.upgradeHeading), findsOneWidget);
    TileView big() =>
        tester.widget<TileView>(find.byKey(const ValueKey('upgrade-tile')));
    expect(big().star, 0);
    final theme = assets.theme;
    await tester.pump(theme.duration('upgradeFade') +
        theme.duration('upgradeTurn') +
        const Duration(milliseconds: 1));
    expect(big().star, 1);
    expect(big().letter, offer.letter);
    expect(find.text(silverName), findsOneWidget);
    await tester.pumpAndSettle();
    await tester.pump(const Duration(seconds: 10));
    expect(find.text(Strings.upgradeHeading), findsOneWidget);
    expect(big().star, 1);
    expect(find.text(silverName), findsOneWidget);
    expect(find.text(Strings.tapToContinue), findsOneWidget);
    await tester.tap(find.text(Strings.upgradeHeading));
    await tester.pumpAndSettle();
    expect(find.text(Strings.upgradeHeading), findsNothing);
    // The Silver is in the bag, bright (still to draw); the tiles that were
    // drawn before are not there any more.
    final silver = tester
        .widgetList<TileView>(_keyed('bag-'))
        .where((w) => w.star == 1)
        .single;
    expect(silver.letter, offer.letter);
    expect(silver.dimmed, isFalse);
    expect(_keyed('bag-'), findsNWidgets(assets.tuning.starterCount + 1));
  });

  testWidgets('the Drawn row holds the tiles already drawn, none dimmed',
      (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    final e = _engine(assets);
    e.beginTurn();
    final p = e.state.activePlayer;
    // Three starters were drawn last turn; the bag was refilled then. A
    // bought K was drawn too, and an item waits in the tray.
    final drawn = p.bag.sublist(0, 3);
    p.bag.removeRange(0, 3);
    final k = Tile(
        id: e.state.nextTileId++,
        letter: 'K',
        kind: TileKind.shop,
        rarity: assets.tuning.rarityIndexOf('K'));
    drawn.add(k);
    p.discard.addAll(drawn);
    p.bagRefilled = true;
    p.itemTray.add('double_strike');
    final total = p.ownedTiles.length;
    await SaveStore().saveGame(e.state);
    await tester.pumpWidget(ForgewordApp(assets: assets, store: SaveStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.continueGame));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining("I'm "));
    await tester.pumpAndSettle();

    expect(find.text(Strings.bagLeft(total - 4, total)), findsOneWidget);
    expect(find.text(Strings.bagRefilled), findsOneWidget);
    expect(find.text(Strings.drawnEmpty), findsNothing);
    // The rows' names are centred on their first lines of tiles.
    double mid(Finder f) => _firstLineMid(tester, f);
    expect(mid(find.text(Strings.drawnRow)),
        closeTo(mid(find.byKey(ValueKey('drawn-${drawn.first.id}'))), 0.5));
    expect(mid(find.text(Strings.itemsRow)),
        closeTo(mid(_keyed('tray-')), 0.5));
    // Each tile is in its row, the Drawn row under the Bag row, and no tile
    // is dimmed.
    final lineTop =
        tester.getTopLeft(find.byKey(const ValueKey('rows-divider'))).dy;
    for (final x in p.ownedTiles) {
      final wasDrawn = drawn.any((d) => d.id == x.id);
      final tile = find.byKey(ValueKey('${wasDrawn ? 'drawn' : 'bag'}-${x.id}'));
      expect(tester.widget<TileView>(tile).dimmed, isFalse, reason: x.letter);
      expect(tester.getTopLeft(tile).dy > lineTop, wasDrawn, reason: x.letter);
    }

    // With an item picked, only the tile that can take it is highlighted,
    // though it is in the Drawn row.
    await tester.tap(_keyed('tray-'));
    await tester.pumpAndSettle();
    for (final x in p.ownedTiles) {
      expect(tester.widget<TileView>(_ownTile(x.id)).highlighted, x.id == k.id,
          reason: x.letter);
    }
    // The highlighted tile has a ring around it; the others have none.
    bool ringed(Tile x) {
      final box = tester.widget<Container>(find
          .descendant(of: _ownTile(x.id), matching: find.byType(Container))
          .first);
      return (box.decoration! as BoxDecoration)
          .boxShadow!
          .any((s) => s.spreadRadius > 0 && s.color == assets.theme.highlight);
    }

    for (final x in p.ownedTiles) {
      expect(ringed(x), x.id == k.id, reason: x.letter);
    }
  });

  testWidgets('the shop says when items add more tiles than can be drawn',
      (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    final t = assets.tuning;
    final e = _engine(assets);
    e.beginTurn();
    final p = e.state.activePlayer;
    // Two extra tiles fit: no message, and the button counts them.
    p.extraDraw = 2;
    await SaveStore().saveGame(e.state);
    await tester.pumpWidget(ForgewordApp(assets: assets, store: SaveStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.continueGame));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining("I'm "));
    await tester.pumpAndSettle();
    expect(find.text(Strings.drawCount(t.handSize + 2)), findsOneWidget);
    expect(find.textContaining('at most'), findsNothing);

    // The showdown's note: all the extra tiles, or the ones that fit and
    // the limit.
    expect(Strings.extraDrawNext(2), '2 extra tiles next turn');
    expect(Strings.extraDrawNext(1, most: t.maxDraw),
        '1 extra tile next turn (you can draw ${t.maxDraw} tiles at most)');
  });

  testWidgets('a full shop keeps a gap under the top bar', (tester) async {
    // Wide and short, like a phone or a tablet browser.
    tester.view.physicalSize = const Size(937, 520);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final assets = _testAssets();
    final e = _engine(assets);
    e.beginTurn();
    final p = e.state.activePlayer;
    // The tallest common shop: an empty bag, and ten drawn tiles (two
    // lines).
    p.discard.addAll(p.bag);
    p.bag.clear();
    for (var i = 0; i < 2; i++) {
      p.discard.add(Tile(
          id: e.state.nextTileId++,
          letter: 'G',
          kind: TileKind.shop,
          rarity: assets.tuning.rarityIndexOf('G')));
    }
    await SaveStore().saveGame(e.state);
    await tester.pumpWidget(ForgewordApp(assets: assets, store: SaveStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.continueGame));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining("I'm "));
    await tester.pumpAndSettle();

    expect(find.text(Strings.bagEmpty), findsOneWidget);
    final layout = GameLayout.of(tester.element(find.byType(ShopScreen)));
    final barBottom = tester.getBottomLeft(find.byType(TopBar)).dy;
    final firstLine = find
        .descendant(
            of: find.byType(SingleChildScrollView), matching: find.byType(Text))
        .first;
    expect(tester.getTopLeft(firstLine).dy - barBottom,
        greaterThanOrEqualTo(layout.px('padding') - 0.5));

    // The empty bag's two lines sit close together, like the note under
    // the row's name.
    expect(tester.widget<Text>(find.text(Strings.bagEmpty)).style!.height,
        assets.theme.size('rowNoteLineHeight'));
    // The coins, and Draw, stand a little apart from the shop's buttons.
    Rect rectOf(String id) => tester.getRect(find
        .byWidgetPredicate((w) => w is TutorialTarget && w.id == id)
        .last);
    expect(
        rectOf(TutorialIds.shopReroll).top -
            rectOf(TutorialIds.shopCoins).bottom,
        closeTo(layout.px('shopCoinsGap'), 0.5));
    expect(
        rectOf(TutorialIds.shopDraw).top - rectOf(TutorialIds.shopSell).bottom,
        closeTo(layout.px('shopDrawGap'), 0.5));
    // The buttons end above the last row beside them, so the gaps do not
    // make the shop any taller.
    expect(rectOf(TutorialIds.shopDraw).bottom,
        lessThan(tester.getRect(find.text(Strings.itemsRow)).bottom));
  });

  testWidgets('the shop counts the draw up to the most tiles allowed',
      (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    final t = assets.tuning;
    final e = _engine(assets);
    e.beginTurn();
    final p = e.state.activePlayer;
    final lost = 2;
    p.extraDraw = t.maxDraw - t.handSize + lost;
    await SaveStore().saveGame(e.state);
    await tester.pumpWidget(ForgewordApp(assets: assets, store: SaveStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.continueGame));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining("I'm "));
    await tester.pumpAndSettle();
    expect(find.text(Strings.drawCount(t.maxDraw)), findsOneWidget);
    expect(find.text(Strings.drawLimit(t.maxDraw, lost)), findsOneWidget);
  });

  testWidgets('a Silver or Gold tile has a metal face, not its rarity colour',
      (tester) async {
    final assets = _testAssets();
    Future<BoxDecoration> face(int star, {bool starter = false}) async {
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(extensions: [assets.theme]),
        home: Center(
          child: TileView(
              letter: 'K',
              value: 5,
              rarityId: starter ? null : assets.tuning.rarities.last.id,
              star: star),
        ),
      ));
      return tester.widget<Container>(find.byType(Container).first).decoration!
          as BoxDecoration;
    }

    // A plain face is its rarity colour, lit from above; it has a lower
    // edge and a shadow, like every tile.
    List<Color> lit(Color c) =>
        assets.theme.face(c, 'tileFace').colors;
    final plain = await face(0);
    expect((plain.gradient! as LinearGradient).colors,
        lit(assets.theme.tileFill(assets.tuning.rarities.last.id)));
    expect(plain.boxShadow, hasLength(2));
    for (var star = 1; star < assets.tuning.stars.length; star++) {
      final metal = await face(star);
      expect((metal.gradient! as LinearGradient).colors,
          assets.theme.starFace(star));
      expect(metal.color, isNull);
    }
    // A starter is always the starter colour.
    expect(((await face(1, starter: true)).gradient! as LinearGradient).colors,
        lit(assets.theme.starterTile));
  });

  testWidgets('forging a letter\'s first Silver grows the tile draw',
      (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    final t = assets.tuning;
    final e = _engine(assets);
    e.beginTurn();
    final p = e.state.activePlayer;
    p.coins = 99;
    // Offers of two different letters. Two copies of the first are in the
    // bag and two of the second in the discard.
    final offers = <Tile>[];
    for (final o in p.shop.whereType<Tile>()) {
      if (offers.every((x) => x.letter != o.letter)) offers.add(o);
    }
    expect(offers.length, greaterThanOrEqualTo(2));
    final [x, y, ...] = offers;
    for (final (o, zone) in [(x, p.bag), (y, p.discard)]) {
      for (var i = 0; i < 2; i++) {
        zone.add(Tile(
            id: e.state.nextTileId++,
            letter: o.letter,
            kind: TileKind.shop,
            rarity: o.rarity));
      }
    }
    await SaveStore().saveGame(e.state);
    await tester.pumpWidget(ForgewordApp(assets: assets, store: SaveStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.continueGame));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining("I'm "));
    await tester.pumpAndSettle();

    final base = t.handSize, step = t.handSizePerUpgradedLetter;
    expect(base + 2 * step, lessThanOrEqualTo(t.maxHandSize));
    String? note() {
      final f = find.byKey(const ValueKey('upgrade-note'));
      return f.evaluate().isEmpty ? null : tester.widget<Text>(f).data;
    }

    Future<void> buy(Tile offer) async {
      await tester.tap(find.byKey(ValueKey('shop-${offer.id}')));
      await tester.pump();
    }

    // Two in one turn: the tile draw grows by one each time, at once.
    await buy(x);
    expect(note(), Strings.tileDrawGrows(base + step, from: base));
    await _closeReveal(tester);
    expect(find.text(Strings.drawCount(base + step)), findsOneWidget);
    await buy(y);
    expect(note(), Strings.tileDrawGrows(base + 2 * step, from: base + step));
    await _closeReveal(tester);
    expect(find.text(Strings.drawCount(base + 2 * step)), findsOneWidget);
  });

  testWidgets('a tap shows the end of the forge reveal, the next closes it',
      (tester) async {
    // Wide and short: the reveal shrinks to fit (it would overflow).
    tester.view.physicalSize = const Size(937, 520);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);
    final assets = _testAssets();
    final e = _engine(assets);
    e.beginTurn();
    final p = e.state.activePlayer;
    final offer = p.shop.first!;
    for (var i = 0; i < 2; i++) {
      p.discard.add(Tile(
          id: e.state.nextTileId++,
          letter: offer.letter,
          kind: TileKind.shop,
          rarity: offer.rarity));
    }
    await SaveStore().saveGame(e.state);
    await tester.pumpWidget(ForgewordApp(assets: assets, store: SaveStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.continueGame));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining("I'm "));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(ValueKey('shop-${offer.id}')));
    await tester.pump();
    TileView big() =>
        tester.widget<TileView>(find.byKey(const ValueKey('upgrade-tile')));
    expect(big().star, 0);
    // A tap while the tile turns shows the Silver at once; it stays.
    await tester.tap(find.text(Strings.upgradeHeading));
    await tester.pump();
    expect(big().star, 1);
    expect(find.text(Strings.tileName(offer.letter, 1)), findsOneWidget);
    await tester.pumpAndSettle();
    expect(find.text(Strings.upgradeHeading), findsOneWidget);
    // A tap anywhere closes it.
    await tester.tapAt(const Offset(10, 10));
    await tester.pump();
    expect(find.text(Strings.upgradeHeading), findsNothing);
    // The taps only closed the reveal: the shop is as it was.
    expect(_keyed('bag-'), findsNWidgets(assets.tuning.starterCount + 1));
    await tester.pumpAndSettle();
  });

  /// A shop where buying the first offer makes a Gold (a Silver and two
  /// plain copies of its letter in the discard), opened on screen. Returns
  /// the offer and the player's starter E.
  Future<(Tile, Tile)> goldShop(
      WidgetTester tester, GameAssets assets, Sounds sounds) async {
    _landscape(tester);
    final e = _engine(assets);
    e.beginTurn();
    final p = e.state.activePlayer;
    final offer = p.shop.first!;
    for (final star in [1, 0, 0]) {
      p.discard.add(Tile(
          id: e.state.nextTileId++,
          letter: offer.letter,
          kind: TileKind.shop,
          rarity: offer.rarity,
          star: star));
    }
    final starterE =
        p.ownedTiles.firstWhere((x) => x.isStarter && x.letter == 'E');
    await SaveStore().saveGame(e.state);
    await tester.pumpWidget(
        ForgewordApp(assets: assets, store: SaveStore(), sounds: sounds));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.continueGame));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining("I'm "));
    await tester.pumpAndSettle();
    return (offer, starterE);
  }

  testWidgets('a Gold lets the player remove a starter, after the reveal',
      (tester) async {
    final assets = _testAssets();
    final log = _SoundLog();
    final (offer, starterE) = await goldShop(tester, assets, log);
    expect(find.text(Strings.removeStarterTitle), findsNothing);

    await tester.tap(find.byKey(ValueKey('shop-${offer.id}')));
    await tester.pump();
    // The reveal comes first; the question waits until it is over.
    expect(find.text(Strings.upgradeHeading), findsOneWidget);
    expect(find.text(Strings.removeStarterTitle), findsNothing);
    // A chain: first the Silver, with no line under it.
    double noteOpacity() => tester
        .widget<Opacity>(find
            .ancestor(
                of: find.byKey(const ValueKey('upgrade-note')),
                matching: find.byType(Opacity))
            .first)
        .opacity;
    final theme = assets.theme;
    await tester.pump(theme.duration('upgradeFade') +
        theme.duration('upgradeTurn') +
        const Duration(milliseconds: 1));
    expect(find.text(Strings.tileName(offer.letter, 1)), findsOneWidget);
    expect(noteOpacity(), 0.0);
    // Then the Gold. Under it, the question that comes next, not the tile
    // draw (it grew with the letter's first Silver).
    await tester.pumpAndSettle();
    expect(find.text(Strings.tileName(offer.letter, 2)), findsOneWidget);
    expect(find.text(Strings.goldRemovesStarter), findsOneWidget);
    expect(noteOpacity(), 1.0);
    expect(find.text(Strings.removeStarterTitle), findsNothing);
    await _closeReveal(tester);
    expect(find.text(Strings.removeStarterTitle), findsOneWidget);

    // Remove does nothing until a starter is picked.
    await tester.tap(find.text(Strings.removeStarter));
    await tester.pump();
    expect(find.text(Strings.removeStarterTitle), findsOneWidget);
    await tester.tap(find.byKey(ValueKey('remove-${starterE.id}')));
    await tester.pump();
    await tester.tap(find.text(Strings.removeStarterNamed('E')));
    await tester.pumpAndSettle();
    expect(find.text(Strings.removeStarterTitle), findsNothing);
    expect(find.text(Strings.starterRemoved('E')), findsOneWidget);
    expect(find.byKey(ValueKey('bag-${starterE.id}')), findsNothing);
    expect(log.played.last, Sfx.sell);

    // Saved: it does not come back.
    final saved = await SaveStore().loadGame();
    expect(saved!.activePlayer.starterRemovals, 0);
    expect(saved.activePlayer.ownedTiles.any((x) => x.id == starterE.id),
        isFalse);
  });

  testWidgets('Keep them all keeps every starter', (tester) async {
    final assets = _testAssets();
    final (offer, starterE) = await goldShop(tester, assets, _SoundLog());
    await tester.tap(find.byKey(ValueKey('shop-${offer.id}')));
    await tester.pump();
    await _closeReveal(tester);
    await tester.tap(find.text(Strings.keepStarters));
    await tester.pumpAndSettle();
    expect(find.text(Strings.removeStarterTitle), findsNothing);
    expect(find.byKey(ValueKey('bag-${starterE.id}')), findsOneWidget);

    // The shop takes taps again: the Gold can be picked. It was forged
    // partly from older copies, so it sells for half.
    final gold = find.byWidgetPredicate((w) =>
        w is TileView &&
        w.key is ValueKey<String> &&
        (w.key! as ValueKey<String>).value.startsWith('bag-') &&
        w.star == 2);
    expect(gold, findsOneWidget);
    await tester.tap(gold);
    await tester.pumpAndSettle();
    expect(find.text(Strings.sellHalfHint), findsOneWidget);
    await tester.tap(find.textContaining('${Strings.sell}: '));
    await tester.pumpAndSettle();
    expect(find.text(Strings.sellHalfBody), findsOneWidget);
  });

  testWidgets('the controller plays each action\'s sound, or the refusal',
      (tester) async {
    final assets = _testAssets();
    final log = _SoundLog();
    final c = GameController(
        assets: assets,
        store: SaveStore(),
        state: _engine(assets).state,
        sounds: log);
    c.startTurn();
    c.buy(0);
    c.reroll();
    c.state.activePlayer.coins = 0;
    c.buy(1);
    c.endShop();
    final first = c.handOrder.first;
    c.toggleTile(first);
    c.toggleTile(first);
    expect(log.played, [
      Sfx.turnStart,
      Sfx.buy,
      Sfx.reroll,
      Sfx.refuse,
      Sfx.draw,
      Sfx.tilePick,
      Sfx.tileDrop,
    ]);
    c.dispose();
  });

  testWidgets(
      'against the computer: choose a level, no curtain, it takes its turn',
      (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    final store = SaveStore();
    await tester.pumpWidget(ForgewordApp(assets: assets, store: store));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.newGame));
    await tester.pumpAndSettle();

    // Two players by default: two name fields, no difficulty.
    expect(find.text(Strings.difficulty), findsNothing);
    expect(find.byKey(const ValueKey('name-1')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('computers-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('name-1')), findsNothing);
    expect(find.text(Strings.yourName), findsOneWidget);
    expect(find.text(Strings.botLevel(assets.bots.defaultLevel)), findsOneWidget);
    // The name box is sized in tile units, like the buttons: its padding
    // comes from the theme, and it is about as high as a button.
    final nameBox = find.byKey(const ValueKey('name-0'));
    final boxLayout = GameLayout.of(tester.element(nameBox));
    final field = tester.widget<TextField>(nameBox);
    expect(field.decoration!.isDense, isTrue);
    expect(
        field.decoration!.contentPadding,
        EdgeInsets.symmetric(
            horizontal: boxLayout.px('textFieldPadX'),
            vertical: boxLayout.px('textFieldPadY')));
    expect(tester.getSize(nameBox).height,
        closeTo(boxLayout.px('buttonHeight'), boxLayout.px('buttonHeight') / 2));
    // Every level's note fits the text column.
    for (var l = 1; l <= assets.bots.levels.length; l++) {
      await tester.tap(find.byKey(ValueKey('level-$l')));
      await tester.pumpAndSettle();
      expect(tester.getSize(find.text(Strings.botLevel(l))).width,
          lessThanOrEqualTo(boxLayout.px('contentWidth')));
    }
    // Another level than the one offered first.
    expect(assets.bots.defaultLevel, isNot(3));
    await tester.tap(find.byKey(const ValueKey('level-3')));
    await tester.pumpAndSettle();
    expect(find.text(Strings.botLevel(3)), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('name-0')), 'Ann');
    await tester.tap(find.text(Strings.start));
    await tester.pump();
    await tester.pump();

    final c = tester.widget<GameScreen>(find.byType(GameScreen)).controller;
    final me = c.state.players[0], ai = c.state.players[1];
    expect(me.name, 'Ann');
    expect(me.isBot, isFalse);
    expect(ai.botLevel, 3);
    expect(ai.name, startsWith(Strings.aiName('')));
    expect(await store.loadOpponent(), (true, 3));

    // Whoever starts, there is no "Pass to" screen. If the computer starts,
    // its turn plays out behind a short wait, then Ann's shop opens.
    expect(find.text(Strings.readyButton('Ann')), findsNothing);
    if (c.state.active == 1) {
      expect(find.byType(BotTurnScreen), findsOneWidget);
      expect(find.text(Strings.botTurn(ai.name)), findsOneWidget);
    }
    await tester.pumpAndSettle();
    expect(c.state.active, 0);
    expect(c.state.phase, Phase.shop);
    expect(find.text(Strings.drawCount(assets.tuning.handSize)), findsOneWidget);

    // Ann passes; the computer plays (if it has not yet) and the showdown
    // shows its word.
    c.endShop();
    c.pass();
    await tester.pumpAndSettle();
    expect(find.byType(ShowdownScreen), findsOneWidget);
    final result = c.state.lastResult!;
    expect(result.scores[1].isPass, isFalse,
        reason: 'the computer finds a word in its starting letters');
    await tester.tap(find.byType(ShowdownScreen));
    await tester.pumpAndSettle();
    expect(find.text(Strings.nextRound), findsOneWidget);
  });

  // ------------------------------------------------------- three players
  testWidgets(
      'three players: two people and the computer, with a Pass to screen',
      (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    final store = SaveStore();
    await tester.pumpWidget(ForgewordApp(assets: assets, store: store));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.newGame));
    await tester.pumpAndSettle();

    // Two people at first. Three players: three name boxes, never a fourth.
    expect(find.byKey(const ValueKey('name-2')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('players-3')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('name-2')), findsOneWidget);
    expect(find.byKey(ValueKey('players-${assets.tuning.maxPlayers + 1}')),
        findsNothing);
    // With the computer as one of the three: two name boxes and a level.
    await tester.tap(find.byKey(const ValueKey('computers-1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('name-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('name-2')), findsNothing);
    // (The label, and the name in the box.)
    expect(find.text('${Strings.playerLabel} 2'), findsWidgets);
    expect(find.text(Strings.yourName), findsNothing);
    expect(find.text(Strings.difficulty), findsOneWidget);
    await tester.enterText(find.byKey(const ValueKey('name-0')), 'Ann');
    await tester.enterText(find.byKey(const ValueKey('name-1')), 'Bob');
    await tester.tap(find.text(Strings.start));
    await tester.pump();
    await tester.pump();

    final c = tester.widget<GameScreen>(find.byType(GameScreen)).controller;
    final players = c.state.players;
    expect([for (final p in players) p.isBot], [false, false, true]);
    expect([players[0].name, players[1].name], ['Ann', 'Bob']);
    expect(players[2].botLevel, assets.bots.defaultLevel);
    // The computer's name is nobody else's.
    expect(players[2].name, startsWith(Strings.aiName('')));
    expect(players[2].name, isNot(Strings.aiName('Bob')));
    expect(c.state.startingHp, assets.tuning.startingHpFor(3));
    expect(await store.loadPlayers(), 3);
    expect(await store.loadOpponent(), (true, assets.bots.defaultLevel));
    expect(c.passesDevice, isTrue);

    // Each person's turn starts behind a Pass to screen; the computer
    // plays its turn by itself.
    Future<int> playRound() async {
      var curtains = 0;
      while (true) {
        await tester.pumpAndSettle();
        if (c.state.phase == Phase.showdown) return curtains;
        final name = c.state.activePlayer.name;
        expect(c.state.activePlayer.isBot, isFalse);
        expect(find.text(Strings.passTo(name)), findsOneWidget);
        curtains++;
        await tester.tap(find.text(Strings.readyButton(name)));
        await tester.pumpAndSettle();
        // Three HP bars in the top bar, and no last words beside them.
        final bar = find.byType(TopBar);
        expect(find.descendant(of: bar, matching: find.byType(HpBar)),
            findsNWidgets(3));
        expect(
            find.descendant(
                of: bar, matching: find.text(Strings.lastWord('Ann', '', 0))),
            findsNothing);
        c.endShop();
        c.pass();
      }
    }

    final first = c.state.firstPlayerThisRound;
    expect(await playRound(), 2);
    expect(find.byType(ShowdownScreen), findsOneWidget);
    await tester.tap(find.byType(ShowdownScreen));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.nextRound));
    // The first turn moves on by one seat; Ann and Bob both passed, so
    // their last words would read "Ann passed".
    expect(await playRound(), 2);
    expect(c.state.lastResult!.order.first, (first + 1) % 3);
    await tester.tap(find.byType(ShowdownScreen));
    await tester.pumpAndSettle();
  });

  testWidgets('three players: three people, and the choice is remembered',
      (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    final store = SaveStore();
    await store.savePlayers(3);
    await tester.pumpWidget(ForgewordApp(assets: assets, store: store));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.newGame));
    await tester.pumpAndSettle();
    for (var i = 0; i < 3; i++) {
      expect(find.byKey(ValueKey('name-$i')), findsOneWidget);
      expect(find.text('${Strings.playerLabel} ${i + 1}'), findsWidgets);
    }
    expect(find.text(Strings.difficulty), findsNothing);
    await tester.tap(find.text(Strings.start));
    await tester.pumpAndSettle();
    final c = tester.widget<GameScreen>(find.byType(GameScreen)).controller;
    expect([for (final p in c.state.players) p.name], Strings.defaultNames);
    expect(c.state.players.any((p) => p.isBot), isFalse);
    expect(find.text(Strings.passTo(c.state.activePlayer.name)), findsOneWidget);

    // All pass; two end level on the most HP and share the win.
    for (var turn = 0; turn < 3; turn++) {
      c.startTurn();
      c.endShop();
      c.pass();
    }
    expect(c.state.phase, Phase.showdown);
    await tester.pumpAndSettle();
    expect(find.text(Strings.tie), findsOneWidget);
    final p = c.state.players;
    p[0].hp = 30;
    p[1].hp = -2;
    p[2].hp = 30;
    c.state.winners = [0, 2];
    c.continueFromShowdown();
    await tester.pumpAndSettle();
    expect(find.text(Strings.shareWin([p[0].name, p[2].name])), findsOneWidget);
    expect(
        find.text(Strings.hpLeft(
            [(p[0].name, 30), (p[2].name, 30), (p[1].name, 0)])),
        findsOneWidget);
    expect(find.text(Strings.rematch), findsOneWidget);
  });

  testWidgets(
      'showdown for three: two bars drop by different amounts, then a big '
      'win for each loser', (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    final t = assets.tuning;
    final theme = assets.theme;
    final e = GameEngine(
        GameEngine.newGame(
            tuning: t, seed: 3, names: ['Ann', 'Bob', 'Kai']),
        dictionary: assets.dictionary,
        items: assets.items);
    // The first player spells TRAIN with shop letters, the second TEA, the
    // third passes.
    void play(String? letters) {
      e.beginTurn();
      e.endShop();
      if (letters == null) {
        expect(e.pass(), isNull);
        return;
      }
      final p = e.state.activePlayer;
      final word = [
        for (final letter in letters.split(''))
          Tile(
              id: e.state.nextTileId++,
              letter: letter,
              kind: TileKind.shop,
              rarity: t.rarityIndexOf(letter)),
      ];
      p.discard.addAll(p.hand);
      p.hand
        ..clear()
        ..addAll(word);
      expect(e.submitWord([for (final x in word) x.id]), isNull);
    }

    final order = List.of(e.state.orderThisRound);
    play('TRAIN');
    play('TEA');
    play(null);
    final r = e.state.lastResult!;
    final best = order[0], second = order[1], last = order[2];
    int base(int p) => r.losses[p] - r.bonuses[p];
    int level(int p) => t.marginLevelFor(r.bestScore, r.scores[p].total);
    expect(r.best, [best]);
    expect(base(second), t.damageShareForRound(r.round, 1, 3));
    expect(base(last), t.damageForRound(r.round));
    expect(base(second), lessThan(base(last)));
    expect(r.bonuses[second], greaterThan(0));
    expect(r.bonuses[last], greaterThan(r.bonuses[second]));
    expect(level(last), greaterThan(level(second)));
    final names = [for (final x in e.state.players) x.name];
    await SaveStore().saveGame(e.state);

    final log = _SoundLog();
    await tester.pumpWidget(
        ForgewordApp(assets: assets, store: SaveStore(), sounds: log));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.continueGame));
    await tester.pump();
    await tester.pump();

    int hits() => log.played.where((x) => x == Sfx.damage).length;
    int hpOf(int p) => tester
        .widgetList<HpBar>(find.byType(HpBar))
        .firstWhere((b) => b.name == names[p])
        .hp;
    final baseLabel = find.byKey(const ValueKey('damage-base'));
    final bigWinLabel = find.byKey(const ValueKey('damage-big-win'));

    // Three words, on smaller tiles than two words have.
    final layout = GameLayout.of(tester.element(find.byType(ShowdownScreen)));
    expect(layout.px('showdownTileThree'), lessThan(layout.px('showdownTile')));
    for (final tile in tester.widgetList<TileView>(find.descendant(
        of: find.byType(ShowdownScreen), matching: find.byType(TileView)))) {
      expect(tile.size, lessThanOrEqualTo(layout.px('showdownTileThree')));
    }

    // The result: who has the best word, and each loser's own damage.
    for (var i = 0; i < 400 && baseLabel.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(baseLabel, findsNWidgets(2));
    expect(
        find.text(Strings.roundResult([
          names[best]
        ], [
          for (final p in r.losers) (names[p], base(p)),
        ])),
        findsOneWidget);
    expect(find.text(Strings.minus(base(second))), findsOneWidget);
    expect(find.text(Strings.minus(base(last))), findsOneWidget);
    expect(hpOf(best), r.hpBefore[best]);
    expect(hpOf(second), r.hpBefore[second] - base(second));
    expect(hpOf(last), r.hpBefore[last] - base(last));
    expect(hits(), 1);
    expect(bigWinLabel, findsNothing);
    expect(find.text(Strings.nextRound), findsNothing);

    // Then both big wins together: a label on each bar (both the smallest
    // size, so that they do not run into each other) and one line.
    await tester.pump(theme.levelDuration('bonusDamagePause', level(last)));
    expect(bigWinLabel, findsNWidgets(2));
    for (final p in [second, last]) {
      final label = find.text(Strings.bigWinDamage(r.bonuses[p], level(p)));
      expect(label, findsOneWidget);
      expect(
          tester.widget<Text>(label).style!.fontSize! /
              tester
                  .widget<Text>(find.text(Strings.minus(base(p))))
                  .style!
                  .fontSize!,
          closeTo(theme.levelSize('bigWinLabelScale', 1), 0.001));
    }
    final line = find.text(Strings.roundResult([
      names[best]
    ], [
      for (final p in r.losers) (names[p], base(p)),
    ], extras: [
      for (final p in r.losers) r.bonuses[p],
    ]));
    expect(line, findsOneWidget);
    expect(hpOf(second), r.hpAfter[second]);
    expect(hpOf(last), r.hpAfter[last]);
    expect(hits(), 2);
    expect(find.text(Strings.nextRound), findsOneWidget);
    await tester.pumpAndSettle();

    // A tap on the line: each loser's extra HP, then what makes each win
    // and what a pass counts as.
    await tester.tap(line);
    await tester.pump();
    expect(
        find.text([
          for (final p in r.losers)
            Strings.bigWinShort(names[p], r.bonuses[p], level(p)),
        ].join(Strings.sentenceGap)),
        findsOneWidget);
    final reasons = [
      for (final p in r.losers)
        Strings.bigWinReason(
            t.marginTierFor(r.bestScore, r.scores[p].total)!.ratio, level(p)),
    ];
    expect(reasons.toSet(), hasLength(2));
    expect(find.text(reasons.first), findsOneWidget);
    expect(
        find.text([reasons.last, Strings.passCounts(t.marginPassScore)]
            .join(Strings.sentenceGap)),
        findsOneWidget);
  });

  testWidgets('draft for three: lowest HP first, the last picker has two left',
      (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    final t = assets.tuning;
    final e = GameEngine(
        GameEngine.newGame(
            tuning: t, seed: 3, names: ['Ann', 'Bob', 'Kai']),
        dictionary: assets.dictionary,
        items: assets.items);
    for (var round = 1; round <= t.draftRounds.first; round++) {
      for (var turn = 0; turn < 3; turn++) {
        e.beginTurn();
        e.endShop();
        e.pass();
      }
      if (round == t.draftRounds.first) {
        e.state.players[0].hp = 50;
        e.state.players[1].hp = 80;
        e.state.players[2].hp = 20;
      }
      e.continueFromShowdown();
    }
    final d = e.state.draft!;
    expect(d.order, [2, 0, 1]);
    final offers = List.of(d.offers);
    expect(offers, hasLength(t.draftSize));
    await SaveStore().saveGame(e.state);

    await tester.pumpWidget(ForgewordApp(assets: assets, store: SaveStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.continueGame));
    await tester.pumpAndSettle();

    expect(find.text('Kai picks first (least HP), then Ann, then Bob.'),
        findsOneWidget);
    expect(
        find.text(Strings.draftFirst('Kai', DraftReason.lowerHp,
            then: ['Ann', 'Bob'])),
        findsOneWidget);
    Future<void> take(String id) async {
      await tester.tap(find.byKey(ValueKey('draft-$id')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Strings.takeItem(Strings.itemName(id))));
      await tester.pumpAndSettle();
    }

    await take(offers[0]);
    expect(
        find.text('${Strings.draftTook('Kai', Strings.itemName(offers[0]))} '
            '${Strings.draftNow('Ann')}'),
        findsOneWidget);
    await take(offers[1]);
    expect(
        find.text('${Strings.draftTook('Ann', Strings.itemName(offers[1]))} '
            '${Strings.draftNow('Bob')}'),
        findsOneWidget);
    expect(_keyed('draft-'), findsNWidgets(t.draftSize - 2));
    await take(offers[2]);
    expect(find.text(Strings.draftHeading), findsNothing);
    expect(find.textContaining('Pass to'), findsOneWidget);
  });

  testWidgets('three players: one person against two computer players',
      (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    final t = assets.tuning;
    final store = SaveStore();
    await tester.pumpWidget(ForgewordApp(assets: assets, store: store));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.newGame));
    await tester.pumpAndSettle();

    // With two players the computer can play one; with three, two. One
    // player is always a person.
    expect(find.byKey(const ValueKey('computers-1')), findsOneWidget);
    expect(find.byKey(const ValueKey('computers-2')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('players-3')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('computers-3')), findsNothing);
    await tester.tap(find.byKey(const ValueKey('computers-2')));
    await tester.pumpAndSettle();
    expect(find.text(Strings.yourName), findsOneWidget);
    expect(find.byKey(const ValueKey('name-1')), findsNothing);
    expect(find.text(Strings.difficulty), findsOneWidget);
    // Back to two players: the computer plays one of them.
    await tester.tap(find.byKey(const ValueKey('players-2')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('computers-2')), findsNothing);
    expect(find.text(Strings.yourName), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('players-3')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('computers-2')));
    await tester.pumpAndSettle();
    await tester.enterText(find.byKey(const ValueKey('name-0')), 'Ann');
    await tester.tap(find.text(Strings.start));
    await tester.pump();
    await tester.pump();

    final c = tester.widget<GameScreen>(find.byType(GameScreen)).controller;
    final players = c.state.players;
    expect([for (final p in players) p.isBot], [false, true, true]);
    expect([for (final p in players) p.botLevel],
        [null, assets.bots.defaultLevel, assets.bots.defaultLevel]);
    // Two different names.
    expect(players[1].name, isNot(players[2].name));
    expect(await store.loadComputers(), 2);
    expect(await store.loadPlayers(), 3);
    expect(c.passesDevice, isFalse);

    // Ann passes every round. The computer players take their turns one
    // after the other by themselves, and pick in the draft too. There is
    // never a Pass to screen.
    final draftRound = t.draftRounds.first;
    var annPicked = false;
    for (var step = 0; step < 100 && c.state.round <= draftRound; step++) {
      await tester.pumpAndSettle();
      expect(c.state.phase, isNot(Phase.handoff));
      expect(c.isBotTurn, isFalse);
      switch (c.state.phase) {
        case Phase.shop:
          expect(c.state.active, 0);
          c.endShop();
          c.pass();
        case Phase.showdown:
          c.continueFromShowdown();
        case Phase.draft:
          // The computer players that pick before Ann have picked.
          expect(c.isBotPicking, isFalse);
          expect(c.state.draft!.picker, 0);
          expect(c.state.draft!.taken.length, c.state.draft!.order.indexOf(0));
          annPicked = true;
          c.chooseDraftItem(c.state.draft!.remaining.first);
          c.takeDraftItem();
        default:
          fail('unexpected ${c.state.phase}');
      }
    }
    await tester.pumpAndSettle();
    expect(annPicked, isTrue);
    expect(c.state.round, draftRound + 1);
    // The draft is over (those that pick after Ann picked too), and each
    // player has an item from it (a computer player may also have bought
    // one in its shop).
    expect(c.state.draft, isNull);
    expect([
      for (final p in players)
        p.itemTray.length +
            p.ownedTiles.fold<int>(0, (n, x) => n + x.items.length),
    ], everyElement(greaterThanOrEqualTo(1)));
  });

  testWidgets('a name stops at the longest a name can be', (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    final most = assets.maxNameLength;
    expect(most, greaterThan(0));
    final store = SaveStore();
    // A name saved before there was a limit is cut when the screen opens.
    await store.saveNames(['A' * (most + 5), 'Bob']);
    await tester.pumpWidget(ForgewordApp(assets: assets, store: store));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.newGame));
    await tester.pumpAndSettle();
    String text(int i) => tester
        .widget<TextField>(find.byKey(ValueKey('name-$i')))
        .controller!
        .text;
    expect(text(0), 'A' * most);
    // Typing stops at the limit.
    await tester.enterText(
        find.byKey(const ValueKey('name-1')), 'B' * (most + 3));
    expect(text(1), 'B' * most);
    await tester.tap(find.text(Strings.start));
    await tester.pump();
    await tester.pump();
    final c = tester.widget<GameScreen>(find.byType(GameScreen)).controller;
    expect([for (final p in c.state.players) p.name],
        ['A' * most, 'B' * most]);
  });

  testWidgets('tile letters use the display font, the rest the text font',
      (tester) async {
    // A theme of its own, so the test does not depend on the fonts chosen.
    final theme = GameTheme.fromJson({
      ...Map<String, dynamic>.from(
          jsonDecode(File('assets/themes/plain/theme.json').readAsStringSync())
              as Map),
      'fontFamily': 'Text font',
      'displayFontFamily': 'Display font',
      'displayText': ['tileLetter', 'tileValue'],
    }, basePath: 'assets/themes/plain/');
    final assets = _testAssets();
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(extensions: [theme]),
      home: Center(
        child: Column(children: [
          TileView(
              letter: 'K',
              value: 5,
              rarityId: assets.tuning.rarities.last.id),
          GameButton(label: 'Go', onPressed: () {}),
        ]),
      ),
    ));
    TextStyle styleOf(String text) =>
        tester.widget<Text>(find.text(text)).style!;
    expect(styleOf('K').fontFamily, 'Display font');
    expect(styleOf('5').fontFamily, 'Display font');
    expect(styleOf('Go').fontFamily, 'Text font');
    // A font with every weight in one file is told which weight to draw.
    expect(styleOf('K').fontVariations, GameTheme.weightAxis(FontWeight.bold));
    expect(styleOf('5').fontVariations,
        GameTheme.weightAxis(FontWeight.normal));
    // Without a display font, everything is the text font.
    expect(
        GameTheme.fromJson({
          ...Map<String, dynamic>.from(jsonDecode(
              File('assets/themes/plain/theme.json').readAsStringSync()) as Map),
          'fontFamily': 'Text font',
          'displayFontFamily': null,
        }, basePath: 'assets/themes/plain/')
            .fontFor('tileLetter'),
        'Text font');
  });

  testWidgets('a hit leaves the lost HP pale for a moment, then it drains',
      (tester) async {
    final assets = _testAssets();
    final theme = assets.theme;
    Widget bar(int hp) => MaterialApp(
          theme: ThemeData(extensions: [theme]),
          home: Center(child: HpBar(name: 'Ann', hp: hp, maxHp: 100)),
        );
    double width(String key) =>
        tester.getSize(find.byKey(ValueKey(key))).width;
    Color? pale() => (tester
            .widget<DecoratedBox>(find.byKey(const ValueKey('hp-lost')))
            .decoration as BoxDecoration)
        .color;

    await tester.pumpWidget(bar(100));
    await tester.pumpAndSettle();
    final full = width('hp-fill');
    expect(pale(), isNull);

    // The number and the fill drop at once; the lost part stays, pale.
    await tester.pumpWidget(bar(60));
    await tester.pump();
    expect(find.text('${Strings.hp} 60'), findsOneWidget);
    expect(width('hp-fill'), closeTo(full * 0.6, 0.01));
    expect(width('hp-lost'), closeTo(full, 0.01));
    expect(pale(), theme.color('hpLost'));
    // It holds still at first...
    await tester.pump(theme.duration('hpLostHold') ~/ 2);
    expect(width('hp-lost'), closeTo(full, 0.01));
    // ...then drains down to the fill.
    await tester.pump(theme.duration('hpLostHold'));
    expect(width('hp-lost'), lessThan(full));
    expect(width('hp-lost'), greaterThan(full * 0.6));
    await tester.pumpAndSettle();
    expect(width('hp-lost'), closeTo(full * 0.6, 0.01));
    expect(pale(), isNull);

    // A second hit before the first has drained: one pale part for both.
    await tester.pumpWidget(bar(50));
    await tester.pump();
    await tester.pumpWidget(bar(30));
    await tester.pump();
    expect(width('hp-fill'), closeTo(full * 0.3, 0.01));
    expect(width('hp-lost'), closeTo(full * 0.6, 0.01));
    await tester.pumpAndSettle();
    // HP won back shows at once, with nothing pale.
    await tester.pumpWidget(bar(100));
    await tester.pump();
    expect(width('hp-fill'), closeTo(full, 0.01));
    expect(pale(), isNull);
  });

  testWidgets('a glint crosses its child once, when asked, and ends',
      (tester) async {
    final assets = _testAssets();
    final theme = assets.theme;
    Widget glint(bool play) => MaterialApp(
          theme: ThemeData(extensions: [theme]),
          home: Center(
            child: Glint(
              play: play,
              order: 1,
              radius: 4,
              child: const TileView(letter: 'K', value: 5),
            ),
          ),
        );
    Gradient? band() => (tester
            .widget<DecoratedBox>(find
                .descendant(
                    of: find.byType(Glint),
                    matching: find.byType(DecoratedBox))
                .first)
            .decoration as BoxDecoration)
        .gradient;

    // Not asked: nothing is drawn over the child.
    await tester.pumpWidget(glint(false));
    await tester.pump();
    expect(band(), isNull);
    await tester.pumpAndSettle();
    // Asked: it waits its turn in the row, crosses and is gone.
    await tester.pumpWidget(glint(true));
    await tester.pump();
    await tester.pump(theme.duration('glintStagger') ~/ 2);
    expect(band(), isNull);
    await tester.pump(theme.duration('glintStagger'));
    expect(band(), isNotNull);
    expect((band()! as LinearGradient).colors[1], theme.color('glint'));
    await tester.pumpAndSettle();
    expect(band(), isNull);
    // The same size with or without it.
    expect(tester.getSize(find.byType(Glint)),
        tester.getSize(find.byType(TileView)));
  });

  testWidgets('a Silver tile glints when the hand is dealt, not when it '
      'comes back from the word', (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    final t = assets.tuning;
    final e = _engine(assets);
    e.beginTurn();
    e.endShop();
    final p = e.state.activePlayer;
    final silver = Tile(
        id: e.state.nextTileId++,
        letter: 'T',
        kind: TileKind.shop,
        rarity: t.rarityIndexOf('T'),
        star: 1);
    p.hand.add(silver);
    await SaveStore().saveGame(e.state);

    await tester.pumpWidget(ForgewordApp(assets: assets, store: SaveStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.continueGame));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining("I'm "));
    await tester.pump();

    Glint glintOf(int id) => tester.widget<Glint>(find.ancestor(
        of: find.byKey(ValueKey('hand-$id')), matching: find.byType(Glint)));
    expect(glintOf(silver.id).play, isTrue);
    expect(glintOf(p.hand.first.id).play, isFalse);
    await tester.pumpAndSettle();

    // Into the word and back: the tile is dealt no second time.
    await tester.tap(find.byKey(ValueKey('hand-${silver.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ValueKey('word-${silver.id}')));
    await tester.pump();
    expect(glintOf(silver.id).play, isFalse);
    await tester.pumpAndSettle();
  });

  testWidgets('the title tiles drop in one by one over a warm glow',
      (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    await tester.pumpWidget(ForgewordApp(assets: assets, store: SaveStore()));
    await tester.pump();
    await tester.pump();
    expect(find.byType(ForgeGlow), findsOneWidget);
    final first = find.byType(TileView).first;
    final last = find.byType(TileView).last;
    // Each tile's place, which the drop is drawn above.
    Finder placeOf(Finder tile) =>
        find.ancestor(of: tile, matching: find.byType(Appear)).first;
    final rest = tester.getTopLeft(placeOf(first)).dy;
    // Laid out in their places from the start (nothing moves the screen)...
    expect(tester.getTopLeft(placeOf(last)).dy, rest);
    double lift(Finder tile) => tester
        .widget<Transform>(
            find.ancestor(of: tile, matching: find.byType(Transform)).first)
        .transform
        .getTranslation()
        .y;
    // ...but drawn above them: the first tile is already falling while the
    // last one still waits at the top.
    await tester.pump(assets.theme.duration('drop') ~/ 2);
    expect(lift(first), lessThan(0));
    expect(lift(last), lessThan(lift(first)));
    await tester.pumpAndSettle();
    expect(lift(first), 0);
    expect(lift(last), 0);
    expect(tester.getTopLeft(placeOf(first)).dy, rest);
    expect(tester.getTopLeft(first).dy, rest);
  });

  testWidgets('sparks fly once behind the winner\'s name', (tester) async {
    final assets = _testAssets();
    await tester.pumpWidget(MaterialApp(
      theme: ThemeData(extensions: [assets.theme]),
      home: const Center(child: Sparks(child: Text('Ann wins'))),
    ));
    await tester.pump();
    await tester.pump(assets.theme.duration('sparks') ~/ 2);
    expect(tester.hasRunningAnimations, isTrue);
    // No layout of their own, and they end.
    expect(tester.getSize(find.byType(Sparks)),
        tester.getSize(find.text('Ann wins')));
    await tester.pumpAndSettle();
    expect(tester.hasRunningAnimations, isFalse);
  });

  testWidgets('tiles fly between the hand and the word, and never hold up '
      'fast typing or tapping', (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    final t = assets.tuning;
    final e = _engine(assets);
    e.beginTurn();
    e.endShop();
    final p = e.state.activePlayer;
    Tile tile(String letter) => Tile(
        id: e.state.nextTileId++,
        letter: letter,
        kind: TileKind.shop,
        rarity: t.rarityIndexOf(letter));
    final t1 = tile('T'), ee = tile('E'), a = tile('A');
    p.discard.addAll(p.hand);
    p.hand
      ..clear()
      ..addAll([t1, ee, a]);
    await SaveStore().saveGame(e.state);

    await tester.pumpWidget(ForgewordApp(assets: assets, store: SaveStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.continueGame));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining("I'm "));
    await tester.pumpAndSettle();

    Finder word(Tile x) => find.byKey(ValueKey('word-${x.id}'));
    Finder hand(Tile x) => find.byKey(ValueKey('hand-${x.id}'));
    int pictures() => find.byType(TileView).evaluate().length - p.hand.length;
    double seen(Finder tile) => tester
        .widget<Opacity>(
            find.ancestor(of: tile, matching: find.byType(Opacity)).first)
        .opacity;
    expect(pictures(), 0);

    // One tap. In the same frame the tile is in the word row, unseen for
    // now, while a picture of it flies there from the hand.
    final from = tester.getTopLeft(hand(t1));
    await tester.tap(hand(t1));
    await tester.pump();
    expect(word(t1), findsOneWidget);
    expect(hand(t1), findsNothing);
    final to = tester.getTopLeft(word(t1));
    await tester.pump();
    expect(seen(word(t1)), 0);
    expect(pictures(), 1);
    // The picture: a tile with no key of its own.
    final flying =
        find.byWidgetPredicate((w) => w is TileView && w.key == null);
    expect(tester.getTopLeft(flying), from);
    await tester.pump(assets.theme.duration('travel') ~/ 2);
    expect(tester.getTopLeft(flying).dy, lessThan(from.dy));
    expect(tester.getTopLeft(flying).dy, greaterThan(to.dy));
    // A tap on its place takes it back at once, picture or no picture.
    await tester.tap(word(t1));
    await tester.pump();
    expect(word(t1), findsNothing);
    expect(hand(t1), findsOneWidget);
    await tester.pumpAndSettle();
    expect(pictures(), 0);
    expect(seen(hand(t1)), 1);
    expect(tester.getTopLeft(hand(t1)), from);

    // Three keys before the screen is drawn even once: all three count.
    await tester.sendKeyEvent(LogicalKeyboardKey.keyT, character: 't');
    await tester.sendKeyEvent(LogicalKeyboardKey.keyE, character: 'e');
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA, character: 'a');
    await tester.pump();
    expect(_keyed('word-'), findsNWidgets(3));
    expect(find.textContaining('TEA scores'), findsOneWidget);
    // Backspace a frame later, then the letter again a frame after that.
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.backspace);
    await tester.pump();
    expect(word(a), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.keyA, character: 'a');
    await tester.pump();
    expect(word(a), findsOneWidget);
    // Enter while the pictures are still in the air plays the word.
    expect(tester.hasRunningAnimations, isTrue);
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(find.byType(TurnScreen), findsNothing);
  });

  testWidgets('a bought letter flies from the shop to the Bag row',
      (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    await tester.pumpWidget(ForgewordApp(assets: assets, store: SaveStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.newGame));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.start));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining("I'm "));
    await tester.pumpAndSettle();

    // The cheapest letter for sale.
    final offers = tester.widgetList<TileView>(_keyed('shop-')).toList()
      ..sort((a, b) => a.value.compareTo(b.value));
    final key = (offers.first.key! as ValueKey<String>).value;
    final id = int.parse(key.substring('shop-'.length));
    final from = tester.getTopLeft(find.byKey(ValueKey(key)));
    final tiles = find.byType(TileView).evaluate().length;

    await tester.tap(find.byKey(ValueKey(key)));
    await tester.pump();
    // Owned at once: it is in the Bag row and can be tapped there.
    final bought = find.byKey(ValueKey('bag-$id'));
    expect(bought, findsOneWidget);
    expect(find.byKey(ValueKey(key)), findsNothing);
    await tester.pump();
    // The picture: a tile with no key of its own.
    final flying =
        find.byWidgetPredicate((w) => w is TileView && w.key == null);
    expect(flying, findsOneWidget);
    expect(tester.getTopLeft(flying), from);
    await tester.tap(bought);
    await tester.pump();
    expect(tester.widget<TileView>(bought).highlighted, isTrue);
    await tester.pumpAndSettle();
    expect(flying, findsNothing);
    expect(find.byType(TileView).evaluate().length, tiles);
  });

  group('rearranging the hand by dragging', () {
    /// A spelling screen with these shop tiles as the hand; [item] goes on
    /// the first tile.
    Future<(GameController, List<Tile>)> spelling(
        WidgetTester tester, String letters,
        {String? item}) async {
      _landscape(tester);
      final assets = _testAssets();
      final t = assets.tuning;
      final e = _engine(assets);
      e.beginTurn();
      e.endShop();
      final p = e.state.activePlayer;
      final tiles = [
        for (final letter in letters.split(''))
          Tile(
              id: e.state.nextTileId++,
              letter: letter,
              kind: TileKind.shop,
              rarity: t.rarityIndexOf(letter)),
      ];
      if (item != null) tiles.first.attach(item, 1);
      p.discard.addAll(p.hand);
      p.hand
        ..clear()
        ..addAll(tiles);
      await SaveStore().saveGame(e.state);
      await tester.pumpWidget(ForgewordApp(assets: assets, store: SaveStore()));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Strings.continueGame));
      await tester.pumpAndSettle();
      await tester.tap(find.textContaining("I'm "));
      await tester.pumpAndSettle();
      final c = tester.widget<GameScreen>(find.byType(GameScreen)).controller;
      return (c, tiles);
    }

    Finder hand(Tile x) => find.byKey(ValueKey('hand-${x.id}'));
    Finder word(Tile x) => find.byKey(ValueKey('word-${x.id}'));

    testWidgets('a dragged tile follows the finger, the others make room, '
        'and it stays where it is dropped', (tester) async {
      final (c, tiles) = await spelling(tester, 'TEARS');
      final [t1, e1, a1, r1, s1] = tiles;
      final theme = _testAssets().theme;
      List<int> ids(List<Tile> xs) => [for (final x in xs) x.id];
      expect(c.handOrder, ids(tiles));
      double x(Tile tile) => tester.getCenter(hand(tile)).dx;
      final at = [for (final tile in tiles) x(tile)];
      final step = at[1] - at[0];
      double scaleOf(Tile tile) => tester
          .widget<AnimatedScale>(find
              .ancestor(of: hand(tile), matching: find.byType(AnimatedScale))
              .first)
          .scale;

      // A press does nothing yet: it may become a drag.
      final finger = await tester.startGesture(tester.getCenter(hand(t1)));
      await tester.pump();
      expect(c.word, isEmpty);
      expect(scaleOf(t1), 1.0);
      // Moved a little: still nothing. Moved further: the tile is picked
      // up and follows the finger along the row.
      final slop = theme.size('dragSlop') * tester.getSize(hand(t1)).width;
      await finger.moveBy(Offset(slop / 2, 0));
      await tester.pump();
      expect(x(t1), at[0]);
      await finger.moveBy(Offset(2.1 * step - slop / 2, 0));
      await tester.pump();
      expect(x(t1), closeTo(at[0] + 2.1 * step, 0.01));
      expect(scaleOf(t1), theme.size('dragScale'));
      expect(scaleOf(e1), 1.0);
      // The tiles it has passed move one place to the left.
      await tester.pump(theme.duration('handShift'));
      expect(x(e1), closeTo(at[0], 0.01));
      expect(x(a1), closeTo(at[1], 0.01));
      expect(x(r1), closeTo(at[3], 0.01));
      // Nothing has changed until it is dropped.
      expect(c.handOrder, ids(tiles));
      // It does not leave the row at either end.
      await finger.moveBy(Offset(10 * step, 40));
      await tester.pump();
      expect(x(t1), closeTo(at[4], 0.01));
      expect(tester.getCenter(hand(t1)).dy, tester.getCenter(hand(r1)).dy);
      await finger.moveBy(Offset(-10 * step, -40));
      await tester.pump();
      expect(x(t1), closeTo(at[0] + 2.1 * step, 0.01));

      // Dropped: it takes the third place, and it is not in the word.
      await finger.up();
      await tester.pump();
      expect(c.handOrder, ids([e1, a1, t1, r1, s1]));
      expect(c.word, isEmpty);
      await tester.pumpAndSettle();
      expect([for (final tile in [e1, a1, t1, r1, s1]) x(tile)],
          [for (final v in at) closeTo(v, 0.01)]);
      expect(scaleOf(t1), 1.0);

      // To the left as well, and past the end is the end.
      final again = await tester.startGesture(tester.getCenter(hand(s1)));
      await again.moveBy(Offset(-3.6 * step, 0));
      await tester.pump();
      await again.up();
      await tester.pumpAndSettle();
      expect(c.handOrder, ids([s1, e1, a1, t1, r1]));
      c.moveHandTile(e1.id, 99);
      await tester.pumpAndSettle();
      expect(c.handOrder, ids([s1, a1, t1, r1, e1]));
      // A tap still puts a tile into the word, and typing takes the tiles
      // in the hand's new order.
      await tester.tap(hand(t1));
      await tester.pumpAndSettle();
      expect(c.word, [t1.id]);
      expect(word(t1), findsOneWidget);
    });

    testWidgets('a tap acts when the finger lifts, or as soon as another '
        'finger comes down, so fast taps keep their order', (tester) async {
      final (c, tiles) = await spelling(tester, 'TEARS');
      final [t1, e1, a1, r1, _] = tiles;
      final order = List.of(c.handOrder);

      // Two fingers, the second down before the first is up.
      final one = await tester.startGesture(tester.getCenter(hand(a1)),
          pointer: 11);
      expect(c.word, isEmpty);
      final two = await tester.startGesture(tester.getCenter(hand(t1)),
          pointer: 12);
      expect(c.word, [a1.id]);
      await two.up();
      expect(c.word, [a1.id, t1.id]);
      // The first finger moving or lifting later changes nothing more.
      await one.moveBy(const Offset(200, 0));
      await one.up();
      expect(c.word, [a1.id, t1.id]);
      await tester.pumpAndSettle();
      expect(c.handOrder, order);

      // A finger that slips a little while tapping still taps.
      final slip = await tester.startGesture(tester.getCenter(hand(e1)));
      await slip.moveBy(Offset(tester.getSize(hand(e1)).width * 0.2, 0));
      await slip.up();
      expect(c.word, [a1.id, t1.id, e1.id]);
      expect(c.handOrder, order);
      await tester.pumpAndSettle();

      // A finger held on a hand tile while another taps a word tile: the
      // held tile goes in first.
      final held = await tester.startGesture(tester.getCenter(hand(r1)),
          pointer: 13);
      await tester.tap(word(a1), pointer: 14);
      expect(c.word, [t1.id, e1.id, r1.id]);
      await held.up();
      expect(c.word, [t1.id, e1.id, r1.id]);
      await tester.pumpAndSettle();
    });

    testWidgets('a tile typed into the word while it is dragged just goes '
        'there', (tester) async {
      final (c, tiles) = await spelling(tester, 'TEARS');
      final t1 = tiles.first;
      final order = List.of(c.handOrder);
      final finger = await tester.startGesture(tester.getCenter(hand(t1)));
      await finger.moveBy(const Offset(120, 0));
      await tester.pump();
      await tester.sendKeyEvent(LogicalKeyboardKey.keyT);
      await tester.pump();
      expect(c.word, [t1.id]);
      await finger.moveBy(const Offset(50, 0));
      await finger.up();
      await tester.pumpAndSettle();
      expect(c.word, [t1.id]);
      expect(c.handOrder, order);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a tile with an item: holding it shows its card, dragging '
        'it moves it', (tester) async {
      final (c, tiles) = await spelling(tester, 'KEARS', item: 'double_strike');
      final k = tiles.first;
      final theme = _testAssets().theme;
      final order = List.of(c.handOrder);

      // Held still: the card, and then neither a tap nor a drag.
      final held = await tester.startGesture(tester.getCenter(hand(k)));
      await tester.pump(theme.duration('peekHold'));
      await tester.pump();
      expect(find.byType(ItemPeekCard), findsOneWidget);
      await held.moveBy(const Offset(200, 0));
      await tester.pump();
      await held.up();
      await tester.pump();
      expect(find.byType(ItemPeekCard), findsNothing);
      expect(c.word, isEmpty);
      expect(c.handOrder, order);

      // Moved before that: a drag, and no card.
      final step =
          tester.getCenter(hand(tiles[1])).dx - tester.getCenter(hand(k)).dx;
      final drag = await tester.startGesture(tester.getCenter(hand(k)));
      await drag.moveBy(Offset(step, 0));
      await tester.pump(theme.duration('peekHold'));
      expect(find.byType(ItemPeekCard), findsNothing);
      await drag.up();
      await tester.pumpAndSettle();
      expect(c.handOrder, [order[1], order[0], ...order.skip(2)]);
      expect(c.word, isEmpty);

      // A short tap still plays it.
      await tester.tap(hand(k));
      await tester.pumpAndSettle();
      expect(c.word, [k.id]);
    });
  });

  testWidgets('showdown: "Nice" rises off a score of exactly 69 points',
      (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    final t = assets.tuning;
    final e = _engine(assets);
    // H (3 points), a Silver E and a Gold X: 69 points. The other player
    // passes.
    e.beginTurn();
    e.endShop();
    final p = e.state.activePlayer;
    Tile tile(String letter, int star) => Tile(
        id: e.state.nextTileId++,
        letter: letter,
        kind: TileKind.shop,
        rarity: t.rarityIndexOf(letter),
        star: star);
    final word = [tile('H', 0), tile('E', 1), tile('X', 2)];
    p.discard.addAll(p.hand);
    p.hand
      ..clear()
      ..addAll(word);
    expect(e.submitWord([for (final x in word) x.id]), isNull);
    e.beginTurn();
    e.endShop();
    expect(e.pass(), isNull);
    final r = e.state.lastResult!;
    final total = r.scores[r.winner!].total;
    final text = Strings.scoreCheers[total];
    expect(Strings.scoreCheers.keys, [total]);
    expect(text, isNotNull);
    await SaveStore().saveGame(e.state);

    await tester.pumpWidget(
        ForgewordApp(assets: assets, store: SaveStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.continueGame));
    await tester.pump();
    await tester.pump();

    // Not while the word is still being scored: only once the score is
    // final.
    final cheer = find.byKey(const ValueKey('score-cheer'));
    expect(cheer, findsNothing);
    for (var i = 0; i < 200 && cheer.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(find.text('$total'), findsOneWidget);
    // One label, off the winner's score: a pass has none.
    expect(cheer, findsOneWidget);
    final label = find.descendant(of: cheer, matching: find.text(text!));
    expect(label, findsOneWidget);
    // In red, as a big win's label is.
    expect(tester.widget<Text>(label).style!.color, assets.theme.danger);
    // It rises and fades once, and moves nothing.
    final scoreAt = tester.getRect(find.text('$total'));
    final next = find.text(Strings.nextRound);
    for (var i = 0; i < 200 && next.evaluate().isEmpty; i++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    await tester.pumpAndSettle();
    expect(next, findsOneWidget);
    expect(tester.getRect(find.text('$total')), scoreAt);
    expect(cheer, findsOneWidget);
  });

  testWidgets('the computer drafts, resumes without a curtain and rematches',
      (tester) async {
    final assets = _testAssets();
    final store = SaveStore();
    final c = GameController.newGame(
        assets: assets,
        store: store,
        names: ['Ann', 'AI Bob'],
        botLevels: [null, 5]);
    final draftRound = assets.tuning.draftRounds.first;

    // Play (Ann passes every round) until the first draft is done.
    var draftsSeen = 0;
    List<String>? botOffers;
    while (c.state.round <= draftRound) {
      if (c.isBotTurn) {
        await c.playBotTurn();
        continue;
      }
      switch (c.state.phase) {
        case Phase.shop:
          c.endShop();
        case Phase.spell:
          c.pass();
        case Phase.showdown:
          c.continueFromShowdown();
        case Phase.draft:
          draftsSeen++;
          if (c.isBotPicking) {
            botOffers = c.state.draft!.remaining;
            c.playBotDraft();
          } else {
            c.chooseDraftItem(c.state.draft!.remaining.last);
            c.takeDraftItem();
          }
        case Phase.handoff:
        case Phase.gameOver:
          fail('no curtain and no game over expected, got ${c.state.phase}');
      }
    }
    expect(draftsSeen, 2);
    final aiItems = c.state.players[1].itemTray;
    expect(aiItems, hasLength(1));
    expect(c.state.players[0].itemTray, hasLength(1));
    // Level 5 drafts by preference: the best item on offer when it picked.
    expect(aiItems.single,
        assets.bots.draftOrder.firstWhere(botOffers!.contains));
    // If it picked last, the next screen tells Ann what it took.
    final unseen = c.unseenBotPick;
    if (unseen != null) expect(unseen, (1, aiItems.single));

    // Saved and resumed: still against the computer, and Ann's turn (or
    // the computer's) comes without a curtain.
    final saved = GameState.fromJson(
        jsonDecode(jsonEncode(c.state.toJson())) as Map<String, dynamic>);
    expect(saved.players[1].botLevel, 5);
    final resumed =
        GameController(assets: assets, store: store, state: saved, resumed: true);
    expect(resumed.resumeCurtain, isFalse);
    expect(resumed.vsComputer, isTrue);
    expect(resumed.isBotTurn || resumed.state.phase == Phase.shop, isTrue);

    // A rematch keeps the computer and its level.
    resumed.rematch();
    expect(resumed.state.players[1].botLevel, 5);
    expect(resumed.state.round, 1);
    c.dispose();
    resumed.dispose();
  });

  // Plays the whole tutorial, then keeps its game. With [savedGame], a game
  // was saved before, and keeping the tutorial's game replaces it.
  Future<void> walkTutorial(WidgetTester tester,
      {required bool savedGame}) async {
    _landscape(tester);
    final assets = _testAssets();
    final store = SaveStore();
    if (savedGame) await store.saveGame(_engine(assets).state);
    final savedRound = (await store.loadGame())?.round;
    // A turn timer is set: the tutorial must not use it.
    final settings = Settings(
        store: store,
        theme: assets.theme.id,
        turnTimer: assets.turnTimer.optionsSeconds.firstWhere((s) => s > 0));
    addTearDown(settings.dispose);
    await tester.pumpWidget(
        ForgewordApp(assets: assets, store: store, settings: settings));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.howToPlay));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.tutorial).first);
    await tester.pumpAndSettle();

    final layer = tester.state<TutorialLayerState>(find.byType(TutorialLayer));
    final c = tester.widget<GameScreen>(find.byType(GameScreen)).controller;
    final me = c.state.players[0];
    TutorialStep? step() => layer.director.value?.step;
    final reached = <String>{};

    // The texts that a ring's line runs through at step [id]: a line of
    // text that the top or bottom of a ring crosses (the result under the
    // words, the coins over a tile's score), or a single number that its
    // left or right side crosses (the next letter's price coin). A text
    // is inside a lit-up part or outside it, never across its edge. (A
    // ring's side is not checked against a line of text: the test font is
    // about twice as wide as the real one. A single number is taken at
    // half the test font's width, about its real one.)
    List<String> ringCrossings(String id) {
      final rings = <Rect>[
        for (final p in tester.widgetList<CustomPaint>(find.descendant(
            of: find.byType(TutorialLayer),
            matching: find.byType(CustomPaint))))
          if (p.painter.runtimeType.toString() == '_ScrimPainter')
            ...((p.painter as dynamic).holes as List<Rect>),
      ];
      final own = [
        find.byKey(ValueKey('tutorial-$id')),
        find.byKey(const ValueKey('end-tutorial')),
      ];
      bool between(double x, double a, double b) => x > a && x < b;
      final out = <String>[];
      for (final e in find.byType(RichText).evaluate()) {
        final f = find.byElementPredicate((x) => identical(x, e));
        if (own.any((o) =>
            find.descendant(of: o, matching: f).evaluate().isNotEmpty)) {
          continue;
        }
        // Not a text that has faded out (points that rose off a tile).
        var seen = true;
        e.visitAncestorElements((a) {
          final w = a.widget;
          if (w is Opacity && w.opacity == 0) seen = false;
          return seen;
        });
        if (!seen) continue;
        final text = (e.widget as RichText).text.toPlainText();
        final box = tester.getRect(f);
        // The letters themselves, without the room above and below them.
        final narrow = text.length == 1 ? box.width / 4 : 0.0;
        final t = Rect.fromLTRB(box.left + narrow, box.top + box.height / 5,
            box.right - narrow, box.bottom - box.height / 5);
        for (final r in rings) {
          final acrossLine = t.right > r.left &&
              t.left < r.right &&
              (between(r.top, t.top, t.bottom) ||
                  between(r.bottom, t.top, t.bottom));
          final acrossNumber = text.length == 1 &&
              t.bottom > r.top &&
              t.top < r.bottom &&
              (between(r.left, t.left, t.right) ||
                  between(r.right, t.left, t.right));
          if (acrossLine || acrossNumber) {
            out.add('$id: the ring $r runs through "$text" at $t');
          }
        }
      }
      return out;
    }

    // Waits for step [id] (the game and the computer play on meanwhile),
    // then checks it has text and that what it points at is on screen.
    Future<void> reach(String id) async {
      for (var i = 0; i < 600 && step()?.id != id; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
      await tester.pumpAndSettle();
      expect(step()?.id, id);
      reached.add(id);
      final text = layer.director.value!.text;
      expect(text, isNotEmpty, reason: id);
      expect(text, isNot(contains('null')), reason: id);
      final targets = step()!.targets;
      if (targets.isNotEmpty) {
        expect(targets.any((t) => layer.rectOf(t) != null), isTrue,
            reason: '$id points at $targets');
      }
      expect(ringCrossings(id), isEmpty);
      // The text box keeps off End tutorial and, in the draft, off what
      // the chosen item does.
      final box = find.byKey(ValueKey('tutorial-$id'));
      if (box.evaluate().isNotEmpty) {
        final r = tester.getRect(box);
        final end = find.byKey(const ValueKey('end-tutorial'));
        if (end.evaluate().isNotEmpty) {
          expect(r.overlaps(tester.getRect(end)), isFalse,
              reason: '$id covers End tutorial');
        }
        // (Once an item is chosen. Before that the line is only a hint,
        // and the draft keeps room for the longest item text, which in
        // the test's wide font leaves no free place for a long step.)
        final summary = find.byKey(const ValueKey('chosen-item-text'));
        if (summary.evaluate().isNotEmpty &&
            tester.widget<Text>(summary).data != Strings.draftChoose) {
          expect(r.overlaps(tester.getRect(summary)), isFalse,
              reason: '$id covers what the item does');
        }
      }
    }

    Finder target(String id) => find
        .byWidgetPredicate((w) => w is TutorialTarget && w.id == id)
        .last;
    Future<void> tap(Finder f) async {
      await tester.tap(f);
      await tester.pumpAndSettle();
    }

    Future<void> next(String id) async {
      await reach(id);
      await tap(find.text(Strings.tutorialNext));
    }

    Future<void> tapStep(String id, String targetId) async {
      await reach(id);
      await tap(target(targetId));
    }

    Future<void> spell(String id, String word) async {
      await reach(id);
      final used = <int>{};
      for (final letter in word.split('')) {
        final x = me.hand
            .firstWhere((x) => x.letter == letter && !used.contains(x.id));
        used.add(x.id);
        await tap(find.byKey(ValueKey('hand-${x.id}')));
      }
    }

    // The player's L in the showdown, as the text asks in round 3.
    Future<void> tapL(String id) async {
      await reach(id);
      final l = c.state.lastResult!.scores[0].tiles
          .firstWhere((x) => x.letter == 'L');
      await tap(find.byKey(ValueKey('showdown-tile-${l.id}')));
    }


    Future<void> attach(String id, String letter) async {
      await reach(id);
      final x = me.ownedTiles
          .firstWhere((x) => x.letter == letter && !x.isStarter);

      // Holding the item shows its card off the tiles it can go on, and
      // above the tutorial's dimming.
      final finger = await tester.startGesture(tester.getCenter(_keyed('tray-')));
      await tester.pump(assets.theme.duration('peekHold') * 2);
      final card = find.byType(ItemPeekCard);
      expect(card, findsOneWidget);
      // Below the item or beside it (the test font is too wide to say
      // more: its card is much taller than the real one).
      final cardRect = tester.getRect(card);
      final itemRect = tester.getRect(_keyed('tray-'));
      expect(
          cardRect.top >= itemRect.bottom ||
              cardRect.left >= itemRect.right ||
              cardRect.right <= itemRect.left,
          isTrue,
          reason: '$id: card $cardRect, item $itemRect');
      // Drawn outside the tutorial layer (which holds the dimming), so on
      // top of it.
      final layerBox = tester.renderObject(find.byType(TutorialLayer));
      var inLayer = false;
      for (RenderObject? r = tester.renderObject(card); r != null; r = r.parent) {
        if (identical(r, layerBox)) inLayer = true;
      }
      expect(inLayer, isFalse, reason: '$id: the card is under the dimming');
      await finger.up();
      await tester.pumpAndSettle();
      expect(card, findsNothing);
      await tap(_keyed('tray-'));
      await tap(_ownTile(x.id));
      await tap(target(TutorialIds.dialogConfirm));
    }

    // Round 1: buy an L (it goes into the bag), spell, showdown.
    await next('welcome');
    await next('hp');
    await next('shop');
    await next('coins');
    await tapStep('buyFirst', TutorialIds.shopSlot(0));
    await next('bag');
    await tapStep('draw', TutorialIds.shopDraw);
    await spell('spell', 'LEARN');
    expect(find.byType(TurnCountdown), findsNothing);
    // While a step points elsewhere, or waits for Next, keys do nothing.
    await reach('spellButtons');
    final spelled = List.of(c.word);
    for (final k in [LogicalKeyboardKey.backspace, LogicalKeyboardKey.enter]) {
      await tester.sendKeyEvent(k);
      await tester.pumpAndSettle();
    }
    expect(c.word, spelled);
    expect(c.state.phase, Phase.spell);
    await next('spellButtons');
    // Where Play word can be tapped, Enter plays the word too.
    await reach('play');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    await tapL('tapTile');
    await next('tileScore');
    // Round 1 is no big win: the round's damage, and what makes it more.
    final rules = c.state.tuning;
    await reach('result');
    expect(
        layer.director.value!.text,
        allOf(
            contains('you lose ${rules.damageForRound(1)} HP.'),
            contains('extra HP when the scores are far apart')));
    await next('result');
    // While a step waits for Next, Enter does not leave the showdown.
    await reach('income');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(c.state.phase, Phase.showdown);
    await next('income');
    // Where Next round can be tapped, Enter does the same.
    await reach('nextRound');
    await tester.sendKeyEvent(LogicalKeyboardKey.enter);
    await tester.pumpAndSettle();
    expect(c.state.phase, isNot(Phase.showdown));

    // Round 2: the computer goes first; the Bag row shows what is left; a
    // second and a third L forge a Silver.
    await next('income2');
    await reach('bagLeft');
    expect(layer.director.value!.text, contains('4 of your 9 tiles'));
    expect(find.text(Strings.bagLeft(4, 9)), findsOneWidget);
    await next('bagLeft');
    await tapStep('buySecond', TutorialIds.shopSlot(1));
    await tapStep('forge', TutorialIds.shopSlot(3));
    expect(me.ownedTiles.where((x) => x.letter == 'L' && x.star == 1),
        hasLength(1));
    // The reveal stays until a tap; the tutorial waits for it.
    expect(layer.director.value!.step!.id, 'reveal');
    await _closeReveal(tester);
    await next('silver');
    await next('handGrows');
    await next('gold');
    await next('supply');
    await next('goldReward');
    await next('interest');
    await tapStep('draw2', TutorialIds.shopDraw);
    await spell('spell2', 'TONSIL');
    await tapStep('play2', TutorialIds.spellPlay);
    // Round 2 is a huge win (17 points against 4, the second kind): the
    // text and the showdown both say how much of the damage is extra.
    final big = rules.marginTierFor(17, 4)!;
    final level = rules.marginLevelFor(17, 4);
    expect(level, 2);
    await reach('result2');
    expect(
        layer.director.value!.text,
        allOf(
            contains('loses ${rules.damageForRound(2) + big.bonus} HP.'),
            contains('That includes ${big.bonus} extra HP for a '
                '${Strings.winName(level).toLowerCase()}.')));
    expect(
        find.text(Strings.roundBigWin(
            c.state.players[0].name,
            c.state.players[1].name,
            rules.damageForRound(2),
            big.bonus,
            level)),
        findsOneWidget);
    await next('result2');
    await tapStep('nextRound2', TutorialIds.showdownNext);

    // Round 3: reroll, buy an item, attach it, lock the shop; then a draft.
    await reach('income3');
    expect(find.text(Strings.bagLeft(3, 9)), findsOneWidget);
    await next('income3');
    await tapStep('reroll', TutorialIds.shopReroll);
    await tapStep('buyItem', TutorialIds.shopItem);
    await tap(target(TutorialIds.dialogConfirm));
    await attach('attach', 'L');
    await tapStep('lock', TutorialIds.shopLock);
    await tapStep('draw3', TutorialIds.shopDraw);
    await spell('spell3', 'RETAIL');
    await tapStep('play3', TutorialIds.spellPlay);
    await tapL('tapTile3');
    await reach('tileScore3');
    expect(layer.director.value!.text, contains('Silver L'));
    expect(layer.director.value!.text, contains('which makes 12'));
    await next('tileScore3');
    expect(find.byKey(const ValueKey('tile-detail')), findsOneWidget);
    await next('result3');
    await tapStep('toDraft', TutorialIds.showdownNext);
    await reach('draft');
    expect(layer.director.value!.text, contains('Full Stop'));
    await next('draft');
    await reach('draftAdds');
    expect(layer.director.value!.text,
        contains('Brackets adds points instead'));
    await next('draftAdds');
    await reach('draftChoose');
    // Choosing an item moves nothing up or down, and the buttons stay on
    // the screen.
    final itemTop = tester.getRect(_keyed('draft-').first).top;
    final buttonTop = tester.getRect(find.text(Strings.seeMyTiles)).top;
    await tap(_keyed('draft-').first);
    expect(tester.getRect(_keyed('draft-').first).top, closeTo(itemTop, 0.01));
    expect(tester.getRect(find.text(Strings.seeMyTiles)).top,
        closeTo(buttonTop, 0.01));
    expect(tester.getRect(find.text(Strings.seeMyTiles)).bottom,
        lessThanOrEqualTo(tester.view.physicalSize.height));
    await tapStep('draftTake', TutorialIds.draftTake);

    // Round 4: the locked shop kept the K; a word of the player's own.
    await next('locked');
    await tapStep('buyK', TutorialIds.shopSlot(0));

    await attach('attach4', 'K');
    await next('sell');
    await tapStep('draw4', TutorialIds.shopDraw);
    expect(assets.dictionary.contains('LINKS'), isTrue);
    await spell('spell4', 'LINKS');
    await tap(target(TutorialIds.spellPlay));
    await next('result4');
    await reach('end');

    // Every step that shows was seen; nothing was saved until now.
    expect(reached,
        {for (final s in assets.tutorial!.steps) if (!s.hidden) s.id});
    expect((await store.loadGame())?.round, savedRound);
    expect(savedRound, isNot(c.state.round));
    await tap(find.text(Strings.keepPlaying));
    if (savedGame) {
      // The game asks before replacing the saved game. The tutorial steps
      // aside meanwhile, so the question can be seen and answered.
      final box = find.byKey(const ValueKey('tutorial-end'));
      expect(find.text(Strings.keepGameTitle), findsOneWidget);
      expect(box, findsNothing);
      // Cancel keeps the saved game; the tutorial's last step comes back.
      await tap(find.text(Strings.cancel));
      expect(find.text(Strings.keepGameTitle), findsNothing);
      expect(step()?.id, 'end');
      expect(box, findsOneWidget);
      expect((await store.loadGame())?.round, savedRound);
      // Asked again, and this time the question's Keep playing.
      await tap(find.text(Strings.keepPlaying));
      expect(find.text(Strings.keepGameTitle), findsOneWidget);
      await tap(find.text(Strings.keepPlaying));
      expect(find.text(Strings.keepGameTitle), findsNothing);
    }
    expect(layer.director.value, isNull);
    final kept = await store.loadGame();
    expect(kept?.round, c.state.round);
  }

  testWidgets('the tutorial plays through, lighting each step, then is kept',
      (tester) => walkTutorial(tester, savedGame: false));

  testWidgets('keeping the tutorial\'s game asks before replacing a saved game',
      (tester) => walkTutorial(tester, savedGame: true));

  testWidgets('End tutorial goes back to the title and saves nothing',
      (tester) async {
    _landscape(tester);
    final store = SaveStore();
    await tester.pumpWidget(ForgewordApp(assets: _testAssets(), store: store));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.howToPlay));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.tutorial).first);
    await tester.pumpAndSettle();
    expect(find.text(Strings.tutorialNext), findsOneWidget);

    await tester.tap(find.text(Strings.endTutorial));
    await tester.pumpAndSettle();
    expect(find.text(Strings.newGame), findsOneWidget);
    expect(find.text(Strings.continueGame), findsNothing);
    expect(find.text(Strings.tutorialNext), findsNothing);
    expect(await store.loadGame(), isNull);
  });
}
