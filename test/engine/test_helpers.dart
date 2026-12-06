import 'dart:convert';
import 'dart:io';

import 'package:type_foundry/engine/dictionary.dart';
import 'package:type_foundry/engine/game_engine.dart';
import 'package:type_foundry/engine/game_state.dart';
import 'package:type_foundry/engine/item.dart';
import 'package:type_foundry/engine/tile.dart';
import 'package:type_foundry/engine/tuning.dart';
import 'package:type_foundry/engine/word_finder.dart';
import 'package:type_foundry/engine/word_list.dart';

Tuning loadTuning() => Tuning.fromJson(
    jsonDecode(File('assets/config/tuning.json').readAsStringSync()));

Dictionary? _dictionary;
WordList? _words;
WordFinder? _finder;

/// The real word list, grouped by how common the words are (loaded once).
WordList loadWordList() => _words ??=
    WordList.parse(File('assets/words/words.txt').readAsStringSync());

/// The real word list (loaded once).
Dictionary loadDictionary() =>
    _dictionary ??= Dictionary(loadWordList().words);

/// An anagram index of the real word list (built once).
WordFinder loadWordFinder() =>
    _finder ??= WordFinder.fromList(loadWordList());

/// The enabled items from items.json; with [all], the switched-off ones
/// too (for the tests of effects no enabled item uses).
List<ItemDef> loadItems({bool all = false}) {
  final json =
      jsonDecode(File('assets/config/items.json').readAsStringSync()) as List;
  return all
      ? [for (final e in json) ItemDef.fromJson(Map<String, dynamic>.from(e as Map))]
      : parseItems(json);
}

/// The starting tiles of the tests' games, so that the words they spell
/// do not depend on chance.
const testStarters = ['A', 'E', 'I', 'O', 'R', 'S', 'T', 'N'];

/// A new game with [testStarters]. Without [items] there are no drafts.
GameEngine newEngine(
    {int seed = 42,
    Tuning? tuning,
    List<ItemDef>? items,
    List<String> names = const ['Ann', 'Bob'],
    int? startingPlayer}) {
  final state = GameEngine.newGame(
    tuning: tuning ?? loadTuning(),
    seed: seed,
    names: names,
    startingPlayer: startingPlayer,
    starters: testStarters,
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
