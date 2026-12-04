import 'dart:convert';
import 'dart:io';

import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:type_foundry/engine/dictionary.dart';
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
import 'package:type_foundry/ui/screens/showdown_screen.dart';
import 'package:type_foundry/ui/settings.dart';
import 'package:type_foundry/ui/sound/sounds.dart';
import 'package:type_foundry/ui/strings.dart';
import 'package:type_foundry/ui/theme/game_theme.dart';
import 'package:type_foundry/ui/widgets/item_tile.dart';
import 'package:type_foundry/ui/widgets/tile_view.dart';

GameAssets _testAssets() {
  dynamic json(String path) => jsonDecode(File(path).readAsStringSync());
  final tuning = Tuning.fromJson(json('assets/config/tuning.json'));
  final items = parseItems(json('assets/config/items.json') as List);
  final app = json('assets/config/app.json') as Map;
  final themes = {
    for (final id in app['themes'] as List)
      id as String: GameTheme.fromJson(json('assets/themes/$id/theme.json'),
          basePath: 'assets/themes/$id/'),
  };
  return GameAssets(
    tuning: tuning,
    items: items,
    theme: themes[app['theme']]!,
    themes: themes,
    dictionary: Dictionary(File('assets/words/enable.txt').readAsLinesSync()),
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
        TypeFoundryApp(assets: _testAssets(), store: SaveStore()));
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
        TypeFoundryApp(assets: _testAssets(), store: SaveStore()));
    await tester.pumpAndSettle();

    expect(find.text(Strings.rotateDevice), findsOneWidget);
    expect(find.text(Strings.newGame), findsNothing);
  });

  testWidgets('new game → curtain → shop → buy → spell; Continue appears',
      (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    await tester.pumpWidget(TypeFoundryApp(assets: assets, store: SaveStore()));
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

    // The turn starts in the shop. Buying an offer moves it to the bench.
    Finder keyed(String prefix) => find.byWidgetPredicate((w) =>
        w.key is ValueKey<String> &&
        (w.key! as ValueKey<String>).value.startsWith(prefix));
    final starters = assets.tuning.starters.length;
    expect(keyed('shop-'), findsNWidgets(assets.tuning.shopSize));
    expect(keyed('bench-'), findsNothing);
    expect(keyed('owned-'), findsNothing);
    // The In play row shows the whole deck: the starters to begin with.
    expect(keyed('deck-'), findsNWidgets(starters));
    await tester.tap(keyed('shop-').first);
    await tester.pumpAndSettle();
    expect(keyed('shop-'), findsNWidgets(assets.tuning.shopSize - 1));
    expect(keyed('bench-'), findsOneWidget);

    // Every remaining offer of the letter just bought is marked as owned.
    final bought = tester.widget<TileView>(keyed('bench-')).letter;
    final sameLetter = tester
        .widgetList<TileView>(keyed('shop-'))
        .where((w) => w.letter == bought)
        .length;
    expect(keyed('owned-'), findsNWidgets(sameLetter));

    // Put into play asks first; Cancel keeps the tile on the bench.
    await tester.tap(keyed('bench-'));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.putIntoPlay));
    await tester.pumpAndSettle();
    expect(find.textContaining('into play?'), findsOneWidget);
    await tester.tap(find.text(Strings.cancel));
    await tester.pumpAndSettle();
    expect(keyed('bench-'), findsOneWidget);
    await tester.tap(find.text(Strings.putIntoPlay));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.putIntoPlay).last);
    await tester.pumpAndSettle();
    expect(keyed('bench-'), findsNothing);
    expect(keyed('deck-'), findsNWidgets(starters + 1));

    await tester.tap(find.text(Strings.drawTiles));
    await tester.pumpAndSettle();
    expect(find.text(Strings.tapToSpell), findsOneWidget);
    expect(find.text(Strings.playWord), findsOneWidget);

    // Back to the title: the game was saved, so Continue is offered.
    await tester.tap(find.text(Strings.menu));
    await tester.pumpAndSettle();
    expect(find.text(Strings.continueGame), findsOneWidget);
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

    await tester.pumpWidget(TypeFoundryApp(assets: assets, store: SaveStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.continueGame));
    await tester.pumpAndSettle();

    expect(find.text(Strings.draftHeading), findsOneWidget);
    expect(_keyed('draft-'), findsNWidgets(assets.tuning.draftSize));
    for (final id in offers.take(2)) {
      await tester.tap(find.byKey(ValueKey('draft-$id')));
      await tester.pumpAndSettle();
      await tester.tap(find.text(Strings.takeItem(Strings.itemName(id))));
      await tester.pumpAndSettle();
    }
    expect(find.text(Strings.draftHeading), findsNothing);
    expect(find.textContaining('Pass to'), findsOneWidget);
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
    p.bench.add(k);
    p.itemTray.add('double_strike');
    await SaveStore().saveGame(e.state);

    await tester.pumpWidget(TypeFoundryApp(assets: assets, store: SaveStore()));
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
    expect(find.text(Strings.attachHint(name)), findsOneWidget);
    await tester.tap(find.byKey(ValueKey('bench-${k.id}')));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.attach));
    await tester.pumpAndSettle();
    expect(_keyed('tray-'), findsNothing);
    final bench = find.byKey(ValueKey('bench-${k.id}'));
    expect(tester.widget<TileView>(bench).items, ['double_strike']);

    // Hovering with a mouse shows the item card; leaving hides it.
    expect(find.byType(ItemPeekCard), findsNothing);
    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await mouse.addPointer(location: Offset.zero);
    addTearDown(mouse.removePointer);
    await mouse.moveTo(tester.getCenter(bench));
    await tester.pump();
    expect(find.byType(ItemPeekCard), findsOneWidget);
    expect(find.text(name), findsOneWidget);
    await mouse.moveTo(Offset.zero);
    await tester.pump();
    expect(find.byType(ItemPeekCard), findsNothing);

    // Pressing and holding shows it too, without picking the tile.
    final hold = assets.theme.duration('peekHold');
    final finger = await tester.startGesture(tester.getCenter(bench));
    await tester.pump(hold * 2);
    expect(find.byType(ItemPeekCard), findsOneWidget);
    await finger.up();
    await tester.pump();
    expect(find.byType(ItemPeekCard), findsNothing);
    expect(find.text(Strings.benchTileHint), findsNothing);

    // A short tap still picks it.
    await tester.tap(bench);
    await tester.pumpAndSettle();
    expect(find.text(Strings.benchTileHint), findsOneWidget);
  });

  testWidgets('a Chameleon tile asks which letter to play it as',
      (tester) async {
    _landscape(tester);
    final assets = _testAssets();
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

    await tester.pumpWidget(TypeFoundryApp(assets: assets, store: SaveStore()));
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

  testWidgets('how to play uses tuning numbers', (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    await tester.pumpWidget(TypeFoundryApp(assets: assets, store: SaveStore()));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.howToPlay));
    await tester.pumpAndSettle();
    // An early paragraph: the list builds lazily, so later ones may not exist.
    expect(
        find.textContaining('Reroll (${assets.tuning.rerollCost} coins)'),
        findsOneWidget);
  });

  testWidgets('settings: pick another look and turn sound off; both saved',
      (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    await tester.pumpWidget(TypeFoundryApp(assets: assets, store: SaveStore()));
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
    final word = [tile('T'), tile('E'), tile('A')];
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
        TypeFoundryApp(assets: assets, store: SaveStore(), sounds: log));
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

    // A tap shows the rest at once: the result, the damage, the button.
    await tester.tap(find.byType(ShowdownScreen));
    await tester.pumpAndSettle();
    expect(find.text(Strings.nextRound), findsOneWidget);
    expect(find.text(Strings.minus(result.damage)), findsOneWidget);
    expect(log.played.last, Sfx.damage);
  });

  testWidgets('a match 3 in the shop flares the new tile, with its sound',
      (tester) async {
    _landscape(tester);
    final assets = _testAssets();
    final e = _engine(assets);
    e.beginTurn();
    final p = e.state.activePlayer;
    final offer = p.shop.first!;
    for (var i = 0; i < 2; i++) {
      p.bench.add(Tile(
          id: e.state.nextTileId++,
          letter: offer.letter,
          kind: TileKind.shop,
          rarity: offer.rarity));
    }
    await SaveStore().saveGame(e.state);

    final log = _SoundLog();
    await tester.pumpWidget(
        TypeFoundryApp(assets: assets, store: SaveStore(), sounds: log));
    await tester.pumpAndSettle();
    await tester.tap(find.text(Strings.continueGame));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining("I'm "));
    await tester.pumpAndSettle();
    expect(_keyed('fuse-'), findsNothing);

    await tester.tap(find.byKey(ValueKey('shop-${offer.id}')));
    await tester.pump();
    expect(_keyed('fuse-'), findsOneWidget);
    expect(find.text(Strings.fused(offer.letter, 1, onBench: true)),
        findsOneWidget);
    expect(log.played.last, Sfx.fuse);
    await tester.pumpAndSettle();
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
}
