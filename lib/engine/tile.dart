import 'tuning.dart';

enum TileKind { starter, shop }

/// One letter tile. A tile is always exactly one letter.
///
/// Starters never sell, merge or hold items. Shop tiles have a rarity and a
/// star (0 = first star); their value is rarity base value × star multiplier.
class Tile {
  Tile({
    required this.id,
    required this.letter,
    required this.kind,
    this.rarity = -1,
    this.star = 0,
    List<String>? items,
  }) : items = items ?? [];

  /// Unique within a game.
  final int id;

  /// Upper-case letter.
  final String letter;
  final TileKind kind;

  /// Index into Tuning.rarities; -1 for starters.
  final int rarity;

  /// Index into Tuning.stars.
  final int star;

  /// Item ids attached to this tile, in the order attached.
  final List<String> items;

  bool get isStarter => kind == TileKind.starter;

  int baseValue(Tuning t) => isStarter
      ? t.starterValue
      : t.rarities[rarity].baseValue * t.stars[star].valueMultiplier;

  int itemSlots(Tuning t) => isStarter ? 0 : t.stars[star].itemSlots;

  Tile copy() => Tile(
        id: id,
        letter: letter,
        kind: kind,
        rarity: rarity,
        star: star,
        items: List.of(items),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'letter': letter,
        'kind': kind.name,
        'rarity': rarity,
        'star': star,
        'items': items,
      };

  factory Tile.fromJson(Map<String, dynamic> j) => Tile(
        id: j['id'] as int,
        letter: j['letter'] as String,
        kind: TileKind.values.byName(j['kind'] as String),
        rarity: j['rarity'] as int,
        star: j['star'] as int,
        items: List<String>.from(j['items'] as List),
      );

  @override
  String toString() => '$letter#$id';
}

List<Tile> tilesFromJson(dynamic list) => (list as List)
    .map((e) => Tile.fromJson(Map<String, dynamic>.from(e as Map)))
    .toList();

List<Map<String, dynamic>> tilesToJson(List<Tile> tiles) =>
    tiles.map((t) => t.toJson()).toList();
