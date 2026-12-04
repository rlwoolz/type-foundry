import 'dart:convert';
import 'dart:io';

import 'package:type_foundry/engine/dictionary.dart';
import 'package:type_foundry/engine/game_engine.dart';
import 'package:type_foundry/engine/game_state.dart';
import 'package:type_foundry/engine/item.dart';
import 'package:type_foundry/engine/tile.dart';
import 'package:type_foundry/engine/tuning.dart';

Tuning loadTuning() => Tuning.fromJson(
    jsonDecode(File('assets/config/tuning.json').readAsStringSync()));

Dictionary? _dictionary;

/// The real word list (loaded once).
Dictionary loadDictionary() => _dictionary ??=
    Dictionary(File('assets/words/enable.txt').readAsLinesSync());

/// The enabled items from items.json.
List<ItemDef> loadItems() => parseItems(
    jsonDecode(File('assets/config/items.json').readAsStringSync()) as List);

/// A new game. Without [items] there are no drafts.
GameEngine newEngine({int seed = 42, Tuning? tuning, List<ItemDef>? items}) {
  final state = GameEngine.newGame(
    tuning: tuning ?? loadTuning(),
    seed: seed,
    names: const ['Ann', 'Bob'],
  );
  return GameEngine(state,
      dictionary: loadDictionary(), items: items ?? const []);
}

/// Moves the game to the active player's spell phase.
void toSpell(GameEngine e) {
  if (e.state.phase == Phase.handoff) e.beginTurn();
  if (e.state.phase == Phase.shop) e.endShop();
}

/// Ids of hand tiles spelling [word] (each tile used once), or null.
List<int>? idsFor(GameEngine e, String word) {
  final pool = List<Tile>.of(e.state.activePlayer.hand);
  final ids = <int>[];
  for (final ch in word.toUpperCase().split('')) {
    final i = pool.indexWhere((x) => x.letter == ch);
    if (i < 0) return null;
    ids.add(pool.removeAt(i).id);
  }
  return ids;
}

/// Plays the first of [candidates] the active player can spell, else passes.
String playAny(GameEngine e, List<String> candidates) {
  toSpell(e);
  for (final w in candidates) {
    final ids = idsFor(e, w);
    if (ids != null && e.submitWord(ids) == null) return w;
  }
  e.pass();
  return '';
}

Tile shopTile(int id, String letter, Tuning t, {int star = 0}) => Tile(
      id: id,
      letter: letter,
      kind: TileKind.shop,
      rarity: t.rarityIndexOf(letter),
      star: star,
    );
