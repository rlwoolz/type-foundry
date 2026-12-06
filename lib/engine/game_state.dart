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
    required this.losses,
    required this.bonuses,
    required this.hpBefore,
    required this.hpAfter,
    required this.income,
    this.incomeParts,
  });

  final int round;

  /// Player indexes in the order they played this round.
  final List<int> order;

  /// Score breakdown per player index.
  final List<ScoreBreakdown> scores;

  /// HP each player lost this round, per player index: 0 for the best word
  /// (and for everyone when all scores are equal).
  final List<int> losses;

  /// The part of each player's [losses] that is a margin bonus.
  final List<int> bonuses;
  final List<int> hpBefore;
  final List<int> hpAfter;

  /// Coins each player received at this showdown.
  final List<int> income;

  /// Where each player's [income] came from (null in older saves).
  final List<Income>? incomeParts;

  /// The highest score of the round.
  int get bestScore =>
      scores.fold(0, (best, s) => s.total > best ? s.total : best);

  /// Player indexes with the best word (everyone, when all scores are
  /// equal).
  List<int> get best => [
        for (var i = 0; i < scores.length; i++)
          if (scores[i].total == bestScore) i,
      ];

  /// Player indexes that lost HP.
  List<int> get losers => [
        for (var i = 0; i < losses.length; i++)
          if (losses[i] > 0) i,
      ];

  /// Nobody lost HP: every score was the same.
  bool get isTie => losers.isEmpty;

  /// The one player who lost HP, or null when nobody or more than one did
  /// (in a two-player game: the loser, or null for a tie).
  int? get loser => losers.length == 1 ? losers.single : null;

  /// The one player with the best word when somebody lost HP, else null.
  int? get winner => !isTie && best.length == 1 ? best.single : null;

  /// HP the one [loser] lost (0 without one).
  int get damage => loser == null ? 0 : losses[loser!];

  Map<String, dynamic> toJson() => {
        'round': round,
        'order': order,
        'scores': scores.map((s) => s.toJson()).toList(),
        'losses': losses,
        'bonuses': bonuses,
        'hpBefore': hpBefore,
        'hpAfter': hpAfter,
        'income': income,
        if (incomeParts != null)
          'incomeParts': [for (final i in incomeParts!) i.toJson()],
      };

  /// A save from before games of three players has one `loser` and its
  /// `damage`; [baseDamage] (the round's damage without a margin bonus)
  /// splits that into [losses] and [bonuses].
  factory RoundResult.fromJson(Map<String, dynamic> j,
      {int Function(int round)? baseDamage}) {
    final round = j['round'] as int;
    final scores = (j['scores'] as List)
        .map((e) => ScoreBreakdown.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList();
    final List<int> losses, bonuses;
    if (j['losses'] != null) {
      losses = List<int>.from(j['losses'] as List);
      bonuses = List<int>.from(j['bonuses'] as List);
    } else {
      final loser = j['loser'] as int?;
      final damage = (j['damage'] ?? 0) as int;
      final base = baseDamage?.call(round) ?? damage;
      losses = [
        for (var i = 0; i < scores.length; i++) i == loser ? damage : 0,
      ];
      bonuses = [
        for (var i = 0; i < scores.length; i++)
          i == loser && damage > base ? damage - base : 0,
      ];
    }
    return RoundResult(
        round: round,
        order: List<int>.from(j['order'] as List),
        scores: scores,
        losses: losses,
        bonuses: bonuses,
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
    List<int>? winners,
    this.draft,
  })  : history = history ?? [],
        winners = winners ?? [];

  /// Bump when the save format changes; saves older than
  /// [oldestSaveVersion] are dropped.
  static const saveVersion = 3;

  /// The oldest save this version still reads: 2, from before games of
  /// three players (one loser a round, one winner).
  static const oldestSaveVersion = 2;

  /// Shared supply of shop tiles.
  final Pool pool;

  /// The tuning this game was started with (saved with it, so a resumed game
  /// keeps its rules even if tuning.json changes).
  final Tuning tuning;
  final Rng rng;

  /// 1-based.
  int round;

  /// Who played first in round 1. The first player moves on by one seat
  /// each round (see [orderThisRound]).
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

  /// Set when the game ends: the player with the most HP left, or the
  /// players who share the most.
  List<int> winners;

  /// The game has ended.
  bool get isOver => winners.isNotEmpty;

  /// The one winner; null while the game goes on and for a shared win.
  int? get winner => winners.length == 1 ? winners.single : null;

  /// HP every player started this game with.
  int get startingHp => tuning.startingHpFor(players.length);

  /// The draft in progress (phase draft), else null.
  Draft? draft;

  /// Player indexes in the order they play this round: the first player
  /// moves on by one seat each round, the others follow in seat order.
  List<int> get orderThisRound => [
        for (var i = 0; i < players.length; i++)
          (startingPlayer + round - 1 + i) % players.length,
      ];
  int get firstPlayerThisRound => orderThisRound.first;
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
        'winners': winners,
        'draft': draft?.toJson(),
      };

  /// Throws [FormatException] for a save from an incompatible version.
  factory GameState.fromJson(Map<String, dynamic> j) {
    final version = j['saveVersion'];
    if (version is! int ||
        version < oldestSaveVersion ||
        version > saveVersion) {
      throw const FormatException('Saved game is from another version');
    }
    final tuning =
        Tuning.fromJson(Map<String, dynamic>.from(j['tuning'] as Map));
    return GameState(
      tuning: tuning,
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
          .map((e) => RoundResult.fromJson(Map<String, dynamic>.from(e as Map),
              baseDamage: tuning.damageForRound))
          .toList(),
      winners: j['winners'] != null
          ? List<int>.from(j['winners'] as List)
          : [?(j['winner'] as int?)],
      draft: j['draft'] == null
          ? null
          : Draft.fromJson(Map<String, dynamic>.from(j['draft'] as Map)),
    );
  }
}
