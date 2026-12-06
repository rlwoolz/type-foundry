import 'player_state.dart';
import 'pool.dart';
import 'rng.dart';
import 'scoring.dart';
import 'tuning.dart';

/// Where the game is.
///
/// A round: handoff → shop → spell (first player), handoff → shop → spell
/// (second player), showdown, then a draft on draft rounds, then the next
/// round's handoff. `active` says whose handoff/shop/spell it is.
enum Phase { handoff, shop, spell, showdown, draft, gameOver }

/// Where a player's coins from one showdown came from.
class Income {
  const Income({
    required this.perRound,
    this.interest = 0,
    this.forLosing = 0,
    this.fromItems = 0,
  });

  /// The round's stipend.
  final int perRound;

  /// For the coins kept (1 per interest step, capped).
  final int interest;

  /// The round's loser bonus.
  final int forLosing;

  /// From items played (Gilded, Full Stop, ...).
  final int fromItems;

  int get total => perRound + interest + forLosing + fromItems;

  Map<String, dynamic> toJson() => {
        'perRound': perRound,
        'interest': interest,
        'forLosing': forLosing,
        'fromItems': fromItems,
      };

  factory Income.fromJson(Map<String, dynamic> j) => Income(
        perRound: j['perRound'] as int,
        interest: (j['interest'] ?? 0) as int,
        forLosing: (j['forLosing'] ?? 0) as int,
        fromItems: (j['fromItems'] ?? 0) as int,
      );
}

/// The outcome of one round's showdown.
class RoundResult {
  RoundResult({
    required this.round,
    required this.order,
    required this.scores,
    required this.loser,
    required this.damage,
    required this.hpBefore,
    required this.hpAfter,
    required this.income,
    this.incomeParts,
  });

  final int round;

  /// Player indexes in the order they played this round.
  final List<int> order;

  /// Score breakdown per player index (0 and 1).
  final List<ScoreBreakdown> scores;

  /// Player index that took damage, or null for a tie.
  final int? loser;
  final int damage;
  final List<int> hpBefore;
  final List<int> hpAfter;

  /// Coins each player received at this showdown.
  final List<int> income;

  /// Where each player's [income] came from (null in older saves).
  final List<Income>? incomeParts;

  bool get isTie => loser == null;
  int? get winner => loser == null ? null : 1 - loser!;

  Map<String, dynamic> toJson() => {
        'round': round,
        'order': order,
        'scores': scores.map((s) => s.toJson()).toList(),
        'loser': loser,
        'damage': damage,
        'hpBefore': hpBefore,
        'hpAfter': hpAfter,
        'income': income,
        if (incomeParts != null)
          'incomeParts': [for (final i in incomeParts!) i.toJson()],
      };

  factory RoundResult.fromJson(Map<String, dynamic> j) => RoundResult(
        round: j['round'] as int,
        order: List<int>.from(j['order'] as List),
        scores: (j['scores'] as List)
            .map((e) =>
                ScoreBreakdown.fromJson(Map<String, dynamic>.from(e as Map)))
            .toList(),
        loser: j['loser'] as int?,
        damage: j['damage'] as int,
        hpBefore: List<int>.from(j['hpBefore'] as List),
        hpAfter: List<int>.from(j['hpAfter'] as List),
        income: List<int>.from(j['income'] as List),
        incomeParts: j['incomeParts'] == null
            ? null
            : [
                for (final e in j['incomeParts'] as List)
                  Income.fromJson(Map<String, dynamic>.from(e as Map)),
              ],
      );
}

/// Why a player picks first in a draft.
enum DraftReason { lowerHp, lostLastRound, coinToss }

/// An item draft between rounds: items face up, players pick one each in
/// [order].
class Draft {
  Draft({
    required this.offers,
    required this.order,
    required this.reason,
    List<String>? taken,
  }) : taken = taken ?? [];

  /// Item ids put face up, all different.
  final List<String> offers;

  /// Player indexes in pick order.
  final List<int> order;
  final DraftReason reason;

  /// Item ids taken so far, in pick order.
  final List<String> taken;

  /// Offers nobody has taken yet.
  List<String> get remaining => [
        for (final id in offers)
          if (!taken.contains(id)) id,
      ];

  bool get isDone => taken.length >= order.length || remaining.isEmpty;

  /// Player index picking now.
  int get picker => order[taken.length];

  Map<String, dynamic> toJson() => {
        'offers': offers,
        'order': order,
        'reason': reason.name,
        'taken': taken,
      };

  factory Draft.fromJson(Map<String, dynamic> j) => Draft(
        offers: List<String>.from(j['offers'] as List),
        order: List<int>.from(j['order'] as List),
        reason: DraftReason.values.byName(j['reason'] as String),
        taken: List<String>.from(j['taken'] as List),
      );
}

/// The complete, saveable state of one game.
class GameState {
  GameState({
    required this.tuning,
    required this.rng,
    required this.round,
    required this.startingPlayer,
    required this.phase,
    required this.active,
    required this.players,
    required this.nextTileId,
    this.attachCount = 0,
    required this.pool,
    List<RoundResult>? history,
    this.winner,
    this.draft,
  }) : history = history ?? [];

  /// Bump when the save format changes incompatibly; old saves are dropped.
  static const saveVersion = 2;

  /// Shared supply of shop tiles.
  final Pool pool;

  /// The tuning this game was started with (saved with it, so a resumed game
  /// keeps its rules even if tuning.json changes).
  final Tuning tuning;
  final Rng rng;

  /// 1-based.
  int round;

  /// Who played first in round 1. First player alternates each round.
  final int startingPlayer;
  Phase phase;
  int active;
  final List<PlayerState> players;
  int nextTileId;

  /// Items attached so far in this game, by both players: each attach is
  /// stamped with it (see [Tile.itemTimes]), so forging knows which item
  /// was attached last.
  int attachCount;
  final List<RoundResult> history;

  /// Set when the game ends.
  int? winner;

  /// The draft in progress (phase draft), else null.
  Draft? draft;

  int get firstPlayerThisRound => (startingPlayer + round - 1) % 2;
  int get secondPlayerThisRound => 1 - firstPlayerThisRound;
  PlayerState get activePlayer => players[active];
  RoundResult? get lastResult => history.isEmpty ? null : history.last;

  Map<String, dynamic> toJson() => {
        'saveVersion': saveVersion,
        'tuning': tuning.toJson(),
        'rngState': rng.state,
        'round': round,
        'startingPlayer': startingPlayer,
        'phase': phase.name,
        'active': active,
        'players': players.map((p) => p.toJson()).toList(),
        'nextTileId': nextTileId,
        'attachCount': attachCount,
        'pool': pool.toJson(),
        'history': history.map((r) => r.toJson()).toList(),
        'winner': winner,
        'draft': draft?.toJson(),
      };

  /// Throws [FormatException] for a save from an incompatible version.
  factory GameState.fromJson(Map<String, dynamic> j) {
    if (j['saveVersion'] != saveVersion) {
      throw const FormatException('Saved game is from another version');
    }
    return GameState(
      tuning: Tuning.fromJson(Map<String, dynamic>.from(j['tuning'] as Map)),
      rng: Rng(j['rngState'] as int),
      round: j['round'] as int,
      startingPlayer: j['startingPlayer'] as int,
      phase: Phase.values.byName(j['phase'] as String),
      active: j['active'] as int,
      players: (j['players'] as List)
          .map((e) => PlayerState.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      nextTileId: j['nextTileId'] as int,
      attachCount: j['attachCount'] as int? ?? 0,
      pool: Pool.fromJson(Map<String, dynamic>.from(j['pool'] as Map)),
      history: (j['history'] as List)
          .map((e) => RoundResult.fromJson(Map<String, dynamic>.from(e as Map)))
          .toList(),
      winner: j['winner'] as int?,
      draft: j['draft'] == null
          ? null
          : Draft.fromJson(Map<String, dynamic>.from(j['draft'] as Map)),
    );
  }
}
