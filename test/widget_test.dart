import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:type_foundry/engine/dictionary.dart';
import 'package:type_foundry/engine/item.dart';
import 'package:type_foundry/engine/tuning.dart';
import 'package:type_foundry/main.dart';
import 'package:type_foundry/ui/game_assets.dart';
import 'package:type_foundry/ui/save_store.dart';
import 'package:type_foundry/ui/strings.dart';
import 'package:type_foundry/ui/theme/game_theme.dart';
import 'package:type_foundry/ui/widgets/tile_view.dart';

GameAssets _testAssets() {
  final tuning = Tuning.fromJson(
      jsonDecode(File('assets/config/tuning.json').readAsStringSync()));
  final items = parseItems(
      jsonDecode(File('assets/config/items.json').readAsStringSync()) as List);
  final theme = GameTheme.fromJson(
    jsonDecode(File('assets/themes/plain/theme.json').readAsStringSync()),
    basePath: 'assets/themes/plain/',
  );
  return GameAssets(
    tuning: tuning,
    items: items,
    theme: theme,
    dictionary: Dictionary(File('assets/words/enable.txt').readAsLinesSync()),
  );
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
}
