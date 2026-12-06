// What letters and items are worth per coin, between two computer players
// who shop well (the patient style) and draft the best items.
//
// Run from the project folder:
//
//   dart run tool/item_value.dart [--games 600] [--seed 1] [--skill strong]
//       [--tuning assets/config/tuning.json] [--set key=value ...]
//       [--items assets/config/items.json] [--item id.param=value ...]
//
// --skill, --set as in tool/simulate.dart. --item changes one number of one
//   item for this run, such as --item serif.amount=3.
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
