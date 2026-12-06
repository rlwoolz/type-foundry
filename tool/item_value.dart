// What letters and items are worth per coin, between two computer players
// who shop well (the patient style) and draft the best items.
//
// Run from the project folder:
//
//   dart run tool/item_value.dart [--games 600] [--seed 1] [--skill strong]
//       [--tuning assets/config/tuning.json] [--set key=value ...]
//       [--items assets/config/items.json] [--item id.param=value ...]
//       [--letters]
//
// --skill, --set as in tool/simulate.dart. --item changes one number of one
//   item for this run, such as --item serif.amount=3.
// --letters instead reports each letter of the shop on its own (see
//   [letterReport]): who buys it, how often it is played when drawn, and
//   the points it adds per play, per draw and per coin. These games are
//   the simulator's field: every shop style, picked at random, with random
//   drafts, so that every letter is bought in every kind of game.
//
// "Points" are what a thing added to the words it was played in, over the
// whole game: for the letters, the words' scores without items minus the
// same words with every bought tile worth a starting tile's points; for an
// item, the word with it minus without it (Lucky counts its expected
// share). An item's points include what it multiplies, so items lean on
// the letters under them. Items that add no points (Magnet, Bookmark) show
// 0 here; judge them by win rate in tool/simulate.dart.
//
// A command-line report, so printing is the point.
// ignore_for_file: avoid_print
import 'dart:convert';
import 'dart:io';

import 'package:type_foundry/engine/bot.dart';
import 'package:type_foundry/engine/dictionary.dart';
import 'package:type_foundry/engine/item.dart';
import 'package:type_foundry/engine/scoring.dart';
import 'package:type_foundry/engine/tile.dart';
import 'package:type_foundry/engine/tuning.dart';
import 'package:type_foundry/engine/word_finder.dart';

import 'simulate.dart' as sim;
import 'src/tool_support.dart';

void main(List<String> args) {
  var games = 600, seed = 1;
  var skill = 'strong';
  var letters = false;
  var tuningPath = defaultTuningPath;
  var itemsFile = itemsPath;
  final sets = <String>[], itemSets = <String>[];
  for (var i = 0; i < args.length; i++) {
    String next() => args[++i];
    switch (args[i]) {
      case '--games':
        games = int.parse(next());
      case '--seed':
        seed = int.parse(next());
      case '--skill':
        skill = next();
      case '--tuning':
        tuningPath = next();
      case '--items':
        itemsFile = next();
      case '--set':
        sets.add(next());
      case '--item':
        itemSets.add(next());
      case '--letters':
        letters = true;
      default:
        stderr.writeln('Unknown argument: ${args[i]}');
        exit(64);
    }
  }

  final t = loadTuning(tuningPath, sets);
  final endless = Tuning.fromJson(t.toJson()..['startingHp'] = 1 << 30);
  final words = loadWords();
  sim.dictionary = Dictionary(words.words);
  sim.finder = WordFinder.fromList(words);
  sim.items = _items(itemsFile, itemSets);
  if (letters) {
    letterReport(t, games, seed, skill, [...sets, ...itemSets]);
    return;
  }
  final draftOrder = loadBots().draftOrder;
  final book = itemsById(sim.items);

  Bot bot(int botSeed) => Bot(
      policy: shopPolicyNamed('patient'),
      finder: sim.finder,
      skill: sim.parseSkill(skill),
      seed: botSeed,
      draftOrder: draftOrder);
  int score(List<Tile> tiles, String word, [Map<String, ItemDef>? defs]) =>
      scoreWord(tiles, word, t, items: defs ?? book).total;
  Tile bare(Tile x) => x.copy()..items.clear();
  Tile asStarter(Tile x) =>
      Tile(id: x.id, letter: x.letter, kind: TileKind.starter);

  var players = 0;
  var letterCoins = 0, rerollCoins = 0, bought = 0, drafted = 0;
  var base = 0, fromLetters = 0, fromItems = 0, total = 0;
  final lengths = <int>[];
  final stageLetters = List.filled(sim.stages.length, 0);
  final stageItems = List.filled(sim.stages.length, 0);
  final stageN = List.filled(sim.stages.length, 0);
  final itemPoints = <String, double>{};
  final itemHolders = <String, int>{}, itemPlays = <String, int>{};
  final itemWins = <String, int>{};

  for (var g = 0; g < games; g++) {
    final gameSeed = seed * 1000003 + g;
    final rec = sim.playGame(
        endless, gameSeed, 30, [bot(gameSeed * 2), bot(gameSeed * 2 + 1)]);
    final end = sim.endOf(rec, t, t.startingHp);
    if (end == null) continue;
    lengths.add(end.$1);
    for (var seat = 0; seat < 2; seat++) {
      players++;
      final s = rec.stats[seat];
      for (final e in s.letterCoins.entries) {
        if (e.key <= end.$1) letterCoins += e.value;
      }
      for (final e in s.rerollCoins.entries) {
        if (e.key <= end.$1) rerollCoins += e.value;
      }
      final mine = [
        ...s.itemsBought.where((x) => x.$2 <= end.$1).map((x) => x.$1),
      ];
      bought += mine.length;
      final free = [
        ...s.itemsDrafted.where((x) => x.$2 < end.$1).map((x) => x.$1),
      ];
      drafted += free.length;
      for (final id in [...mine, ...free]) {
        itemHolders[id] = (itemHolders[id] ?? 0) + 1;
        if (end.$2 == seat) itemWins[id] = (itemWins[id] ?? 0) + 1;
      }
      for (final r in rec.history) {
        if (r.round > end.$1) continue;
        final b = r.scores[seat];
        final st =
            sim.stages.indexWhere((x) => r.round >= x.$1 && r.round <= x.$2);
        stageN[st]++;
        total += b.total;
        if (b.isPass) continue;
        final noItems = [for (final x in b.tiles) bare(x)];
        final plain = score([for (final x in noItems) asStarter(x)], b.word);
        final letters = score(noItems, b.word) - plain;
        final items = b.total - score(noItems, b.word);
        base += plain;
        fromLetters += letters;
        fromItems += items;
        stageLetters[st] += letters;
        stageItems[st] += items;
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
            final without = score(swapped(null), b.word);
            double gain;
            if (d.effect == EffectKind.chanceTileMultiplier) {
              const forced = '_forced';
              final sure = ItemDef(
                  id: forced,
                  effect: EffectKind.tileMultiplier,
                  params: {'factor': d.number('factor')},
                  enabled: true);
              gain = (score(swapped(forced), b.word, {...book, forced: sure}) -
                      without) /
                  d.number('oneIn');
            } else {
              gain = (score(b.tiles, b.word) - without).toDouble();
            }
            itemPoints[id] = (itemPoints[id] ?? 0) + gain;
            itemPlays[id] = (itemPlays[id] ?? 0) + 1;
          }
        }
      }
    }
  }

  String per(num n, num d) => d == 0 ? '-' : (n / d).toStringAsFixed(1);
  final cost = t.shopItemCost;
  print('Forgeword item values: $games games, seed $seed, $skill spellers, '
      'patient shop style, best drafts'
      '${[...sets, ...itemSets].isEmpty ? '' : '  (${[...sets, ...itemSets].join('  ')})'}');
  print('Median game ${sim.median(lengths..sort())} rounds. Per player per '
      'game:');
  print('  coins: letters ${per(letterCoins, players)}, rerolls '
      '${per(rerollCoins, players)}, items ${per(bought * cost, players)} '
      '(${per(bought, players)} bought at $cost, ${per(drafted, players)} '
      'drafted)');
  print('  points: ${per(total, players)} = starting tiles alone '
      '${per(base, players)} + letters ${per(fromLetters, players)} + items '
      '${per(fromItems, players)}');
  print('  points a round, letters / items: ${[
    for (var i = 0; i < sim.stages.length; i++)
      if (stageN[i] > 0)
        'rounds ${sim.stageName(sim.stages[i].$1, sim.stages[i].$2)} '
            '${per(stageLetters[i], stageN[i])} / '
            '${per(stageItems[i], stageN[i])}'
  ].join(', ')}');
  print('Points per coin: letters ${per(fromLetters, letterCoins)} '
      '(${per(fromLetters, letterCoins + rerollCoins)} counting rerolls), '
      'items ${per(fromItems, (bought + drafted) * cost)} '
      '(every item counted at $cost coins)');
  print('');
  print('  ${'item'.padRight(14)}${'points'.padLeft(8)}${'per coin'.padLeft(10)}'
      '${'per play'.padLeft(10)}${'holder wins'.padLeft(13)}'
      '${'holders'.padLeft(9)}');
  final ids = itemHolders.keys.toList()
    ..sort((a, b) => ((itemPoints[b] ?? 0) / itemHolders[b]!)
        .compareTo((itemPoints[a] ?? 0) / itemHolders[a]!));
  for (final id in ids) {
    final p = itemPoints[id] ?? 0;
    final n = itemHolders[id]!;
    print('  ${id.padRight(14)}${per(p, n).padLeft(8)}'
        '${per(p, n * cost).padLeft(10)}'
        '${per(p, itemPlays[id] ?? 0).padLeft(10)}'
        '${sim.pct(itemWins[id] ?? 0, n).padLeft(13)}${'$n'.padLeft(9)}');
  }
}

/// What one letter (or one price tier) did over the games of a report.
class _LetterTally {
  /// Players who bought it before their game ended, and those of them who
  /// made a Silver or a Gold of it.
  int buyers = 0, silver = 0, gold = 0;

  /// Copies bought and coins paid.
  int copies = 0, coins = 0;

  /// Tiles of it in a hand at spelling time, and in the word played.
  int draws = 0, plays = 0;

  /// Draws and plays of plain (not forged) tiles only.
  int plainDraws = 0, plainPlays = 0;

  /// Points its tiles added to the words they were played in.
  int points = 0;

  /// The rounds of each buyer's first copy, added up.
  int firstRounds = 0;

  /// Draws, plays and points again, by stage of the game ([sim.stages]):
  /// of every tile, and of plain tiles only.
  final stageDraws = List.filled(sim.stages.length, 0);
  final stagePlays = List.filled(sim.stages.length, 0);
  final stagePoints = List.filled(sim.stages.length, 0);
  final stagePlainDraws = List.filled(sim.stages.length, 0);
  final stagePlainPlays = List.filled(sim.stages.length, 0);
  final stagePlainPoints = List.filled(sim.stages.length, 0);

  void addAll(Iterable<_LetterTally> others) => others.forEach(add);

  void add(_LetterTally o) {
    buyers += o.buyers;
    silver += o.silver;
    gold += o.gold;
    copies += o.copies;
    coins += o.coins;
    draws += o.draws;
    plays += o.plays;
    plainDraws += o.plainDraws;
    plainPlays += o.plainPlays;
    points += o.points;
    firstRounds += o.firstRounds;
    for (var s = 0; s < sim.stages.length; s++) {
      stageDraws[s] += o.stageDraws[s];
      stagePlays[s] += o.stagePlays[s];
      stagePoints[s] += o.stagePoints[s];
      stagePlainDraws[s] += o.stagePlainDraws[s];
      stagePlainPlays[s] += o.stagePlainPlays[s];
      stagePlainPoints[s] += o.stagePlainPoints[s];
    }
  }
}

/// Prints one line per shop letter and one per price tier, from [games]
/// games between bots of every shop style (picked at random) who spell at
/// [skill].
///
/// - bought by: share of players who bought the letter before the game
///   ended; copies: how many each of them bought; Silver, Gold: share of
///   them who forged one; first: the average round of their first copy.
/// - played: of the turns a tile of the letter was in the hand, the share
///   in which it was in the word played ("plain": tiles not forged only).
/// - points: what the tile added to the word, counted without items: the
///   word's score minus the same word with a starting tile in its place.
///   Per play, per draw (a tile in the hand for one turn) and per coin
///   paid for the letter.
///
/// Points per draw is the payoff of one place in the hand; points per coin
/// also depends on when the letter can be bought (a late letter has fewer
/// rounds left to earn).
///
/// Later rounds have larger hands, longer words and more Silver and Gold
/// tiles, and dear letters are only owned late, so the whole-game figures
/// flatter them. Two more tables take the round out:
/// - "Same rounds": each letter's figures from round [_sameFromRound] on,
///   with every stage of the game counted in the same proportion for every
///   letter (the proportion of all bought tiles drawn in that stage), for
///   plain tiles alone and for every tile.
/// - "By rounds": each price tier, stage by stage.
void letterReport(
    Tuning t, int games, int seed, String skill, List<String> sets) {
  final spelling = sim.parseSkill(skill);
  final recs = sim.run(t, games, seed, _letterRounds, [spelling, spelling]);
  final tally = {
    for (final r in t.rarities)
      for (final l in r.letters.split('')) l: _LetterTally(),
  };
  int score(List<Tile> tiles, String word) =>
      scoreWord(tiles, word, t, items: const {}).total;
  int stageOf(int round) =>
      sim.stages.indexWhere((x) => round >= x.$1 && round <= x.$2);
  final lengths = <int>[];
  var players = 0;
  for (final rec in recs) {
    final end = sim.endOf(rec, t, t.startingHp);
    if (end == null) continue;
    lengths.add(end.$1);
    for (var seat = 0; seat < 2; seat++) {
      players++;
      final s = rec.stats[seat];
      for (final e in s.lettersBought.entries) {
        if (e.value > end.$1) continue;
        tally[e.key]!.buyers++;
        tally[e.key]!.firstRounds += e.value;
      }
      for (final e in s.firstSilver.entries) {
        if (e.value <= end.$1) tally[e.key]!.silver++;
      }
      for (final e in s.firstGold.entries) {
        if (e.value <= end.$1) tally[e.key]!.gold++;
      }
      for (final (round, letter, coins) in s.letterBuys) {
        if (round > end.$1) continue;
        tally[letter]!.copies++;
        tally[letter]!.coins += coins;
      }
      for (final (round, letter, star) in s.drawn) {
        if (round > end.$1) continue;
        final l = tally[letter]!, st = stageOf(round);
        l.draws++;
        l.stageDraws[st]++;
        if (star == 0) {
          l.plainDraws++;
          l.stagePlainDraws[st]++;
        }
      }
      for (final r in rec.history) {
        if (r.round > end.$1) continue;
        final b = r.scores[seat];
        if (b.isPass) continue;
        final bare = [for (final x in b.tiles) x.copy()..items.clear()];
        final whole = score(bare, b.word);
        for (var i = 0; i < bare.length; i++) {
          final x = bare[i];
          if (x.isStarter) continue;
          final l = tally[x.letter]!, st = stageOf(r.round);
          final added = whole -
              score([
                for (var j = 0; j < bare.length; j++)
                  j == i
                      ? Tile(id: x.id, letter: x.letter, kind: TileKind.starter)
                      : bare[j]
              ], b.word);
          l.plays++;
          l.points += added;
          l.stagePlays[st]++;
          l.stagePoints[st] += added;
          if (x.star == 0) {
            l.plainPlays++;
            l.stagePlainPlays[st]++;
            l.stagePlainPoints[st] += added;
          }
        }
      }
    }
  }

  String per(num n, num d, [int digits = 1]) =>
      d == 0 ? '-' : (n / d).toStringAsFixed(digits);
  String share(num n, num d) => d == 0 ? '-' : '${(100 * n / d).round()}%';
  const columns = [
    ('', 8),
    ('price', 6),
    ('points', 7),
    ('bought by', 10),
    ('copies', 7),
    ('Silver', 7),
    ('Gold', 6),
    ('first', 6),
    ('played', 7),
    ('plain', 6),
    ('per play', 9),
    ('per draw', 9),
    ('per coin', 9),
  ];
  String line(List<String> cells) => '  ${[
        for (final (i, c) in cells.indexed)
          i == 0 ? c.padRight(columns[i].$2) : c.padLeft(columns[i].$2)
      ].join()}';
  List<String> cells(String name, String price, String value, _LetterTally l,
          int owners) =>
      [
        name,
        price,
        value,
        share(l.buyers, owners),
        per(l.copies, l.buyers),
        share(l.silver, l.buyers),
        share(l.gold, l.buyers),
        per(l.firstRounds, l.buyers),
        share(l.plays, l.draws),
        share(l.plainPlays, l.plainDraws),
        per(l.points, l.plays),
        per(l.points, l.draws, 2),
        per(l.points, l.coins, 2),
      ];

  print('Forgeword letter values: $games games, seed $seed, $skill spellers, '
      'every shop style, random drafts'
      '${sets.isEmpty ? '' : '  (${sets.join('  ')})'}');
  print('Median game ${sim.median(lengths..sort())} rounds, $players '
      'players. "played": share of the turns a tile was in the hand that it '
      'was in the word. Points: added to the word, without items.');
  print('');
  print(line([for (final c in columns) c.$1]));
  for (final r in t.rarities) {
    for (final l in r.letters.split('')) {
      print(line(cells(l, '${r.cost}', '${r.baseValue}', tally[l]!, players)));
    }
  }
  print('');
  for (final r in t.rarities) {
    final sum = _LetterTally();
    for (final l in r.letters.split('')) {
      sum.add(tally[l]!);
    }
    // "bought by" for a tier: the average over its letters.
    print(line(cells('${r.cost}-coin', '${r.cost}', '${r.baseValue}', sum,
        players * r.letters.length)));
  }

  // The same rounds for every letter: each stage from [_sameFromRound] on
  // weighs as much as its share of all bought tiles drawn.
  final all = _LetterTally();
  for (final l in tally.values) {
    all.add(l);
  }
  final weights = [
    for (final (i, s) in sim.stages.indexed)
      s.$1 >= _sameFromRound ? all.stageDraws[i] : 0,
  ];
  String same(List<int> n, List<int> d, {bool percent = false}) {
    var sum = 0.0, weight = 0;
    for (var s = 0; s < weights.length; s++) {
      if (weights[s] == 0 || d[s] == 0) continue;
      sum += weights[s] * n[s] / d[s];
      weight += weights[s];
    }
    if (weight == 0) return '-';
    return percent
        ? '${(100 * sum / weight).round()}%'
        : (sum / weight).toStringAsFixed(2);
  }

  const sameColumns = [
    ('', 8),
    ('price', 6),
    ('points', 7),
    ('plain: played', 15),
    ('per play', 9),
    ('per draw', 9),
    ('all: played', 13),
    ('per play', 9),
    ('per draw', 9),
  ];
  String sameLine(List<String> cells) => '  ${[
        for (final (i, c) in cells.indexed)
          i == 0 ? c.padRight(sameColumns[i].$2) : c.padLeft(sameColumns[i].$2)
      ].join()}';
  List<String> sameCells(String name, RarityDef r, _LetterTally l) => [
        name,
        '${r.cost}',
        '${r.baseValue}',
        same(l.stagePlainPlays, l.stagePlainDraws, percent: true),
        same(l.stagePlainPoints, l.stagePlainPlays),
        same(l.stagePlainPoints, l.stagePlainDraws),
        same(l.stagePlays, l.stageDraws, percent: true),
        same(l.stagePoints, l.stagePlays),
        same(l.stagePoints, l.stageDraws),
      ];
  final tiers = [
    for (final r in t.rarities)
      (r, _LetterTally()..addAll([for (final l in r.letters.split('')) tally[l]!])),
  ];
  print('');
  print('Same rounds for every letter: from round $_sameFromRound, each '
      'stage of the game counted in the same proportion for every letter. '
      '"plain": tiles not forged.');
  print('');
  print(sameLine([for (final c in sameColumns) c.$1]));
  for (final r in t.rarities) {
    for (final l in r.letters.split('')) {
      print(sameLine(sameCells(l, r, tally[l]!)));
    }
  }
  print('');
  for (final (r, sum) in tiers) {
    print(sameLine(sameCells('${r.cost}-coin', r, sum)));
  }

  print('');
  print('By rounds: played when drawn / points per draw, plain tiles '
      '(every tile in brackets).');
  print('');
  const stageWidth = 26;
  print('  ${''.padRight(8)}${[
    for (final s in sim.stages)
      'rounds ${sim.stageName(s.$1, s.$2)}'.padLeft(stageWidth)
  ].join()}');
  for (final (r, sum) in tiers) {
    print('  ${'${r.cost}-coin'.padRight(8)}${[
      for (var s = 0; s < sim.stages.length; s++)
        (sum.stagePlainDraws[s] < _fewDraws
                ? '-'
                : '${share(sum.stagePlainPlays[s], sum.stagePlainDraws[s])} / '
                    '${per(sum.stagePlainPoints[s], sum.stagePlainDraws[s])} '
                    '(${share(sum.stagePlays[s], sum.stageDraws[s])} / '
                    '${per(sum.stagePoints[s], sum.stageDraws[s])})')
            .padLeft(stageWidth)
    ].join()}');
  }
}

/// The first round of the "same rounds" table: from here every price tier
/// is in the shop often enough to compare.
const _sameFromRound = 7;

/// A stage with fewer draws than this shows no figure.
const _fewDraws = 200;

/// How many rounds a game of [letterReport] is played for (long enough that
/// every game ends before it for any HP in use).
const _letterRounds = 30;

/// The enabled items of [path], with each `id.param=value` of [sets] applied.
List<ItemDef> _items(String path, List<String> sets) {
  final json = jsonDecode(File(path).readAsStringSync()) as List;
  for (final s in sets) {
    final eq = s.indexOf('='), dot = s.indexOf('.');
    if (eq < 0 || dot < 0 || dot > eq) {
      throw FormatException('--item needs id.param=value: $s');
    }
    final id = s.substring(0, dot), key = s.substring(dot + 1, eq);
    final item = json.firstWhere((e) => (e as Map)['id'] == id,
        orElse: () => throw FormatException('--item: no item "$id"')) as Map;
    if (key == 'enabled') {
      item['enabled'] = jsonDecode(s.substring(eq + 1));
    } else {
      (item['params'] as Map)[key] = jsonDecode(s.substring(eq + 1));
    }
  }
  return parseItems(json);
}
