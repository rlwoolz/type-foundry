// Shop-odds simulator: how often do players make Silvers and Golds?
//
// Bots play only the shop and pass every word, so this measures the shop,
// pool and economy on their own. The round's loser coin goes to a random
// player each round, as it would between evenly matched spellers.
// (tool/simulate.dart plays whole games with spelling.)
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
import 'dart:io';

import 'package:type_foundry/engine/bot.dart';
import 'package:type_foundry/engine/dictionary.dart';
import 'package:type_foundry/engine/game_engine.dart';
import 'package:type_foundry/engine/game_state.dart';
import 'package:type_foundry/engine/rng.dart';
import 'package:type_foundry/engine/tuning.dart';

import 'src/tool_support.dart';

void main(List<String> args) {
  var games = 2000, rounds = 13, seed = 1;
  var tuningPath = defaultTuningPath;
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
  final t = loadTuning(tuningPath, sets);

  print('Shop odds: $games games x $rounds rounds per matchup'
      '${sets.isEmpty ? '' : '  (${sets.join('  ')})'}');
  print('Targets: about 5-6 Silvers per player per game; about 1 Gold per game.');
  print('');
  for (final p in shopPolicies) {
    print('  ${p.name.padRight(11)} ${p.describe}');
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

  final matchups = <(String, ShopPolicy?, ShopPolicy?)>[
    for (final p in shopPolicies) ('${p.name} v ${p.name}', p, p),
    ('mixed (random)', null, null),
  ];
  for (final (label, a, b) in matchups) {
    final pick = Rng(seed * 7919 + 13);
    final results = <List<BotStats>>[];
    for (var g = 0; g < games; g++) {
      final pa = a ?? shopPolicies[pick.nextInt(shopPolicies.length)];
      final pb = b ?? shopPolicies[pick.nextInt(shopPolicies.length)];
      results.add(playGame(t, seed * 1000003 + g, rounds, [pa, pb]));
    }
    printRow(label, results);
  }
}

void printRow(String label, List<List<BotStats>> results) {
  final players = [for (final g in results) ...g];
  double mean(Iterable<num> xs) =>
      xs.isEmpty ? 0 : xs.fold<num>(0, (a, b) => a + b) / xs.length;
  String pct(bool Function(BotStats) f) =>
      '${(100 * players.where(f).length / players.length).round()}%';
  int silvers(BotStats p) => p.silverRounds.length;

  final buckets = [
    pct((p) => silvers(p) == 0),
    pct((p) => silvers(p) >= 1 && silvers(p) <= 2),
    pct((p) => silvers(p) >= 3 && silvers(p) <= 5),
    pct((p) => silvers(p) >= 6),
  ].join(' | ');
  final golds = mean(
      results.map((g) => g.fold(0, (a, p) => a + p.goldRounds.length)));
  final withGold = (100 *
          results.where((g) => g.any((p) => p.goldRounds.isNotEmpty)).length /
          results.length)
      .round();
  final firsts = [
    for (final p in players)
      if (p.silverRounds.isNotEmpty) p.silverRounds.first
  ]..sort();
  final median = firsts.isEmpty ? '-' : 'round ${firsts[firsts.length ~/ 2]}';

  print('${label.padRight(26)}'
      '${mean(players.map(silvers)).toStringAsFixed(1).padLeft(11)}'
      '${buckets.padLeft(24)}'
      '${golds.toStringAsFixed(2).padLeft(11)}'
      '${'$withGold%'.padLeft(14)}'
      '${median.padLeft(11)}'
      '${mean(players.map((p) => p.bought)).toStringAsFixed(1).padLeft(10)}'
      '${mean(players.map((p) => p.rerolls)).toStringAsFixed(1).padLeft(11)}');
}

List<BotStats> playGame(
    Tuning t, int seed, int rounds, List<ShopPolicy> policies) {
  final state = GameEngine.newGame(tuning: t, seed: seed, names: ['A', 'B']);
  final e = GameEngine(state, dictionary: Dictionary(const []));
  final bots = [for (final p in policies) Bot(policy: p)];
  final coinFlip = Rng(seed ^ 0x5eed);

  while (state.round <= rounds) {
    switch (state.phase) {
      case Phase.handoff:
        e.beginTurn();
      case Phase.shop:
        bots[state.active].shop(e);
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
  return [for (final b in bots) b.stats];
}
