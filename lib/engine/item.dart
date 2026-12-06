/// Item definitions, loaded from `assets/config/items.json`.
///
/// Each item names one [EffectKind] (implemented in code) plus its numbers in
/// `params`. A new item that reuses an existing kind needs only JSON. A new
/// kind needs a new enum value here and its handling in the engine.
library;

import 'tile.dart';

enum EffectKind {
  /// Tile × params.factor.
  tileMultiplier,

  /// 1-in-params.oneIn chance of tile × params.factor (rolled at showdown).
  chanceTileMultiplier,

  /// Tiles on either side get +params.amount.
  neighbourFlat,

  /// The tile to its right (the next letter in the word) × params.factor.
  nextTileMultiplier,

  /// Word gets +params.amount per letter beyond params.beyond.
  perLetterBeyond,

  /// If at params.position ("first"/"last"): word × params.factor.
  positionWordMultiplier,

  /// If at params.position ("first"/"last"): +params.coins at showdown.
  positionCoins,

  /// +params.coins at showdown when played.
  coinsWhenPlayed,

  /// params.count free rerolls in the next shop when played.
  freeRerollsNextShop,

  /// May be played as any of params.letters.
  wildLetter,

  /// If unused, stays in hand for the next turn.
  keepIfUnused,

  /// When played: next turn may discard params.count and draw that many.
  cycleNextTurn,

  /// When played: next turn draw params.count extra (capped by tuning).
  extraDrawNextTurn,

  /// If the word has this tile's letter at least twice: tile × params.factor.
  pairTileMultiplier,

  /// If the word has this tile's letter at least twice: tile +params.amount.
  pairFlat,

  /// If the word has this tile's letter at least twice: word × params.factor.
  pairWordMultiplier,

  /// If the letters on both sides are vowels ([Tuning.vowels]): tile ×
  /// params.factor.
  betweenVowelsMultiplier,

  /// If the word has at most params.maxLength letters: word × params.factor.
  shortWordMultiplier,

  /// The tile is worth as much as the more valuable of its neighbours (by
  /// their value before items), if that is more than its own.
  copyBestNeighbour,

  /// The tile gets + the value of the more valuable of its neighbours (by
  /// their value before items).
  addBestNeighbour,

  /// The tile gets + the values of the tiles on both sides of it (their
  /// values before items).
  addNeighbours,

  /// Word gets +params.amount per starting tile in it.
  perStarter,

  /// Word gets +params.amount per vowel in it ([Tuning.vowels]).
  perVowel,

  /// Word gets +params.amount per consonant in it.
  perConsonant,

  /// When played, the tile goes back on top of the bag instead of the
  /// discard, so it is drawn again next turn.
  returnWhenPlayed,
}

/// Where an effect acts in `scoreWord`'s order: adds on a tile, multiplies
/// a tile, adds on the word, multiplies the word.
enum ScoreLevel { tileAdd, tileMultiply, wordAdd, wordMultiply }

extension EffectScoreLevel on EffectKind {
  /// Null for effects that do not change a score, and for
  /// [EffectKind.copyBestNeighbour], which sets a tile's starting value.
  ScoreLevel? get scoreLevel => switch (this) {
        EffectKind.neighbourFlat ||
        EffectKind.pairFlat ||
        EffectKind.addBestNeighbour ||
        EffectKind.addNeighbours =>
          ScoreLevel.tileAdd,
        EffectKind.tileMultiplier ||
        EffectKind.chanceTileMultiplier ||
        EffectKind.nextTileMultiplier ||
        EffectKind.pairTileMultiplier ||
        EffectKind.betweenVowelsMultiplier =>
          ScoreLevel.tileMultiply,
        EffectKind.perLetterBeyond ||
        EffectKind.perVowel ||
        EffectKind.perConsonant ||
        EffectKind.perStarter =>
          ScoreLevel.wordAdd,
        EffectKind.positionWordMultiplier ||
        EffectKind.pairWordMultiplier ||
        EffectKind.shortWordMultiplier =>
          ScoreLevel.wordMultiply,
        _ => null,
      };

  /// True for effects that add a fixed number of points (params.amount), to
  /// a tile or to the word: the ones `Tuning.flatItemsScaleWithStar` scales.
  /// Not Ligature ([EffectKind.addNeighbours], and the older
  /// [EffectKind.addBestNeighbour]), which adds other tiles' numbers, and
  /// those numbers already grow with their stars.
  bool get addsPoints =>
      this != EffectKind.addBestNeighbour &&
      this != EffectKind.addNeighbours &&
      (scoreLevel == ScoreLevel.tileAdd || scoreLevel == ScoreLevel.wordAdd);
}

class ItemDef {
  const ItemDef({
    required this.id,
    required this.effect,
    required this.params,
    required this.enabled,
  });

  final String id;
  final EffectKind effect;
  final Map<String, dynamic> params;
  final bool enabled;

  num number(String key) => params[key] as num;
  String text(String key) => params[key] as String;

  /// For position effects: true if position [i] of a word of [length]
  /// letters is this item's `position` ("first" or "last").
  bool atPosition(int i, int length) => switch (params['position']) {
        'first' => i == 0,
        'last' => i == length - 1,
        _ => false,
      };

  factory ItemDef.fromJson(Map<String, dynamic> j) {
    final effectName = j['effect'] as String;
    final effect = EffectKind.values.firstWhere(
      (e) => e.name == effectName,
      orElse: () =>
          throw FormatException('items.json: unknown effect "$effectName"'),
    );
    return ItemDef(
      id: j['id'] as String,
      effect: effect,
      params: Map<String, dynamic>.from((j['params'] ?? const {}) as Map),
      enabled: (j['enabled'] ?? true) as bool,
    );
  }

  Map<String, dynamic> toJson() =>
      {'id': id, 'effect': effect.name, 'params': params, 'enabled': enabled};
}

/// Parses the items.json list, keeping only enabled items.
List<ItemDef> parseItems(List<dynamic> json) => json
    .map((e) => ItemDef.fromJson(Map<String, dynamic>.from(e as Map)))
    .where((i) => i.enabled)
    .toList();

/// Item definitions by id.
Map<String, ItemDef> itemsById(List<ItemDef> items) =>
    {for (final i in items) i.id: i};

/// The definitions of the items attached to a tile, in order. Unknown ids
/// (an item removed from items.json since the game was saved) are skipped.
Iterable<ItemDef> defsOf(List<String> ids, Map<String, ItemDef> book) =>
    ids.map((id) => book[id]).whereType<ItemDef>();

/// What a played word's items do after the showdown (not its score).
class PlayedEffects {
  int coins = 0;
  int freeRerolls = 0;
  int extraDraw = 0;
  int swaps = 0;

  bool get isEmpty =>
      coins == 0 && freeRerolls == 0 && extraDraw == 0 && swaps == 0;
}

/// Coins and next-turn effects from the items on a played word's [tiles].
PlayedEffects playedEffects(List<Tile> tiles, Map<String, ItemDef> book) {
  final e = PlayedEffects();
  for (var i = 0; i < tiles.length; i++) {
    for (final d in defsOf(tiles[i].items, book)) {
      switch (d.effect) {
        case EffectKind.positionCoins:
          if (d.atPosition(i, tiles.length)) e.coins += d.number('coins').toInt();
        case EffectKind.coinsWhenPlayed:
          e.coins += d.number('coins').toInt();
        case EffectKind.freeRerollsNextShop:
          e.freeRerolls += d.number('count').toInt();
        case EffectKind.extraDrawNextTurn:
          e.extraDraw += d.number('count').toInt();
        case EffectKind.cycleNextTurn:
          e.swaps += d.number('count').toInt();
        default:
          break;
      }
    }
  }
  return e;
}
