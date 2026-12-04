/// Item definitions, loaded from `assets/config/items.json`.
///
/// Each item names one [EffectKind] (implemented in code) plus its numbers in
/// `params`. A new item that reuses an existing kind needs only JSON. A new
/// kind needs a new enum value here and its handling in the engine.
library;

enum EffectKind {
  /// Tile × params.factor.
  tileMultiplier,

  /// 1-in-params.oneIn chance of tile × params.factor (rolled at showdown).
  chanceTileMultiplier,

  /// Tiles on either side get +params.amount.
  neighbourFlat,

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
