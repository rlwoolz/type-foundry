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
    List<int>? itemTimes,
  })  : items = items ?? [],
        itemTimes = itemTimes ?? [];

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

  /// When each of [items] was attached: a count that grows with every
  /// attach in the game (see [GameState.attachCount]), so a higher number
  /// is a later attach. May be shorter than [items] (a tile built by hand
  /// or from an older save): read it with [itemTime].
  final List<int> itemTimes;

  /// When the item at [index] was attached; 0 if that was not recorded.
  int itemTime(int index) => index < itemTimes.length ? itemTimes[index] : 0;

  /// Adds [itemId], attached at [time].
  void attach(String itemId, int time) {
    while (itemTimes.length < items.length) {
      itemTimes.add(0);
    }
    items.add(itemId);
    itemTimes.add(time);
  }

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
        itemTimes: List.of(itemTimes),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'letter': letter,
        'kind': kind.name,
        'rarity': rarity,
        'star': star,
        'items': items,
        'itemTimes': itemTimes,
      };

  factory Tile.fromJson(Map<String, dynamic> j) => Tile(
        id: j['id'] as int,
        letter: j['letter'] as String,
        kind: TileKind.values.byName(j['kind'] as String),
        rarity: j['rarity'] as int,
        star: j['star'] as int,
        items: List<String>.from(j['items'] as List),
        itemTimes: List<int>.from(j['itemTimes'] as List? ?? const []),
      );

  @override
  String toString() => '$letter#$id';
}

List<Tile> tilesFromJson(dynamic list) => (list as List)
    .map((e) => Tile.fromJson(Map<String, dynamic>.from(e as Map)))
    .toList();

List<Map<String, dynamic>> tilesToJson(List<Tile> tiles) =>
    tiles.map((t) => t.toJson()).toList();
