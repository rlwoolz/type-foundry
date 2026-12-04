import 'tile.dart';
import 'tuning.dart';

/// Kinds of step in a score breakdown, in the order they are applied:
/// adds first, multiplies after, first per tile, then for the whole word.
/// Item steps (flat bonuses, multipliers) will be added with items.
enum ScoreStepKind {
  /// A tile's final value is added to the running total.
  tile,

  /// The word-length multiplier is applied.
  lengthMultiplier,

  /// The running total is rounded to the final score.
  total,
}

class ScoreStep {
  const ScoreStep({
    required this.kind,
    required this.amount,
    required this.running,
    this.tileIndex,
  });

  final ScoreStepKind kind;

  /// Points added (tile) or the multiplier (lengthMultiplier) or the final
  /// score (total).
  final num amount;

  /// Running total after this step.
  final double running;

  /// Position in the word, for tile steps.
  final int? tileIndex;

  Map<String, dynamic> toJson() => {
        'kind': kind.name,
        'amount': amount,
        'running': running,
        'tileIndex': tileIndex,
      };

  factory ScoreStep.fromJson(Map<String, dynamic> j) => ScoreStep(
        kind: ScoreStepKind.values.byName(j['kind'] as String),
        amount: j['amount'] as num,
        running: (j['running'] as num).toDouble(),
        tileIndex: j['tileIndex'] as int?,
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

/// Scores [tiles] spelling [word].
///
/// 1. Each tile: (value + flat bonuses on it) × its own multipliers.
/// 2. Word: (sum of tiles + flat word bonuses) × word multipliers.
/// 3. Round to the nearest integer.
ScoreBreakdown scoreWord(List<Tile> tiles, String word, Tuning t) {
  if (tiles.isEmpty) return ScoreBreakdown.passed;

  final steps = <ScoreStep>[];
  final tileValues = <num>[];
  var running = 0.0;

  for (var i = 0; i < tiles.length; i++) {
    final value = tiles[i].baseValue(t);
    tileValues.add(value);
    running += value;
    steps.add(ScoreStep(
        kind: ScoreStepKind.tile, amount: value, running: running, tileIndex: i));
  }

  final lengthMult = t.lengthMultiplierFor(tiles.length);
  if (lengthMult != 1.0) {
    running *= lengthMult;
    steps.add(ScoreStep(
        kind: ScoreStepKind.lengthMultiplier, amount: lengthMult, running: running));
  }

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
