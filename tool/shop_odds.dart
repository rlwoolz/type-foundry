// Shop-odds simulator: how often do players make Silvers and Golds?
//
// Bots play only the shop and pass every word, so this measures the shop,
// pool and economy on their own. The round's loser coin goes to a random
// player each round, as it would between evenly matched spellers.
//
// Run from the project folder:
//
//   dart run tool/shop_odds.dart [--games 2000] [--rounds 13] [--seed 1]
//       [--tuning assets/config/tuning.json] [--set key=value ...]
//
// --set takes a dotted path into tuning.json and a JSON value, for example
//   --set rerollCost=3
//   --set rarities.0.poolCopies=10
//   --set "stipendByRound=[4,4,4,5,5,5,6,6,6,7]"
//
// A command-line report, so printing is the point.
// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';

import 'package:type_foundry/engine/dictionary.dart';
import 'package:type_foundry/engine/game_engine.dart';
import 'package:type_foundry/engine/game_state.dart';
import 'package:type_foundry/engine/player_state.dart';
import 'package:type_foundry/engine/rng.dart';
import 'package:type_foundry/engine/tuning.dart';

/// How a bot spends its coins.
class Policy {
  const Policy(this.name, this.describe,
      {required this.reserve,
      required this.newPerTurn,
      required this.maxRerolls,
      this.focus = false,
      this.goForGoldAt});

  final String name;
  final String describe;

  /// Once it owns this many first-star copies' worth of one letter, it
  /// behaves like a chaser for that letter (all coins, unlimited rerolls).
  final int Function(Tuning t)? goForGoldAt;

  /// Chases a single letter (its most-owned one) instead of every letter it
  /// owns, and buys new letters only until it has one to chase.
  final bool focus;

  /// Coins kept back for interest (ignored to complete a match 3).
  final int Function(Tuning t) reserve;

  /// Letters it does not own yet that it buys per turn.
  final int newPerTurn;

  /// Rerolls per turn at most.
  final int maxRerolls;
}

final policies = [
  Policy('saver', 'keeps max interest, 1 reroll a turn',
      reserve: (t) => t.interestStep * t.interestCap,
      newPerTurn: 1,
      maxRerolls: 1),
  Policy('balanced', 'keeps 1 interest step, 2 rerolls a turn',
      reserve: (t) => t.interestStep,
      newPerTurn: 1,
      maxRerolls: 2),
  Policy('roller', 'spends everything, rerolls until broke',
      reserve: (t) => 0,
      newPerTurn: 1,
      maxRerolls: 1 << 20),
  Policy('opportunist', 'balanced, all in once it has a Silver + 1 more',
      reserve: (t) => t.interestStep,
      newPerTurn: 1,
      maxRerolls: 2,
      goForGoldAt: (t) => t.copiesInStar(1) + 1),
  Policy('chaser', 'picks one letter, spends everything chasing it',
      reserve: (t) => 0,
      newPerTurn: 1,
      maxRerolls: 1 << 20,
      focus: true),
];

class PlayerStats {
  int silvers = 0;
  int golds = 0;
  int? firstSilverRound;
  int bought = 0;
  int rerolls = 0;
  int coinsAtEnd = 0;
}

class GameStats {
  GameStats(this.players);
  final List<PlayerStats> players;
}

void main(List<String> args) {
  var games = 2000, rounds = 13, seed = 1;
  var tuningPath = 'assets/config/tuning.json';
  final sets = <String>[];
  for (var i = 0; i < args.length; i++) {
    final a = args[i];
    String next() => args[++i];
    switch (a) {
      case '--games':
        games = int.parse(next());
      case '--rounds':
        rounds = int.parse(next());
      case '--seed':
        seed = int.parse(next());
      case '--tuning':
        tuningPath = next();
      case '--set':
        sets.add(next());
      default:
        stderr.writeln('Unknown argument: $a');
        exit(64);
    }
  }

  final json = Map<String, dynamic>.from(
      jsonDecode(File(tuningPath).readAsStringSync()) as Map);
  for (final s in sets) {
    applySet(json, s);
  }
  final t = Tuning.fromJson(json);

  print('Shop odds: $games games x $rounds rounds per matchup'
      '${sets.isEmpty ? '' : '  (${sets.join('  ')})'}');
  print('Targets: 3-5 Silvers per player per game; about 1 Gold per game.');
  print('');
  for (final p in policies) {
    print('  ${p.name.padRight(9)} ${p.describe}');
  }
  print('');
  print('${'matchup'.padRight(26)}'
      '${'silvers/pl'.padLeft(11)}'
      '${'0 | 1-2 | 3-5 | 6+'.padLeft(24)}'
      '${'golds/game'.padLeft(11)}'
      '${'games w/ gold'.padLeft(14)}'
      '${'1st silver'.padLeft(11)}'
      '${'bought/pl'.padLeft(10)}'
      '${'rerolls/pl'.padLeft(11)}');

  final matchups = <(String, Policy? , Policy?)>[
    for (final p in policies) ('${p.name} v ${p.name}', p, p),
    ('mixed (random)', null, null),
  ];
  for (final (label, a, b) in matchups) {
    final pick = Rng(seed * 7919 + 13);
    final results = <GameStats>[];
    for (var g = 0; g < games; g++) {
      final pa = a ?? policies[pick.nextInt(policies.length)];
      final pb = b ?? policies[pick.nextInt(policies.length)];
      results.add(playGame(t, seed * 1000003 + g, rounds, [pa, pb]));
    }
    printRow(label, results);
  }
}

void printRow(String label, List<GameStats> results) {
  final players = [for (final g in results) ...g.players];
  double mean(Iterable<num> xs) =>
      xs.isEmpty ? 0 : xs.fold<num>(0, (a, b) => a + b) / xs.length;
  String pct(bool Function(PlayerStats) f) =>
      '${(100 * players.where(f).length / players.length).round()}%';

  final silvers = mean(players.map((p) => p.silvers));
  final buckets = [
    pct((p) => p.silvers == 0),
    pct((p) => p.silvers >= 1 && p.silvers <= 2),
    pct((p) => p.silvers >= 3 && p.silvers <= 5),
    pct((p) => p.silvers >= 6),
  ].join(' | ');
  final golds = mean(results.map((g) => g.players.fold(0, (a, p) => a + p.golds)));
  final withGold = (100 *
          results.where((g) => g.players.any((p) => p.golds > 0)).length /
          results.length)
      .round();
  final firsts = [
    for (final p in players)
      if (p.firstSilverRound != null) p.firstSilverRound!
  ]..sort();
  final median = firsts.isEmpty ? '-' : 'round ${firsts[firsts.length ~/ 2]}';

  print('${label.padRight(26)}'
      '${silvers.toStringAsFixed(1).padLeft(11)}'
      '${buckets.padLeft(24)}'
      '${golds.toStringAsFixed(2).padLeft(11)}'
      '${'$withGold%'.padLeft(14)}'
      '${median.padLeft(11)}'
      '${mean(players.map((p) => p.bought)).toStringAsFixed(1).padLeft(10)}'
      '${mean(players.map((p) => p.rerolls)).toStringAsFixed(1).padLeft(11)}');
}

GameStats playGame(Tuning t, int seed, int rounds, List<Policy> pols) {
  final state = GameEngine.newGame(tuning: t, seed: seed, names: ['A', 'B']);
  final e = GameEngine(state, dictionary: Dictionary(const []));
  final stats = [PlayerStats(), PlayerStats()];
  final coinFlip = Rng(seed ^ 0x5eed);

  while (state.round <= rounds) {
    switch (state.phase) {
      case Phase.handoff:
        e.beginTurn();
      case Phase.shop:
        shopTurn(e, pols[state.active], stats[state.active]);
        e.endShop();
      case Phase.spell:
        e.pass();
      case Phase.showdown:
        // Passes always tie; hand the loser coin to a random player.
        state.players[coinFlip.nextInt(2)].coins += t.loserBonus;
        e.continueFromShowdown();
      case Phase.draft:
      case Phase.gameOver:
        throw StateError('unexpected phase ${state.phase}');
    }
  }
  for (var i = 0; i < 2; i++) {
    stats[i].coinsAtEnd = state.players[i].coins;
  }
  return GameStats(stats);
}

/// True if the player owns any shop tile of [letter], at any star.
bool owns(PlayerState p, String letter) =>
    p.ownedTiles.any((x) => !x.isStarter && x.letter == letter);

/// Copies a top-star tile is made of.
int topWorth(Tuning t) => t.copiesInStar(t.maxStar);

/// The letter the player owns the most first-star copies' worth of (not
/// counting letters already at the top star), and that worth.
(String, int)? target(GameEngine e, PlayerState p) {
  final worth = <String, int>{};
  for (final x in p.ownedTiles) {
    if (!x.isStarter) worth[x.letter] = (worth[x.letter] ?? 0) + e.copiesIn(x);
  }
  worth.removeWhere((_, w) => w >= topWorth(e.t));
  if (worth.isEmpty) return null;
  final best =
      (worth.entries.toList()..sort((a, b) => b.value - a.value)).first;
  return (best.key, best.value);
}

void shopTurn(GameEngine e, Policy pol, PlayerStats s) {
  final p = e.state.activePlayer;
  final t = e.t;
  final goal = target(e, p);
  final allIn = pol.goForGoldAt != null &&
      goal != null &&
      goal.$2 >= pol.goForGoldAt!(t);
  final focus = pol.focus || allIn;
  final reserve = allIn ? 0 : pol.reserve(t);
  final maxRerolls = allIn ? 1 << 20 : pol.maxRerolls;
  var newBought = 0, rerolls = 0;
  bool wanted(String letter) =>
      focus ? letter == target(e, p)?.$1 : owns(p, letter);
  int newAllowed() => focus && target(e, p) != null ? 0 : pol.newPerTurn;

  bool tryBuy(int slot) {
    if (e.buy(slot) != null) return false;
    s.bought++;
    for (final f in e.lastFused) {
      if (f.star == 1) {
        s.silvers++;
        s.firstSilverRound ??= e.state.round;
      }
      if (f.star == 2) s.golds++;
    }
    // Everything goes into play; fuses look at every zone anyway.
    for (final x in List.of(p.bench)) {
      e.putIntoPlay(x.id);
    }
    return true;
  }

  while (true) {
    var boughtAny = false;
    for (var i = 0; i < p.shop.length; i++) {
      final x = p.shop[i];
      if (x == null) continue;
      final cost = e.costOf(x);
      if (e.wouldFuse(i)) {
        boughtAny |= tryBuy(i);
      } else if (wanted(x.letter)) {
        if (p.coins - cost >= reserve) boughtAny |= tryBuy(i);
      } else if (!owns(p, x.letter) &&
          newBought < newAllowed() &&
          p.coins - cost >= reserve) {
        if (tryBuy(i)) {
          newBought++;
          boughtAny = true;
        }
      }
    }
    if (boughtAny) continue;
    final canReroll =
        p.freeRerolls > 0 || p.coins - t.rerollCost >= reserve;
    if (rerolls < maxRerolls && canReroll && e.reroll() == null) {
      rerolls++;
      s.rerolls++;
      continue;
    }
    break;
  }

  // Lock to keep a match 3 it could not afford this turn.
  final wantLock = [for (var i = 0; i < p.shop.length; i++) e.wouldFuse(i)]
      .any((x) => x);
  if (wantLock != p.shopLocked) e.toggleLock();
}

/// Applies `path=value`: a dotted path into the tuning JSON (list indexes
/// are numbers) and a JSON value.
void applySet(Map<String, dynamic> json, String set) {
  final eq = set.indexOf('=');
  if (eq < 0) throw FormatException('--set needs key=value: $set');
  final path = set.substring(0, eq).split('.');
  final raw = set.substring(eq + 1);
  dynamic value;
  try {
    value = jsonDecode(raw);
  } on FormatException {
    value = raw;
  }
  dynamic node = json;
  for (var i = 0; i < path.length - 1; i++) {
    final key = path[i];
    node = node is List ? node[int.parse(key)] : (node as Map)[key];
  }
  final last = path.last;
  if (node is List) {
    node[int.parse(last)] = value;
  } else {
    (node as Map)[last] = value;
  }
}
