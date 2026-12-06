import 'item.dart';
import 'rng.dart';
import 'tile.dart';
import 'tuning.dart';

/// Kinds of step in a score breakdown, in the order they are applied:
/// adds first, multiplies after, first per tile, then for the whole word.
enum ScoreStepKind {
  /// A flat bonus on one tile from an item (on it or a neighbour).
  tileFlat,

  /// One tile is multiplied by an item.
  tileMultiplier,

  /// A tile's final value is added to the running total.
  tile,

  /// A flat bonus on the whole word from an item.
  wordFlat,

  /// The word-length multiplier is applied.
  lengthMultiplier,

  /// The whole word is multiplied by an item.
  wordMultiplier,

  /// The running total is rounded to the final score.
  total,
}

class ScoreStep {
  const ScoreStep({
    required this.kind,
    required this.amount,
    required this.running,
    this.tileIndex,
    this.itemId,
  });

  final ScoreStepKind kind;

  /// Points added (tile, tileFlat, wordFlat), the factor (multipliers) or
  /// the final score (total).
  final num amount;

  /// Running word total after this step (tile-level item steps leave it
  /// unchanged; the tile step that follows adds the tile's final value).
  final double running;

  /// Position in the word, for tile-level steps.
  final int? tileIndex;

  /// The item that caused this step, if any.
  final String? itemId;

  /// Steps that change the word total; tile-level item steps only explain
  /// how a tile got its value.
  bool get changesTotal =>
      kind != ScoreStepKind.tileFlat && kind != ScoreStepKind.tileMultiplier;

  Map<String, dynamic> toJson() => {
        'kind': kind.name,
        'amount': amount,
        'running': running,
        'tileIndex': tileIndex,
        'itemId': itemId,
      };

  factory ScoreStep.fromJson(Map<String, dynamic> j) => ScoreStep(
        kind: ScoreStepKind.values.byName(j['kind'] as String),
        amount: j['amount'] as num,
        running: (j['running'] as num).toDouble(),
        tileIndex: j['tileIndex'] as int?,
        itemId: j['itemId'] as String?,
      );
}

/// Everything needed to show, animate and test how a word scored.
class ScoreBreakdown {
  const ScoreBreakdown({
    required this.word,
    required this.tiles,
    required this.tileValues,
    required this.steps,
    required this.total,
  });

  /// A passed turn: no word, score 0.
  static const ScoreBreakdown passed = ScoreBreakdown(
      word: '', tiles: [], tileValues: [], steps: [], total: 0);

  /// The word as played (a Chameleon tile shows the letter it was played as).
  final String word;

  /// Snapshot of the tiles played, in word order.
  final List<Tile> tiles;

  /// Each tile's value after its own bonuses and multipliers.
  final List<num> tileValues;
  final List<ScoreStep> steps;
  final int total;

  bool get isPass => tiles.isEmpty;

  Map<String, dynamic> toJson() => {
        'word': word,
        'tiles': tilesToJson(tiles),
        'tileValues': tileValues,
        'steps': steps.map((s) => s.toJson()).toList(),
        'total': total,
      };

  factory ScoreBreakdown.fromJson(Map<String, dynamic> j) => ScoreBreakdown(
        word: j['word'] as String,
        tiles: tilesFromJson(j['tiles']),
        tileValues: List<num>.from(j['tileValues'] as List),
        steps: (j['steps'] as List)
            .map((e) => ScoreStep.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        total: j['total'] as int,
      );
}

/// Scores [tiles] spelling [word], with the effects of their [items].
///
/// 1. Each tile: (value + flat bonuses on it) × its own multipliers. A flat
///    bonus counts times the star multiplier of the tile its item is on
///    (see [flatAmount]).
/// 2. Word: (sum of tiles + flat word bonuses) × word multipliers.
/// 3. Round to the nearest integer.
///
/// Chance effects (Lucky) are rolled with [rng]; without one (a preview
/// while spelling) they never fire.
ScoreBreakdown scoreWord(
  List<Tile> tiles,
  String word,
  Tuning t, {
  Map<String, ItemDef> items = const {},
  Rng? rng,
}) {
  if (tiles.isEmpty) return ScoreBreakdown.passed;

  final n = tiles.length;
  final defs = [for (final x in tiles) defsOf(x.items, items).toList()];
  final steps = <ScoreStep>[];
  final tileValues = <num>[];
  var running = 0.0;

  // The letters as played (a Chameleon tile counts as its chosen letter).
  final played = word.length == n
      ? word.toUpperCase()
      : tiles.map((x) => x.letter).join().toUpperCase();
  final vowelCount = played.split('').where(t.isVowel).length;
  bool paired(int i) =>
      played.split('').where((c) => c == played[i]).length >= 2;
  bool betweenVowels(int i) =>
      i > 0 && i < n - 1 && t.isVowel(played[i - 1]) && t.isVowel(played[i + 1]);

  // 1. Tiles.
  for (var i = 0; i < n; i++) {
    num value = tiles[i].baseValue(t);
    // The old Mirror: as much as the more valuable neighbour, by value
    // before items.
    for (final d in defs[i]) {
      if (d.effect != EffectKind.copyBestNeighbour) continue;
      var best = value;
      for (final j in [i - 1, i + 1]) {
        if (j >= 0 && j < n && tiles[j].baseValue(t) > best) {
          best = tiles[j].baseValue(t);
        }
      }
      if (best <= value) continue;
      steps.add(ScoreStep(
          kind: ScoreStepKind.tileFlat,
          amount: best - value,
          running: running,
          tileIndex: i,
          itemId: d.id));
      value = best;
    }
    // Ligature: plus both neighbours' values before items (the older form:
    // plus the more valuable neighbour's).
    for (final d in defs[i]) {
      final both = d.effect == EffectKind.addNeighbours;
      if (!both && d.effect != EffectKind.addBestNeighbour) continue;
      num top = 0;
      for (final j in [i - 1, i + 1]) {
        if (j < 0 || j >= n) continue;
        final beside = tiles[j].baseValue(t);
        if (both) {
          top += beside;
        } else if (beside > top) {
          top = beside;
        }
      }
      if (top <= 0) continue;
      value += top;
      steps.add(ScoreStep(
          kind: ScoreStepKind.tileFlat,
          amount: top,
          running: running,
          tileIndex: i,
          itemId: d.id));
    }
    // Flat bonuses on the tile itself.
    for (final d in defs[i]) {
      if (d.effect != EffectKind.pairFlat || !paired(i)) continue;
      final amount = flatAmount(d, tiles[i], t);
      value += amount;
      steps.add(ScoreStep(
          kind: ScoreStepKind.tileFlat,
          amount: amount,
          running: running,
          tileIndex: i,
          itemId: d.id));
    }
    // Flat bonuses from the neighbours' items.
    for (final j in [i - 1, i + 1]) {
      if (j < 0 || j >= n) continue;
      for (final d in defs[j]) {
        if (d.effect != EffectKind.neighbourFlat) continue;
        final amount = flatAmount(d, tiles[j], t);
        value += amount;
        steps.add(ScoreStep(
            kind: ScoreStepKind.tileFlat,
            amount: amount,
            running: running,
            tileIndex: i,
            itemId: d.id));
      }
    }
    // Then the tile's own multipliers, then any from the tile to its left.
    final multipliers = [
      for (final d in defs[i])
        if (switch (d.effect) {
          EffectKind.tileMultiplier => true,
          EffectKind.chanceTileMultiplier =>
            rng != null && rng.oneIn(d.number('oneIn').toInt()),
          EffectKind.pairTileMultiplier => paired(i),
          EffectKind.betweenVowelsMultiplier => betweenVowels(i),
          _ => false,
        })
          d,
      if (i > 0)
        for (final d in defs[i - 1])
          if (d.effect == EffectKind.nextTileMultiplier) d,
    ];
    for (final d in multipliers) {
      final factor = d.number('factor');
      value *= factor;
      steps.add(ScoreStep(
          kind: ScoreStepKind.tileMultiplier,
          amount: factor,
          running: running,
          tileIndex: i,
          itemId: d.id));
    }
    tileValues.add(value);
    running += value;
    steps.add(ScoreStep(
        kind: ScoreStepKind.tile, amount: value, running: running, tileIndex: i));
  }

  // 2. Word: flat bonuses, then multipliers.
  for (var i = 0; i < n; i++) {
    for (final d in defs[i]) {
      final count = switch (d.effect) {
        EffectKind.perLetterBeyond => n - d.number('beyond'),
        EffectKind.perVowel => vowelCount,
        EffectKind.perConsonant => n - vowelCount,
        EffectKind.perStarter => tiles.where((x) => x.isStarter).length,
        _ => 0,
      };
      if (count <= 0) continue;
      final bonus = count * flatAmount(d, tiles[i], t);
      running += bonus;
      steps.add(ScoreStep(
          kind: ScoreStepKind.wordFlat,
          amount: bonus,
          running: running,
          tileIndex: i,
          itemId: d.id));
    }
  }

  final lengthMult = t.lengthMultiplierFor(n);
  if (lengthMult != 1.0) {
    running *= lengthMult;
    steps.add(ScoreStep(
        kind: ScoreStepKind.lengthMultiplier, amount: lengthMult, running: running));
  }

  for (var i = 0; i < n; i++) {
    for (final d in defs[i]) {
      final applies = switch (d.effect) {
        EffectKind.positionWordMultiplier => d.atPosition(i, n),
        EffectKind.pairWordMultiplier => paired(i),
        EffectKind.shortWordMultiplier => n <= d.number('maxLength'),
        _ => false,
      };
      if (!applies) continue;
      final factor = d.number('factor');
      running *= factor;
      steps.add(ScoreStep(
          kind: ScoreStepKind.wordMultiplier,
          amount: factor,
          running: running,
          tileIndex: i,
          itemId: d.id));
    }
  }

  // 3. Round.
  final total = running.round();
  steps.add(ScoreStep(
      kind: ScoreStepKind.total, amount: total, running: total.toDouble()));

  return ScoreBreakdown(
    word: word,
    tiles: [for (final tile in tiles) tile.copy()],
    tileValues: tileValues,
    steps: steps,
    total: total,
  );
}

/// The points item [d] adds (its `amount`) when it is on tile [host]: with
/// [Tuning.flatItemsScaleWithStar], times the value multiplier of the
/// host's star, as the host's own points are.
num flatAmount(ItemDef d, Tile host, Tuning t) =>
    d.number('amount') *
    (t.flatItemsScaleWithStar ? t.stars[host.star].valueMultiplier : 1);

/// True if any of [tiles] has an item that is rolled at the showdown, so a
/// preview score may turn out higher.
bool hasChanceItems(List<Tile> tiles, Map<String, ItemDef> items) => tiles.any(
    (x) => defsOf(x.items, items)
        .any((d) => d.effect == EffectKind.chanceTileMultiplier));
