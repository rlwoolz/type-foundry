// Whole-game simulator: bots shop, attach items, spell and draft.
//
// Run from the project folder:
//
//   dart run tool/simulate.dart [--games 1000] [--seed 1] [--rounds 30]
//       [--players 2] [--skill casual] [--hp 60-140] [--quick]
//       [--levels [bots.json]]
//       [--tuning assets/config/tuning.json] [--set key=value ...]
//       [--items assets/config/items.json]
//
// --players is how many bots play each game: 2 (default) or 3.
// --skill is the spelling skill of every bot in the even games: perfect,
//   strong, casual (default) or weak, or "vocabulary,sight" such as 0.5,0.7
//   (see SpellingSkill in lib/engine/bot.dart).
// --hp is the starting-HP range for the sweep (step 5).
// --quick skips the second skill level and the skill-gap matchups.
// --levels instead plays each computer-opponent level (bots.json, or the
//   file given) against weak, casual and strong bots with random shop
//   policies, and against the next level up. --games is per matchup.
// --set works as in tool/shop_odds.dart.
//
// How HP is handled: every game is played with HP that never runs out,
// recording each round's scores and loser. Nothing a bot does depends on HP
// (the draft compares the players' HP, and that comparison is the same for
// any starting HP), so where the game would have ended for any starting HP
// is worked out afterwards from the record. One run gives the whole HP
// sweep exactly. A win shared by players with equal HP counts as a win for
// each of them.
//
// A command-line report, so printing is the point.
// ignore_for_file: avoid_print
import 'dart:io';

import 'package:type_foundry/engine/bot.dart';
import 'package:type_foundry/engine/dictionary.dart';
import 'package:type_foundry/engine/game_engine.dart';
import 'package:type_foundry/engine/game_state.dart';
import 'package:type_foundry/engine/item.dart';
import 'package:type_foundry/engine/rng.dart';
import 'package:type_foundry/engine/scoring.dart';
import 'package:type_foundry/engine/tile.dart';
import 'package:type_foundry/engine/tuning.dart';
import 'package:type_foundry/engine/word_finder.dart';

import 'src/tool_support.dart';

const skills = {
  'perfect': SpellingSkill.perfect,
  'strong': SpellingSkill(vocabulary: 0.8, sight: 0.85),
  'casual': SpellingSkill(vocabulary: 0.5, sight: 0.7),
  'weak': SpellingSkill(vocabulary: 0.3, sight: 0.6),
};

/// Target median game length between even players (DESIGN.md 3.9).
const targetMedian = (12, 14);

/// The step between starting-HP values in the sweep.
const hpSweepStep = 5;

/// The round after which the comeback measure looks at who is behind.
const comebackRound = 8;

/// How many bots play each game.
var seats = 2;

late final Dictionary dictionary;
late final WordFinder finder;
late final List<ItemDef> items;

void main(List<String> args) {
  var games = 1000, seed = 1, maxRounds = 30;
  var skillName = 'casual';
  var hpFrom = 60, hpTo = 140;
  var quick = false;
  String? levelsPath;
  var tuningPath = defaultTuningPath;
  var itemsFile = itemsPath;
  final sets = <String>[];
  for (var i = 0; i < args.length; i++) {
    final a = args[i];
    String next() => args[++i];
    switch (a) {
      case '--levels':
        levelsPath = i + 1 < args.length && !args[i + 1].startsWith('--')
            ? next()
            : botsPath;
      case '--games':
        games = int.parse(next());
      case '--players':
        seats = int.parse(next());
      case '--seed':
        seed = int.parse(next());
      case '--rounds':
        maxRounds = int.parse(next());
      case '--skill':
        skillName = next();
      case '--hp':
        final parts = next().split('-');
        hpFrom = int.parse(parts[0]);
        hpTo = int.parse(parts[1]);
      case '--quick':
        quick = true;
      case '--tuning':
        tuningPath = next();
      case '--items':
        itemsFile = next();
      case '--set':
        sets.add(next());
      default:
        stderr.writeln('Unknown argument: $a');
        exit(64);
    }
  }

  final t = loadTuning(tuningPath, sets);
  final words = loadWords();
  dictionary = Dictionary(words.words);
  finder = WordFinder.fromList(words);
  items = loadItems(itemsFile);
  final skill = parseSkill(skillName);
  final watch = Stopwatch()..start();

  if (levelsPath != null) {
    levelTable(t, loadBots(levelsPath), games, seed, maxRounds);
    print('');
    print('(${(watch.elapsedMilliseconds / 1000).toStringAsFixed(0)} s)');
    return;
  }

  print('Forgeword simulator: $games games per line, seed $seed'
      '${sets.isEmpty ? '' : '  (${sets.join('  ')})'}');
  print('Bots pick shop policies at random: '
      '${shopPolicies.map((p) => p.name).join(', ')}. '
      'Drafts are random picks.');
  print('Spelling: $skillName ($skill). Starting HP ${startHp(t)}.'
      '${seats == 2 ? '' : ' $seats players.'}');
  print('');

  final even = run(t, games, seed, maxRounds, List.filled(seats, skill));
  report(t, even, List.filled(seats, skillName).join(' v '));
  hpSweep(t, even, hpFrom, hpTo, skillName);

  if (!quick) {
    final otherName = skillName == 'perfect' ? 'casual' : 'perfect';
    final other = run(t, games ~/ 2, seed + 1, maxRounds,
        List.filled(seats, skills[otherName]!));
    print('');
    print('== Sensitivity: ${seats == 2 ? 'both' : 'all'} bots $otherName '
        '(${games ~/ 2} games) ==');
    lengthLine(t, other, startHp(t));
    wordTable(playedRounds(t, other));
    hpSweep(t, other, hpFrom, hpTo, otherName);

    print('');
    print('== Skill gaps (${games ~/ 2} games each, current HP)'
        '${seats == 2 ? '' : ': one bot of the first skill against '
            '${seats - 1} of the second'} ==');
    for (final (a, b) in [
      ('strong', 'casual'),
      ('casual', 'weak'),
      ('perfect', 'casual'),
    ]) {
      final recs = run(t, games ~/ 2, seed + 2, maxRounds,
          [skills[a]!, ...List.filled(seats - 1, skills[b]!)]);
      final ends = [for (final g in recs) endOf(g, t, startHp(t))];
      final done = ends.whereType<(int, List<int>)>().toList();
      final aWins = done.where((e) => e.$2.contains(0)).length;
      print('  $a v $b: $a wins ${pct(aWins, done.length)}'
          '  (median length ${median([for (final e in done) e.$1])} rounds)');
    }
  }
  print('');
  print('(${(watch.elapsedMilliseconds / 1000).toStringAsFixed(0)} s)');
}

SpellingSkill parseSkill(String s) {
  final named = skills[s];
  if (named != null) return named;
  final parts = s.split(',');
  if (parts.length != 2) throw FormatException('Bad --skill "$s"');
  return SpellingSkill(
      vocabulary: double.parse(parts[0]), sight: double.parse(parts[1]));
}

// ------------------------------------------------------------------ games

class GameRecord {
  GameRecord(this.history, this.stats, this.policies);

  final List<RoundResult> history;
  final List<BotStats> stats;
  final List<ShopPolicy> policies;
}

List<GameRecord> run(Tuning t, int games, int seed, int maxRounds,
    List<SpellingSkill> spelling) {
  // HP that never runs out; see the header.
  final endless = endlessHp(t);
  final pick = Rng(seed * 7919 + 13);
  return [
    for (var g = 0; g < games; g++)
      playGame(
        endless,
        seed * 1000003 + g,
        maxRounds,
        [
          for (var i = 0; i < spelling.length; i++)
            Bot(
              policy: shopPolicies[pick.nextInt(shopPolicies.length)],
              finder: finder,
              skill: spelling[i],
              seed: (seed * 1000003 + g) * 2 + i,
            ),
        ],
      ),
  ];
}

/// [t] with HP that never runs out, for any number of players.
Tuning endlessHp(Tuning t) => Tuning.fromJson(t.toJson()
  ..['startingHp'] = 1 << 30
  ..['startingHpByPlayers'] = <String, dynamic>{});

/// Starting HP under [t] for the number of bots in play.
int startHp(Tuning t) => t.startingHpFor(seats);

GameRecord playGame(Tuning t, int seed, int maxRounds, List<Bot> bots) {
  final state = GameEngine.newGame(
      tuning: t,
      seed: seed,
      names: ['A', 'B', 'C', 'D'].take(bots.length).toList());
  final e = GameEngine(state, dictionary: dictionary, items: items);
  while (state.round <= maxRounds) {
    switch (state.phase) {
      case Phase.handoff:
        e.beginTurn();
      case Phase.shop:
        bots[state.active].shop(e);
        e.endShop();
      case Phase.spell:
        bots[state.active].spell(e);
      case Phase.showdown:
        e.continueFromShowdown();
      case Phase.draft:
        e.draftPick(bots[state.draft!.picker].pickDraft(e));
      case Phase.gameOver:
        throw StateError('HP ran out; it should never in a simulation');
    }
  }
  return GameRecord(
      state.history, [for (final b in bots) b.stats], [for (final b in bots) b.policy]);
}

/// Win rates of each computer-opponent level against reference bots (random
/// shop policy each game) and against the next level, at current HP.
void levelTable(
    Tuning t, BotConfig config, int games, int seed, int maxRounds) {
  final endless = endlessHp(t);
  final refs = ['weak', 'casual', 'strong', 'perfect'];
  print('== Computer opponent levels: win rate, $games games per cell, '
      'HP ${t.startingHp} ==');
  print('  Reference bots spell at the named skill and pick a random shop '
      'policy each game.');
  print('  ${'level'.padRight(7)}'
      '${[for (final r in refs) 'v $r'.padLeft(11)].join()}'
      '${'v next'.padLeft(9)}${'median rounds'.padLeft(15)}');

  // Share of games player 0 wins, and the median length.
  (double, int) play(Bot Function(int g) a, Bot Function(int g) b, int salt) {
    var wins = 0, done = 0;
    final lengths = <int>[];
    for (var g = 0; g < games; g++) {
      final gameSeed = seed * 1000003 + salt * 7919 + g;
      final rec = playGame(endless, gameSeed, maxRounds, [a(gameSeed), b(gameSeed)]);
      final end = endOf(rec, t, t.startingHp);
      if (end == null) continue;
      done++;
      lengths.add(end.$1);
      if (end.$2.contains(0)) wins++;
    }
    lengths.sort();
    return (done == 0 ? 0 : wins / done, median(lengths));
  }

  final pick = Rng(seed * 31 + 7);
  for (var level = 1; level <= config.levels.length; level++) {
    Bot me(int g) => config.botFor(level, finder: finder, seed: g * 2);
    final row = StringBuffer('  ${'$level'.padRight(7)}');
    final lengths = <int>[];
    for (var r = 0; r < refs.length; r++) {
      final (rate, length) = play(
        me,
        (g) => Bot(
          policy: shopPolicies[pick.nextInt(shopPolicies.length)],
          finder: finder,
          skill: skills[refs[r]]!,
          seed: g * 2 + 1,
        ),
        level * 10 + r,
      );
      lengths.add(length);
      row.write('${(rate * 100).round()}%'.padLeft(11));
    }
    if (level < config.levels.length) {
      final (rate, _) = play(
          me,
          (g) => config.botFor(level + 1, finder: finder, seed: g * 2 + 1),
          level * 10 + 9);
      row.write('${(rate * 100).round()}%'.padLeft(9));
    } else {
      row.write('-'.padLeft(9));
    }
    lengths.sort();
    row.write('${median(lengths)}'.padLeft(15));
    print(row);
  }
}

/// HP each player loses in [r] under [t]'s damage rules.
List<int> lossesOf(RoundResult r, Tuning t) =>
    t.roundLosses(r.round, [for (final s in r.scores) s.total]).losses;

/// The part of [lossesOf] that is a margin bonus.
List<int> bonusesOf(RoundResult r, Tuning t) =>
    t.roundLosses(r.round, [for (final s in r.scores) s.total]).bonuses;

/// HP left of each player after round [upTo] with [hp] starting HP.
List<int> hpAfter(GameRecord g, Tuning t, int hp, int upTo) {
  final left = List.filled(g.stats.length, hp);
  for (final r in g.history) {
    if (r.round > upTo) break;
    final lost = lossesOf(r, t);
    for (var i = 0; i < left.length; i++) {
      left[i] -= lost[i];
    }
  }
  return left;
}

/// The round the game ends with [hp] starting HP under [t]'s damage rules
/// (the first round a player is at 0 HP or less), and the winners (the
/// most HP left); null if it lasts beyond the recorded rounds.
(int, List<int>)? endOf(GameRecord g, Tuning t, int hp) {
  final left = List.filled(g.stats.length, hp);
  for (final r in g.history) {
    final lost = lossesOf(r, t);
    for (var i = 0; i < left.length; i++) {
      left[i] -= lost[i];
    }
    if (left.any((x) => x <= 0)) {
      final most = left.reduce((a, b) => a > b ? a : b);
      return (
        r.round,
        [
          for (var i = 0; i < left.length; i++)
            if (left[i] == most) i,
        ]
      );
    }
  }
  return null;
}

// ---------------------------------------------------------------- report

void report(Tuning t, List<GameRecord> recs, String label) {
  final hp = startHp(t);
  print('== Even games: $label ==');
  lengthLine(t, recs, hp);
  final ends = [for (final g in recs) endOf(g, t, hp)];

  // Length histogram.
  final lengths = [for (final e in ends) e?.$1];
  final maxLen = lengths.whereType<int>().fold(0, (a, b) => a > b ? a : b);
  final buf = StringBuffer('  rounds: ');
  for (var r = 1; r <= maxLen; r++) {
    final n = lengths.where((x) => x == r).length;
    if (n > 0) buf.write('$r:${pct(n, recs.length)} ');
  }
  final unfinished = lengths.where((x) => x == null).length;
  if (unfinished > 0) buf.write('unfinished:${pct(unfinished, recs.length)}');
  print(buf);

  // Rounds actually played (up to each game's end).
  final played = <RoundResult>[];
  for (var i = 0; i < recs.length; i++) {
    final end = ends[i]?.$1 ?? recs[i].history.length;
    played.addAll(recs[i].history.where((r) => r.round <= end));
  }
  // Every player who lost HP in a round, with the margin bonus in it.
  var tied = 0;
  final lostBonus = <int>[];
  for (final r in played) {
    final lost = lossesOf(r, t), bonus = bonusesOf(r, t);
    if (lost.every((x) => x == 0)) tied++;
    for (var i = 0; i < lost.length; i++) {
      if (lost[i] > 0) lostBonus.add(bonus[i]);
    }
  }
  final bonuses = {for (final m in t.marginBonuses) m.bonus}.toList()..sort();
  print('  rounds: ${pct(tied, played.length)} ties; '
      'of the ${seats == 2 ? 'rest' : 'HP losses'}, margin bonus ${[
    for (final b in bonuses)
      '+$b in ${pct(lostBonus.where((x) => x == b).length, lostBonus.length)}'
  ].join(', ')}');

  // Comebacks: in games still going after [comebackRound], how often the
  // player behind on HP then wins.
  var behind = 0, cameBack = 0, ahead = 0, stayedAhead = 0;
  for (var i = 0; i < recs.length; i++) {
    final end = ends[i];
    if (end == null || end.$1 <= comebackRound) continue;
    final left = hpAfter(recs[i], t, hp, comebackRound);
    final low = left.reduce((a, b) => a < b ? a : b);
    final high = left.reduce((a, b) => a > b ? a : b);
    if (left.where((x) => x == high).length == 1) {
      ahead++;
      if (end.$2.contains(left.indexOf(high))) stayedAhead++;
    }
    if (left.where((x) => x == low).length != 1) continue;
    behind++;
    if (end.$2.contains(left.indexOf(low))) cameBack++;
  }
  print('  Comebacks: the player ${seats == 2 ? 'behind' : 'last'} on HP '
      'after round $comebackRound '
      'won ${pct(cameBack, behind)} (of $behind games still going)');
  if (seats > 2) {
    print('  The player first on HP after round $comebackRound won '
        '${pct(stayedAhead, ahead)} (of $ahead games still going); '
        'shared wins ${pct(ends.where((e) => e != null && e.$2.length > 1).length, ends.whereType<(int, List<int>)>().length)}');
  }

  print('');
  wordTable(played);

  // Shop results within each game's length.
  final players = <(BotStats, int)>[
    for (var i = 0; i < recs.length; i++)
      for (final s in recs[i].stats) (s, ends[i]?.$1 ?? recs[i].history.length)
  ];
  final silvers = mean(players.map(
      (p) => p.$1.silverRounds.where((r) => r <= p.$2).length));
  final golds = mean([
    for (var i = 0; i < recs.length; i++)
      recs[i].stats.fold<int>(
          0,
          (a, s) =>
              a +
              s.goldRounds
                  .where((r) => r <= (ends[i]?.$1 ?? recs[i].history.length))
                  .length)
  ]);
  print('');
  print('  Silvers per player ${silvers.toStringAsFixed(1)} (target about 5-6), '
      'Golds per game ${golds.toStringAsFixed(2)} (target about 1)');
  final different = mean(players.map((p) =>
      p.$1.lettersBought.values.where((r) => r <= p.$2).length));
  print('  Different letters bought per player '
      '${different.toStringAsFixed(1)}');

  // By rarity: letters made Silver, and how often a letter first bought
  // early reaches Silver at all.
  const earlyRound = 6;
  final kinds = t.rarities.length;
  final silverBy = List.filled(kinds, 0);
  final earlyBy = List.filled(kinds, 0), earlySilverBy = List.filled(kinds, 0);
  for (final (s, end) in players) {
    for (final MapEntry(key: letter, value: round) in s.firstSilver.entries) {
      if (round <= end) silverBy[t.rarityIndexOf(letter)]++;
    }
    for (final MapEntry(key: letter, value: round) in s.lettersBought.entries) {
      if (round > earlyRound || round > end) continue;
      final k = t.rarityIndexOf(letter);
      earlyBy[k]++;
      final up = s.firstSilver[letter];
      if (up != null && up <= end) earlySilverBy[k]++;
    }
  }
  print('  Letters made Silver per player: ${[
    for (var k = 0; k < kinds; k++)
      '${t.rarities[k].id} ${(silverBy[k] / players.length).toStringAsFixed(2)}'
  ].join(', ')}');
  print('  Letters first bought by round $earlyRound that reached Silver: ${[
    for (var k = 0; k < kinds; k++)
      '${t.rarities[k].id} ${pct(earlySilverBy[k], earlyBy[k])}'
          ' (n=${earlyBy[k]})'
  ].join(', ')}');
  final hands = StringBuffer('  Hand size (mean):');
  for (final (from, to) in stages) {
    final sizes = [
      for (final p in players)
        for (final (round, size) in p.$1.hands)
          if (round >= from && round <= to && round <= p.$2) size
    ];
    if (sizes.isNotEmpty) {
      hands.write('  ${stageName(from, to)} ${mean(sizes).toStringAsFixed(1)}');
    }
  }
  print(hands);
  final drafted = mean(players.map(
      (p) => p.$1.itemsDrafted.where((x) => x.$2 < p.$2).length));
  final boughtItems = mean(players.map(
      (p) => p.$1.itemsBought.where((x) => x.$2 <= p.$2).length));
  print('  Items per player: drafted ${drafted.toStringAsFixed(1)}, '
      'bought ${boughtItems.toStringAsFixed(1)}');

  // Win rates.
  final wins = <String, (int, int)>{};
  void count(String key, bool won) {
    final (w, n) = wins[key] ?? (0, 0);
    wins[key] = (w + (won ? 1 : 0), n + 1);
  }

  for (var i = 0; i < recs.length; i++) {
    final end = ends[i];
    if (end == null) continue;
    for (var p = 0; p < recs[i].stats.length; p++) {
      final won = end.$2.contains(p);
      count('policy ${recs[i].policies[p].name}', won);
      for (final (id, round) in recs[i].stats[p].itemsDrafted) {
        if (round < end.$1) count('item $id', won);
      }
      for (final (id, round) in recs[i].stats[p].itemsBought) {
        if (round <= end.$1) count('item $id', won);
      }
    }
  }

  // Letters: policies that spread their coins over many letters buy more
  // letters and also win less, so compare each player with the win rate of
  // their own policy: +5 means buyers of that letter won 5 points more often
  // than their policy did overall.
  final policyRate = {
    for (final p in shopPolicies)
      p.name: winShare(wins['policy ${p.name}'] ?? (0, 1))
  };
  final letterLift = <String, (double, int)>{};
  for (var i = 0; i < recs.length; i++) {
    final end = ends[i];
    if (end == null) continue;
    for (var p = 0; p < recs[i].stats.length; p++) {
      final residual =
          (end.$2.contains(p) ? 1 : 0) - policyRate[recs[i].policies[p].name]!;
      for (final MapEntry(key: letter, value: round)
          in recs[i].stats[p].lettersBought.entries) {
        if (round > end.$1) continue;
        final (sum, n) = letterLift[letter] ?? (0.0, 0);
        letterLift[letter] = (sum + residual, n + 1);
      }
    }
  }

  String rate(String key) {
    final (w, n) = wins[key] ?? (0, 0);
    return n == 0 ? '-' : '${pct(w, n)} (n=$n)';
  }

  print('');
  print('  Win rate by shop policy (field of all ${shopPolicies.length}):');
  for (final p in shopPolicies) {
    print('    ${p.name.padRight(12)}${rate('policy ${p.name}')}');
  }

  print('');
  print('  Letters bought: win rate above or below the buyer\'s policy, '
      'in points (0 = no effect):');
  double lift(String l) => letterLift[l]!.$1 / letterLift[l]!.$2 * 100;
  final letters = letterLift.keys.toList()
    ..sort((a, b) => lift(b).compareTo(lift(a)));
  for (var i = 0; i < letters.length; i += 7) {
    print('    ${[
      for (final l in letters.skip(i).take(7))
        '$l ${lift(l) >= 0 ? '+' : ''}${lift(l).toStringAsFixed(0)}'.padRight(8)
    ].join()}');
  }
  final fewest = letterLift.values.map((v) => v.$2).fold(1 << 30,
      (a, b) => a < b ? a : b);
  print('    (each letter bought in at least $fewest player-games)');

  print('');
  print('  Win rate of players who drafted or bought an item '
      '(before the game ended):');
  final itemIds = [for (final d in items) d.id]
    ..sort((a, b) => winShare(wins['item $b'] ?? (0, 1))
        .compareTo(winShare(wins['item $a'] ?? (0, 1))));
  for (final id in itemIds) {
    print('    ${id.padRight(14)}${rate('item $id')}');
  }
  print('');
  itemPoints(t, played);
  print('');
}

/// Points each item added to the words it was played in: the word's score
/// with the item minus without it (other items in place). Lucky counts its
/// expected share (the gain when it fires, divided by its odds); other chance
/// rolls are left out.
void itemPoints(Tuning t, List<RoundResult> played) {
  final book = itemsById(items);
  final plays = <String, int>{}, fired = <String, int>{};
  final points = <String, double>{};
  for (final r in played) {
    for (final b in r.scores) {
      if (b.isPass) continue;
      int score(List<Tile> tiles, Map<String, ItemDef> defs) =>
          scoreWord(tiles, b.word, t, items: defs).total;
      for (var i = 0; i < b.tiles.length; i++) {
        for (final id in b.tiles[i].items) {
          final d = book[id];
          if (d == null) continue;
          List<Tile> swapped(String? to) => [
                for (var j = 0; j < b.tiles.length; j++)
                  j == i
                      ? (b.tiles[j].copy()
                        ..items.remove(id)
                        ..items.addAll([?to]))
                      : b.tiles[j]
              ];
          final without = score(swapped(null), book);
          double gain;
          if (d.effect == EffectKind.chanceTileMultiplier) {
            const forced = '_forced';
            final sure = ItemDef(
                id: forced,
                effect: EffectKind.tileMultiplier,
                params: {'factor': d.number('factor')},
                enabled: true);
            gain = (score(swapped(forced), {...book, forced: sure}) - without) /
                d.number('oneIn');
          } else {
            gain = (score(b.tiles, book) - without).toDouble();
          }
          plays[id] = (plays[id] ?? 0) + 1;
          points[id] = (points[id] ?? 0) + gain;
          if (gain > 0) fired[id] = (fired[id] ?? 0) + 1;
        }
      }
    }
  }
  print('  Points an item added per word it was played in (and how often it '
      'added any):');
  final ids = plays.keys.toList()
    ..sort((a, b) =>
        (points[b]! / plays[b]!).compareTo(points[a]! / plays[a]!));
  for (final id in ids) {
    final n = plays[id]!;
    print('    ${id.padRight(14)}${(points[id]! / n).toStringAsFixed(1).padLeft(5)}'
        '  ${pct(fired[id] ?? 0, n).padLeft(4)} of $n plays');
  }
}

double winShare((int, int) wn) => wn.$2 == 0 ? 0 : wn.$1 / wn.$2;

/// Rounds played (up to each game's end) at current HP.
List<RoundResult> playedRounds(Tuning t, List<GameRecord> recs) => [
      for (final g in recs)
        ...g.history.where(
            (r) => r.round <= (endOf(g, t, startHp(t))?.$1 ?? g.history.length)),
    ];

/// Stages of the game, by round, for the tables.
const stages = [(1, 3), (4, 6), (7, 9), (10, 12), (13, 99)];

String stageName(int from, int to) => to == 99 ? '$from+' : '$from-$to';

/// Words by stage of the game.
void wordTable(List<RoundResult> played) {
  print('  ${'rounds'.padRight(8)}${'avg score'.padLeft(10)}'
      '${'avg letters'.padLeft(12)}${'7+ letters'.padLeft(11)}'
      '${'passes'.padLeft(8)}${'avg margin'.padLeft(11)}'
      '${'starters'.padLeft(10)}');
  for (final (from, to) in stages) {
    final rs = played.where((r) => r.round >= from && r.round <= to).toList();
    if (rs.isEmpty) continue;
    final words = [for (final r in rs) ...r.scores];
    final real = words.where((w) => !w.isPass).toList();
    // Between the best and the lowest score.
    final margins = [
      for (final r in rs)
        r.bestScore -
            r.scores.fold(r.bestScore, (low, s) => s.total < low ? s.total : low)
    ];
    final tiles = [for (final w in real) ...w.tiles];
    print('  ${stageName(from, to).padRight(8)}'
        '${mean(words.map((w) => w.total)).toStringAsFixed(1).padLeft(10)}'
        '${mean(real.map((w) => w.tiles.length)).toStringAsFixed(1).padLeft(12)}'
        '${pct(real.where((w) => w.tiles.length >= 7).length, real.length).padLeft(11)}'
        '${pct(words.length - real.length, words.length).padLeft(8)}'
        '${mean(margins).toStringAsFixed(1).padLeft(11)}'
        '${pct(tiles.where((x) => x.isStarter).length, tiles.length).padLeft(10)}');
  }
}

void lengthLine(Tuning t, List<GameRecord> recs, int hp) {
  final ends = [for (final g in recs) endOf(g, t, hp)];
  final lengths = [for (final e in ends) e?.$1 ?? 999]..sort();
  print('  Starting HP $hp: median game ${median(lengths)} rounds '
      '(middle half ${percentile(lengths, 25)}-${percentile(lengths, 75)}, '
      '10%-90% ${percentile(lengths, 10)}-${percentile(lengths, 90)}); '
      'target ${targetMedian.$1}-${targetMedian.$2}');
}

void hpSweep(Tuning t, List<GameRecord> recs, int from, int to, String label) {
  print('  HP sweep ($label): starting HP -> median rounds '
      '[middle half], share of games over by round 10 / past round 16');
  final hits = <int>[];
  for (var hp = from; hp <= to; hp += hpSweepStep) {
    final lengths = [
      for (final g in recs) endOf(g, t, hp)?.$1 ?? 999
    ]..sort();
    final m = median(lengths);
    if (m >= targetMedian.$1 && m <= targetMedian.$2) hits.add(hp);
    final early = lengths.where((x) => x <= 10).length;
    final late = lengths.where((x) => x > 16).length;
    print('    ${'$hp'.padLeft(3)} -> ${'$m'.padLeft(3)} '
        '[${percentile(lengths, 25)}-${percentile(lengths, 75)}]'
        '  ${pct(early, lengths.length).padLeft(4)} / ${pct(late, lengths.length).padLeft(4)}'
        '${hp == startHp(t) ? '   <- current' : ''}');
  }
  print(hits.isEmpty
      ? '  No HP in range gives a median of ${targetMedian.$1}-${targetMedian.$2}.'
      : '  Median ${targetMedian.$1}-${targetMedian.$2} rounds: HP ${hits.first}-${hits.last}.');
}

// --------------------------------------------------------------- numbers

double mean(Iterable<num> xs) =>
    xs.isEmpty ? 0 : xs.fold<num>(0, (a, b) => a + b) / xs.length;

int median(List<int> sorted) => percentile(sorted, 50);

int percentile(List<int> xs, int p) {
  if (xs.isEmpty) return 0;
  final sorted = List.of(xs)..sort();
  return sorted[((sorted.length - 1) * p / 100).round()];
}

String pct(int n, int of) => of == 0 ? '-' : '${(100 * n / of).round()}%';
