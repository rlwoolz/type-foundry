import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:type_foundry/engine/game_engine.dart';
import 'package:type_foundry/engine/game_state.dart';
import 'package:type_foundry/engine/item.dart';
import 'package:type_foundry/engine/merge.dart';
import 'package:type_foundry/engine/player_state.dart';
import 'package:type_foundry/engine/rng.dart';
import 'package:type_foundry/engine/scoring.dart';
import 'package:type_foundry/engine/tile.dart';
import 'package:type_foundry/engine/tuning.dart';

import 'test_helpers.dart';

/// Ids for tiles made by the tests, clear of the game's own.
var _nextId = 100000;

Tile _tile(String letter, Tuning t, {List<String> items = const []}) =>
    shopTile(_nextId++, letter, t)..items.addAll(items);

/// Engine with the real items, in the active player's spell phase, with
/// [hand] as their whole hand.
GameEngine _spelling(List<Tile> Function(Tuning t) hand, {int seed = 42}) {
  final e = newEngine(seed: seed, items: loadItems(all: true));
  toSpell(e);
  final p = e.state.activePlayer;
  p.discard.addAll(p.hand);
  p.hand
    ..clear()
    ..addAll(hand(e.t));
  return e;
}

/// Ids of [tiles] in [p]'s hand, by letter, in the order given.
List<int> _ids(PlayerState p, String letters) {
  final pool = List.of(p.hand);
  return [
    for (final ch in letters.split(''))
      pool.removeAt(pool.indexWhere((x) => x.letter == ch)).id,
  ];
}

/// Both players pass this round: the showdown is a tie.
void _passRound(GameEngine e) {
  for (var i = 0; i < 2; i++) {
    toSpell(e);
    e.pass();
  }
}

void main() {
  final t = loadTuning();
  final book = itemsById(loadItems(all: true));

  group('scoring with items', () {
    test('an item that adds points adds more on a Silver or Gold tile', () {
      expect(t.flatItemsScaleWithStar, isTrue);
      final serif = book['serif']!.number('amount');
      final cons = book['consonance']!.number('amount');
      for (final star in [0, 1, 2]) {
        final times = t.stars[star].valueMultiplier;
        // T(2), A with Serif at this star, B(3): Serif adds to T and B.
        final a = shopTile(_nextId++, 'A', t, star: star)..items.add('serif');
        final b = scoreWord([_tile('T', t), a, _tile('B', t)], 'TAB', t,
            items: book);
        expect(b.tileValues,
            [2 + serif * times, a.baseValue(t), 3 + serif * times],
            reason: 'star $star');
        expect(
            b.steps.where((s) => s.kind == ScoreStepKind.tileFlat).map(
                (s) => s.amount),
            [serif * times, serif * times]);
        // Consonance: per consonant, times the star of its own tile.
        final c = shopTile(_nextId++, 'A', t, star: star)
          ..items.add('consonance');
        final w = scoreWord([_tile('T', t), c, _tile('B', t)], 'TAB', t,
            items: book);
        expect(w.total, 2 + c.baseValue(t) + 3 + 2 * cons * times,
            reason: 'star $star');
      }
      // With the rule off, the same on every star.
      final off =
          Tuning.fromJson({...t.toJson(), 'flatItemsScaleWithStar': false});
      final gold = shopTile(_nextId++, 'A', off, star: 2)..items.add('serif');
      final plain = scoreWord([_tile('T', off), gold, _tile('B', off)], 'TAB',
          off,
          items: book);
      expect(plain.tileValues, [2 + serif, gold.baseValue(off), 3 + serif]);
    });

    test('Serif next to Double Strike: flat first, then multiply', () {
      // A(2) with Serif, B(3) with Double Strike, C(3).
      final tiles = [
        _tile('A', t, items: ['serif']),
        _tile('B', t, items: ['double_strike']),
        _tile('C', t),
      ];
      final b = scoreWord(tiles, 'ABC', t, items: book);
      final serif = book['serif']!.number('amount');
      final ds = book['double_strike']!.number('factor');
      expect(b.tileValues, [2, (3 + serif) * ds, 3]);
      expect(b.total, 2 + (3 + serif) * ds + 3);
      // B's steps: Serif's bonus, then the multiplier, then the tile.
      final bSteps = b.steps.where((s) => s.tileIndex == 1).toList();
      expect(bSteps.map((s) => s.kind), [
        ScoreStepKind.tileFlat,
        ScoreStepKind.tileMultiplier,
        ScoreStepKind.tile,
      ]);
    });

    test('Arrow multiplies the tile to its right, after that tile\'s own items',
        () {
      // A(2) with Arrow, K(6) with Double Strike, T(2) with Arrow (last).
      final tiles = [
        _tile('A', t, items: ['arrow']),
        _tile('K', t, items: ['double_strike']),
        _tile('T', t, items: ['arrow']),
      ];
      final b = scoreWord(tiles, 'AKT', t, items: book);
      final arrow = book['arrow']!.number('factor');
      final ds = book['double_strike']!.number('factor');
      expect(b.tileValues, [2, 6 * ds * arrow, 2]);
      final kSteps = b.steps.where((s) => s.tileIndex == 1).toList();
      expect([for (final s in kSteps) s.itemId], ['double_strike', 'arrow', null]);
      // The Arrow on the last letter has nothing to its right.
      expect(b.steps.where((s) => s.tileIndex == 2).length, 1);
    });

    test('Capital multiplies with the length bonus, only as first letter', () {
      final five = t.lengthMultiplierFor(5);
      final capital = book['capital']!.number('factor');
      List<Tile> word(int capitalAt) => [
            for (var i = 0; i < 5; i++)
              _tile('E', t, items: i == capitalAt ? ['capital'] : []),
          ];
      expect(scoreWord(word(0), 'EEEEE', t, items: book).total,
          (2 * 5 * five * capital).round());
      expect(scoreWord(word(1), 'EEEEE', t, items: book).total,
          (2 * 5 * five).round());
    });

    test('Long Tail adds per letter beyond its count, before multipliers', () {
      final d = book['long_tail']!;
      final tiles = [
        _tile('E', t, items: ['long_tail']),
        for (var i = 0; i < 5; i++) _tile('E', t),
      ];
      final bonus = (6 - d.number('beyond')) * d.number('amount');
      expect(scoreWord(tiles, 'EEEEEE', t, items: book).total,
          ((12 + bonus) * t.lengthMultiplierFor(6)).round());
      // Too short for a bonus.
      expect(scoreWord(tiles.take(3).toList(), 'EEE', t, items: book).total, 6);
    });

    test('Lucky only rolls at the showdown (with an rng)', () {
      const always = ItemDef(
          id: 'sure',
          effect: EffectKind.chanceTileMultiplier,
          params: {'oneIn': 1, 'factor': 3},
          enabled: true);
      final defs = {...book, 'sure': always};
      final tiles = [_tile('K', t, items: ['sure']), _tile('A', t), _tile('T', t)];
      expect(scoreWord(tiles, 'KAT', t, items: defs).total, 6 + 2 + 2);
      expect(scoreWord(tiles, 'KAT', t, items: defs, rng: Rng(1)).total,
          6 * 3 + 2 + 2);
      expect(hasChanceItems(tiles, defs), isTrue);
    });

    test('Lucky hits about 1 time in oneIn', () {
      final d = book['lucky']!;
      final rng = Rng(9);
      final tiles = [_tile('K', t, items: ['lucky']), _tile('A', t), _tile('T', t)];
      const n = 3000;
      var hits = 0;
      for (var i = 0; i < n; i++) {
        final b = scoreWord(tiles, 'KAT', t, items: book, rng: rng);
        if (b.tileValues.first != 6) hits++;
      }
      expect(hits / n, closeTo(1 / d.number('oneIn'), 0.03));
    });
  });

  group('items added in December 2026', () {
    num f(String id, String key) => book[id]!.number(key);

    test('Full Stop multiplies the word only as the last letter', () {
      final x = f('full_stop', 'factor');
      List<Tile> cat(int at) => [
            for (final (i, l) in ['C', 'A', 'T'].indexed)
              _tile(l, t, items: [if (i == at) 'full_stop']),
          ];
      expect(scoreWord(cat(2), 'CAT', t, items: book).total, (7 * x).round());
      expect(scoreWord(cat(0), 'CAT', t, items: book).total, 7);
    });

    test('Twin multiplies its tile when its letter is in the word twice', () {
      final x = f('twin', 'factor');
      // E(2) with Twin, E(2), L(2): the pair is there.
      final eel = [_tile('E', t, items: ['twin']), _tile('E', t), _tile('L', t)];
      expect(scoreWord(eel, 'EEL', t, items: book).tileValues, [2 * x, 2, 2]);
      // E with Twin, L, K: no pair.
      final elk = [_tile('E', t, items: ['twin']), _tile('L', t), _tile('K', t)];
      expect(scoreWord(elk, 'ELK', t, items: book).total, 2 + 2 + 6);
      // A starter counts as the other copy.
      final tee = [
        _tile('T', t),
        _tile('E', t, items: ['twin']),
        Tile(id: _nextId++, letter: 'E', kind: TileKind.starter, rarity: -1),
      ];
      expect(scoreWord(tee, 'TEE', t, items: book).tileValues[1], 2 * x);
    });

    test('Pair adds to its tile and Ditto multiplies the word, on a pair', () {
      List<Tile> tiles(String letters, String id) => [
            _tile(letters[0], t, items: [id]),
            for (final l in letters.substring(1).split('')) _tile(l, t),
          ];
      final pair = f('pair', 'amount'), ditto = f('ditto', 'factor');
      expect(scoreWord(tiles('EEL', 'pair'), 'EEL', t, items: book).tileValues,
          [2 + pair, 2, 2]);
      expect(scoreWord(tiles('EEL', 'ditto'), 'EEL', t, items: book).total,
          (6 * ditto).round());
      // No pair, no bonus.
      expect(scoreWord(tiles('ELK', 'pair'), 'ELK', t, items: book).total, 10);
      expect(scoreWord(tiles('ELK', 'ditto'), 'ELK', t, items: book).total, 10);
    });

    test('Bridge multiplies a tile with a vowel on each side', () {
      final x = f('bridge', 'factor');
      List<Tile> tiles(String letters) => [
            for (final l in letters.split(''))
              _tile(l, t, items: [if (l == 'B') 'bridge']),
          ];
      expect(scoreWord(tiles('ABE'), 'ABE', t, items: book).tileValues,
          [2, 3 * x, 2]);
      expect(scoreWord(tiles('ABT'), 'ABT', t, items: book).total, 7);
      expect(scoreWord(tiles('BAT'), 'BAT', t, items: book).total, 7);
    });

    test('Short Hand multiplies short words only', () {
      final x = f('short_hand', 'factor');
      final max = f('short_hand', 'maxLength').toInt();
      List<Tile> word(int n) => [
            _tile('E', t, items: ['short_hand']),
            for (var i = 1; i < n; i++) _tile('E', t),
          ];
      expect(scoreWord(word(max), 'E' * max, t, items: book).total,
          (2 * max * t.lengthMultiplierFor(max) * x).round());
      expect(scoreWord(word(max + 1), 'E' * (max + 1), t, items: book).total,
          (2 * (max + 1) * t.lengthMultiplierFor(max + 1)).round());
    });

    test('Ligature adds the values of both neighbours, before items', () {
      // A(2) with Ligature (id mirror) between K(6, with Double Strike)
      // and T(2).
      final tiles = [
        _tile('K', t, items: ['double_strike']),
        _tile('A', t, items: ['mirror']),
        _tile('T', t),
      ];
      final b = scoreWord(tiles, 'KAT', t, items: book);
      expect(b.tileValues[1], 2 + 6 + 2);
      // One step for both neighbours.
      final steps = b.steps.where((s) => s.itemId == 'mirror').toList();
      expect(steps.length, 1);
      expect([steps.single.kind, steps.single.amount, steps.single.tileIndex],
          [ScoreStepKind.tileFlat, 6 + 2, 1]);
      // A starting tile beside it counts with its 1 point.
      final starter =
          Tile(id: _nextId++, letter: 'T', kind: TileKind.starter, rarity: -1);
      expect(
          scoreWord([tiles[0], tiles[1], starter], 'KAT', t, items: book)
              .tileValues[1],
          2 + 6 + t.starterValue);
      // At the end of a word it has one neighbour, and the tile's own
      // multipliers multiply the sum.
      final top = [
        _tile('K', t, items: ['mirror', 'double_strike']),
        _tile('A', t),
        _tile('T', t),
      ];
      expect(scoreWord(top, 'KAT', t, items: book).tileValues[0], (6 + 2) * 2);
      // It does not grow with its own tile's star: the neighbour's number
      // already has that tile's star in it.
      final silver = [
        shopTile(_nextId++, 'A', t, star: 1)..items.add('mirror'),
        _tile('K', t),
        _tile('T', t),
      ];
      expect(scoreWord(silver, 'AKT', t, items: book).tileValues[0], 6 + 6);
    });

    test('the first Ligature (Mirror) adds its best neighbour only', () {
      // Switched off (mirror_best); the effect still works.
      final tiles = [
        _tile('K', t, items: ['double_strike']),
        _tile('A', t, items: ['mirror_best']),
        _tile('T', t),
      ];
      final b = scoreWord(tiles, 'KAT', t, items: book);
      expect(b.tileValues[1], 2 + 6);
      final step = b.steps.firstWhere((s) => s.itemId == 'mirror_best');
      expect([step.kind, step.amount, step.tileIndex],
          [ScoreStepKind.tileFlat, 6, 1]);
    });

    test('Elementary adds to the word for each starting tile in it', () {
      final x = f('elementary', 'amount');
      Tile starter(String l) =>
          Tile(id: _nextId++, letter: l, kind: TileKind.starter, rarity: -1);
      // K(6) with Elementary, then two starting tiles.
      final kat = [
        _tile('K', t, items: ['elementary']),
        starter('A'),
        starter('T'),
      ];
      final b = scoreWord(kat, 'KAT', t, items: book);
      expect(b.total, 6 + 2 * t.starterValue + 2 * x);
      final step = b.steps.firstWhere((s) => s.itemId == 'elementary');
      expect([step.kind, step.amount, step.tileIndex],
          [ScoreStepKind.wordFlat, 2 * x, 0]);
      // Bought tiles do not count, whatever their letter.
      final bought = [
        _tile('K', t, items: ['elementary']),
        _tile('A', t),
        _tile('T', t),
      ];
      expect(scoreWord(bought, 'KAT', t, items: book).steps
          .where((s) => s.itemId == 'elementary'), isEmpty);
      // On a Silver tile it adds as many times more as the tile scores.
      final silver = [
        shopTile(_nextId++, 'K', t, star: 1)..items.add('elementary'),
        starter('A'),
        starter('T'),
      ];
      final m = t.stars[1].valueMultiplier;
      expect(scoreWord(silver, 'KAT', t, items: book).total,
          6 * m + 2 * t.starterValue + 2 * x * m);
    });

    test('the old Mirror takes the value of its best neighbour', () {
      // Switched off (mirror_copy); the effect still works.
      final tiles = [
        _tile('K', t, items: ['double_strike']),
        _tile('A', t, items: ['mirror_copy']),
        _tile('T', t),
      ];
      final b = scoreWord(tiles, 'KAT', t, items: book);
      expect(b.tileValues[1], 6);
      final step = b.steps.firstWhere((s) => s.itemId == 'mirror_copy');
      expect([step.kind, step.amount, step.tileIndex],
          [ScoreStepKind.tileFlat, 4, 1]);
      // On the best tile it changes nothing.
      final top = [
        _tile('K', t, items: ['mirror_copy']),
        _tile('A', t),
        _tile('T', t),
      ];
      expect(scoreWord(top, 'KAT', t, items: book).steps
          .where((s) => s.itemId == 'mirror_copy'), isEmpty);
    });

    test('Umlaut and Consonance count vowels and consonants; Long Tail from '
        'its count', () {
      // T E A: 2 vowels, 1 consonant, 3 letters.
      List<Tile> tea(String id) =>
          [_tile('T', t, items: [id]), _tile('E', t), _tile('A', t)];
      final b = scoreWord(tea('umlaut'), 'TEA', t, items: book);
      expect(b.total, 6 + 2 * f('umlaut', 'amount'));
      // The word bonus names the tile that holds the item.
      expect(b.steps.firstWhere((s) => s.itemId == 'umlaut').tileIndex, 0);
      expect(scoreWord(tea('consonance'), 'TEA', t, items: book).total,
          6 + f('consonance', 'amount'));
      final beyond = f('long_tail', 'beyond').toInt();
      expect(scoreWord(tea('long_tail'), 'TEA', t, items: book).total,
          6 + (3 - beyond).clamp(0, 3) * f('long_tail', 'amount'));
    });

    test('Bookmark: a played tile goes back on top of the bag', () {
      final e = _spelling((t) => [
            _tile('T', t),
            _tile('A', t),
            _tile('K', t, items: ['bookmark']),
            _tile('E', t),
            _tile('Z', t, items: ['bookmark']),
          ]);
      final p = e.state.activePlayer;
      final k = p.hand.firstWhere((x) => x.letter == 'K');
      final z = p.hand.firstWhere((x) => x.letter == 'Z');
      expect(e.submitWord(_ids(p, 'TAKE')), isNull);
      expect(p.bag.first.id, k.id);
      expect(p.discard.map((x) => x.id), isNot(contains(k.id)));
      // Not played: discarded as usual.
      expect(p.discard.map((x) => x.id), contains(z.id));
    });
  });

  group('attaching', () {
    test('to a shop tile with a free slot in any zone; locked in after', () {
      final e = newEngine(items: loadItems());
      e.beginTurn();
      final p = e.state.activePlayer;
      final inBag = _tile('K', t);
      p.bag.add(inBag);
      p.itemTray.addAll(['lucky', 'serif']);

      expect(e.attachItem('lucky', inBag.id), isNull);
      expect(inBag.items, ['lucky']);
      expect(p.itemTray, ['serif']);
      // A Lead has one slot.
      expect(e.attachItem('serif', inBag.id), Failure.noFreeSlot);
      expect(e.hasFreeSlot(inBag), isFalse);
      expect(p.itemTray, ['serif']);
    });

    test('refused for starters, missing items and outside a turn', () {
      final e = newEngine(items: loadItems());
      final p = e.state.activePlayer;
      p.itemTray.add('serif');
      final mine = _tile('K', t);
      p.discard.add(mine);
      expect(e.attachItem('serif', mine.id), Failure.wrongPhase);
      e.beginTurn();
      expect(e.attachItem('serif', p.bag.first.id), Failure.cannotHoldItems);
      expect(e.attachItem('lucky', mine.id), Failure.itemNotInTray);
      expect(e.attachItem('serif', -1), Failure.tileNotFound);
      expect(p.itemTray, ['serif']);
    });

    test('a Silver has two slots; attaching works while spelling', () {
      final e = _spelling((t) => [shopTile(_nextId++, 'K', t, star: 1)]);
      final p = e.state.activePlayer;
      p.itemTray.addAll(['lucky', 'serif', 'gilded']);
      final k = p.hand.single;
      expect(e.attachItem('lucky', k.id), isNull);
      expect(e.attachItem('serif', k.id), isNull);
      expect(e.attachItem('gilded', k.id), Failure.noFreeSlot);
    });

    test('a tile holds one of each item; forging sends a repeat back', () {
      final e = _spelling((t) => [shopTile(_nextId++, 'K', t, star: 1)]);
      final p = e.state.activePlayer;
      p.itemTray.addAll(['lucky', 'lucky', 'serif']);
      final k = p.hand.single;
      expect(e.attachItem('lucky', k.id), isNull);
      expect(e.attachRefusal('lucky', k), Failure.sameItemOnTile);
      expect(e.attachItem('lucky', k.id), Failure.sameItemOnTile);
      expect(e.attachItem('serif', k.id), isNull);
      expect(p.itemTray, ['lucky']);

      // Three Leads with Lucky, Lucky, Serif make a Silver with Lucky and
      // Serif; the second Lucky goes back to the tray.
      final leads = [
        for (final id in ['lucky', 'lucky', 'serif']) _tile('Z', t, items: [id]),
      ];
      p.itemTray.clear();
      p.bag.addAll(leads);
      final back = <ReturnedItem>[];
      final made = fuseAll(p, t, 'Z', () => _nextId++, returned: back);
      expect(made.single.items, ['lucky', 'serif']);
      expect(p.itemTray, ['lucky']);
      // It went back as a repeat, not for want of a slot.
      expect(back, [(id: 'lucky', repeat: true)]);
    });

    test('forging keeps every item; with no room, the newest goes back', () {
      // A Silver with 2 items and two Leads with 1 each: the third Lead
      // makes a second Silver and then a Gold, which has 3 slots for the
      // 4 items. [order] is the order the items were attached in.
      (Tile, List<String>) forge(List<String> order) {
        final e = newEngine(items: loadItems());
        e.beginTurn();
        final p = e.state.activePlayer;
        final silver = shopTile(_nextId++, 'K', t, star: 1);
        final leads = [for (var i = 0; i < 2; i++) shopTile(_nextId++, 'K', t)];
        p.discard.add(silver);
        p.bag.addAll(leads);
        final home = {
          'lucky': silver,
          'serif': silver,
          'capital': leads[0],
          'full_stop': leads[1],
        };
        p.itemTray.addAll(order);
        for (final id in order) {
          expect(e.attachItem(id, home[id]!.id), isNull);
        }
        p.bag.add(shopTile(_nextId++, 'K', t));
        final back = <ReturnedItem>[];
        final made = fuseAll(p, t, 'K', () => _nextId++, returned: back);
        expect([for (final x in made) x.star], [1, 2]);
        expect([for (final r in back) r.repeat], [false]);
        return (made.last, p.itemTray);
      }

      // The Silver's items first: the Lead's item attached last goes back.
      var (gold, tray) = forge(['lucky', 'serif', 'capital', 'full_stop']);
      expect(gold.items, ['lucky', 'serif', 'capital']);
      expect(tray, ['full_stop']);
      (gold, tray) = forge(['lucky', 'serif', 'full_stop', 'capital']);
      expect(gold.items, ['lucky', 'serif', 'full_stop']);
      expect(tray, ['capital']);
      // The Silver's second item attached last: that one goes back.
      (gold, tray) = forge(['capital', 'lucky', 'full_stop', 'serif']);
      expect(gold.items, ['capital', 'lucky', 'full_stop']);
      expect(tray, ['serif']);

      // Three items fit a Gold: all of them stay, the oldest first.
      final e = newEngine(items: loadItems());
      e.beginTurn();
      final p = e.state.activePlayer;
      final silver = shopTile(_nextId++, 'K', t, star: 1);
      final lead = shopTile(_nextId++, 'K', t);
      p.discard.add(silver);
      p.bag.addAll([lead, shopTile(_nextId++, 'K', t)]);
      p.itemTray.addAll(['capital', 'lucky', 'serif']);
      expect(e.attachItem('capital', lead.id), isNull);
      expect(e.attachItem('lucky', silver.id), isNull);
      expect(e.attachItem('serif', silver.id), isNull);
      p.bag.add(shopTile(_nextId++, 'K', t));
      final made = fuseAll(p, t, 'K', () => _nextId++);
      expect(made.last.items, ['capital', 'lucky', 'serif']);
      expect(p.itemTray, isEmpty);

      // A saved tile keeps the order its items were attached in.
      final again = Tile.fromJson(made.last.toJson());
      expect(again.itemTimes, made.last.itemTimes);
      expect(again.itemTimes, [1, 2, 3]);
      // A tile from an older save has no times: its items count as oldest.
      final old = Tile.fromJson(made.last.toJson()..remove('itemTimes'));
      expect([for (var i = 0; i < 3; i++) old.itemTime(i)], [0, 0, 0]);
    });

    test('with the rule off, a tile may hold repeats', () {
      final loose =
          Tuning.fromJson({...t.toJson(), 'oneOfEachItemPerTile': false});
      final e = newEngine(tuning: loose, items: loadItems());
      e.beginTurn();
      final p = e.state.activePlayer;
      final k = shopTile(_nextId++, 'K', loose, star: 1);
      p.discard.add(k);
      p.itemTray.addAll(['lucky', 'lucky']);
      expect(e.attachItem('lucky', k.id), isNull);
      expect(e.attachItem('lucky', k.id), isNull);
      expect(k.items, ['lucky', 'lucky']);
    });
  });

  group('items for sale in the shop', () {
    Tuning selling(int from) => Tuning.fromJson(
        {...t.toJson(), 'shopItemFromRound': from, 'shopItemCost': 6});

    test('none when off, and none before the round; the shop is unchanged',
        () {
      final off = newEngine(seed: 5, tuning: selling(0), items: loadItems());
      final later = newEngine(seed: 5, tuning: selling(3), items: loadItems());
      off.beginTurn();
      later.beginTurn();
      expect(off.state.activePlayer.shopItem, isNull);
      expect(later.state.activePlayer.shopItem, isNull);
      expect([for (final x in later.state.activePlayer.shop) x!.letter],
          [for (final x in off.state.activePlayer.shop) x!.letter]);
      expect(later.buyItem(), Failure.emptySlot);
    });

    test('buy one: coins down, into the tray; a reroll shows another', () {
      final e = newEngine(tuning: selling(1), items: loadItems());
      e.beginTurn();
      final p = e.state.activePlayer;
      final first = p.shopItem!;
      expect(e.reroll(), isNull);
      expect(p.shopItem, isNot(first));

      final id = p.shopItem!;
      p.coins = 5;
      expect(e.buyItem(), Failure.notEnoughCoins);
      p.coins = 10;
      expect(e.buyItem(), isNull);
      expect(p.coins, 4);
      expect(p.itemTray, [id]);
      expect(p.shopItem, isNull);
      expect(e.buyItem(), Failure.emptySlot);
    });

    test('a locked shop keeps its item; saved with the game', () {
      final e = newEngine(tuning: selling(1), items: loadItems());
      e.beginTurn();
      final p = e.state.activePlayer;
      final id = p.shopItem;
      e.toggleLock();
      final back = GameState.fromJson(Map<String, dynamic>.from(
          jsonDecode(jsonEncode(e.state.toJson())) as Map));
      expect(back.players[e.state.active].shopItem, id);
      toSpell(e);
      e.pass();
      toSpell(e);
      e.pass();
      e.continueFromShowdown();
      while (e.state.activePlayer != p) {
        toSpell(e);
        e.pass();
      }
      e.beginTurn();
      expect(p.shopItem, id);
    });

    test('a locked shop offers a new item if its item was bought', () {
      final e = newEngine(tuning: selling(1), items: loadItems());
      e.beginTurn();
      final p = e.state.activePlayer;
      p.coins = 100;
      final letters = p.shop.map((x) => x?.id).toList();
      expect(e.buyItem(), isNull);
      expect(p.shopItem, isNull);
      e.toggleLock();
      toSpell(e);
      e.pass();
      toSpell(e);
      e.pass();
      e.continueFromShowdown();
      while (e.state.activePlayer != p) {
        toSpell(e);
        e.pass();
      }
      e.beginTurn();
      expect(p.shopItem, isNotNull);
      expect(p.shop.map((x) => x?.id).toList(), letters);
    });
  });

  group('selling an item from the tray', () {
    Tuning selling() =>
        Tuning.fromJson({...t.toJson(), 'shopItemFromRound': 1});

    /// Plays on until [me] is in their shop again.
    void toNextShop(GameEngine e, int me) {
      e.endShop();
      e.pass();
      while (!(e.state.phase == Phase.shop && e.state.active == me)) {
        if (e.state.phase == Phase.showdown) {
          e.continueFromShowdown();
        } else if (e.state.phase == Phase.handoff) {
          e.beginTurn();
        } else if (e.state.phase == Phase.shop) {
          e.endShop();
        } else {
          e.pass();
        }
      }
    }

    test('an item in the tray sells for half the shop price, rounded down',
        () {
      expect(t.sellRefund, 0.5);
      expect(t.shopItemCost, 7);
      expect(t.itemSellValue(boughtThisTurn: false), 3);
      expect(t.itemSellValue(boughtThisTurn: true), 7);
      final e = newEngine(items: loadItems());
      e.beginTurn();
      final p = e.state.activePlayer;
      // Two items from a draft, one of them twice.
      p.itemTray.addAll(['lucky', 'serif', 'lucky']);
      final coins = p.coins;
      expect(e.itemSellValue('lucky'), 3);
      expect(e.sellItem('lucky'), isNull);
      expect(p.coins, coins + 3);
      // One of the two is gone; the rest keep their order.
      expect(p.itemTray, ['serif', 'lucky']);
      expect(e.sellItem('capital'), Failure.itemNotInTray);
      expect(p.coins, coins + 3);
    });

    test('an item bought this turn sells for the full price until the draw',
        () {
      final e = newEngine(tuning: selling(), items: loadItems());
      final me = e.state.active;
      e.beginTurn();
      final p = e.state.activePlayer;
      p.coins = 20;
      final id = p.shopItem!;
      expect(e.buyItem(), isNull);
      expect(p.coins, 20 - t.shopItemCost);
      expect(e.boughtItemThisTurn(id), isTrue);
      expect(e.itemSellValue(id), t.shopItemCost);
      // Saved with the game.
      final back = GameState.fromJson(Map<String, dynamic>.from(
          jsonDecode(jsonEncode(e.state.toJson())) as Map));
      expect(back.players[me].itemsBoughtThisTurn, [id]);

      // Sold back in the same turn: every coin returns, once.
      expect(e.sellItem(id), isNull);
      expect(p.coins, 20);
      expect(p.itemTray, isEmpty);
      expect(e.boughtItemThisTurn(id), isFalse);
      // The shop does not offer it again this turn.
      expect(p.shopItem, isNull);
    });

    test('kept past the draw, a bought item sells for half like any other',
        () {
      final e = newEngine(tuning: selling(), items: loadItems());
      final me = e.state.active;
      e.beginTurn();
      final p = e.state.activePlayer;
      p.coins = 20;
      final id = p.shopItem!;
      e.buyItem();
      toNextShop(e, me);
      expect(p.itemTray, contains(id));
      expect(p.itemsBoughtThisTurn, isEmpty);
      expect(e.itemSellValue(id), t.itemSellValue(boughtThisTurn: false));
      final coins = p.coins;
      expect(e.sellItem(id), isNull);
      expect(p.coins, coins + t.itemSellValue(boughtThisTurn: false));
    });

    test('only in the shop, and only from the tray', () {
      final e = newEngine(items: loadItems());
      e.beginTurn();
      final p = e.state.activePlayer;
      final k = shopTile(900, 'K', t);
      p.bag.insert(0, k);
      p.itemTray.addAll(['lucky', 'serif']);
      expect(e.attachItem('lucky', k.id), isNull);
      // An item on a tile is not in the tray: it cannot be sold.
      expect(e.sellItem('lucky'), Failure.itemNotInTray);
      // Selling the tile sends its item back to the tray, where it sells.
      expect(e.sell(k.id), isNull);
      expect(p.itemTray, ['serif', 'lucky']);
      final coins = p.coins;
      expect(e.sellItem('lucky'), isNull);
      expect(p.coins, coins + 3);
      // Not while spelling.
      e.endShop();
      expect(e.sellItem('serif'), Failure.wrongPhase);
      expect(p.itemTray, ['serif']);
    });

    test('a save from before items could be sold still loads', () {
      final e = newEngine(items: loadItems());
      e.beginTurn();
      final json = Map<String, dynamic>.from(
          jsonDecode(jsonEncode(e.state.toJson())) as Map);
      for (final p in json['players'] as List) {
        expect((p as Map).containsKey('itemsBoughtThisTurn'), isFalse);
      }
      expect(GameState.fromJson(json).players.first.itemsBoughtThisTurn,
          isEmpty);
    });
  });

  group('when-played items', () {
    test('Full Stop and Gilded pay coins at the showdown', () {
      final e = _spelling((t) => [
            _tile('T', t, items: ['gilded']),
            _tile('E', t),
            _tile('A', t, items: ['full_stop_coins']),
          ]);
      final a = e.state.active;
      final p = e.state.activePlayer;
      expect(e.submitWord(_ids(p, 'TEA')), isNull);
      final base = e.incomeFor(p, isLoser: false);
      toSpell(e);
      e.pass();
      final r = e.state.lastResult!;
      expect(r.winner, a);
      expect(r.income[a],
          base + book['gilded']!.number('coins') + book['full_stop_coins']!.number('coins'));
      expect(r.incomeParts![a].fromItems,
          book['gilded']!.number('coins') + book['full_stop_coins']!.number('coins'));
    });

    test('Full Stop pays nothing when not last', () {
      final e = _spelling((t) => [
            _tile('A', t, items: ['full_stop_coins']),
            _tile('T', t),
            _tile('E', t),
          ]);
      final a = e.state.active;
      final p = e.state.activePlayer;
      e.submitWord(_ids(p, 'ATE'));
      final base = e.incomeFor(p, isLoser: false);
      toSpell(e);
      e.pass();
      expect(e.state.lastResult!.income[a], base);
    });

    test('Spinner, Magnet and Blotter set up the next turn', () {
      final e = _spelling((t) => [
            _tile('T', t, items: ['spinner']),
            _tile('E', t, items: ['magnet']),
            _tile('A', t, items: ['blotter']),
            _tile('N', t, items: ['magnet']),
          ]);
      final p = e.state.activePlayer;
      e.submitWord(_ids(p, 'ANTE'));
      toSpell(e);
      e.pass();
      expect(p.freeRerolls, book['spinner']!.number('count'));
      // Two Magnets: each adds its own tile.
      expect(p.extraDraw, 2 * book['magnet']!.number('count'));
      expect(e.drawCountOf(p), t.handSize + 2);
      expect(e.extraDrawLost(p), 0);
      expect(p.swaps, book['blotter']!.number('count'));
    });

    test('free rerolls are used first and expire when the shop ends', () {
      final e = newEngine(items: loadItems());
      e.beginTurn();
      final p = e.state.activePlayer;
      p.freeRerolls = 2;
      final coins = p.coins;
      expect(e.reroll(), isNull);
      expect(p.coins, coins);
      expect(p.freeRerolls, 1);
      e.endShop();
      expect(p.freeRerolls, 0);
    });

    test('extra draws add tiles to the next hand, once', () {
      final e = newEngine(items: loadItems());
      e.beginTurn();
      final p = e.state.activePlayer;
      p.extraDraw = 2;
      e.endShop();
      expect(p.hand.length, t.handSize + 2);
      expect(p.extraDraw, 0);
    });

    test('a player never draws more than the most tiles allowed', () {
      // Tile draw and extra tiles together stop at maxDraw.
      expect(t.drawCountFor(t.handSize, 0), t.handSize);
      expect(t.drawCountFor(t.handSize, 1), t.handSize + 1);
      expect(t.drawCountFor(t.maxHandSize, 3), t.maxDraw);
      expect(t.drawCountFor(t.handSize, 99), t.maxDraw);

      final e = newEngine(items: loadItems());
      e.beginTurn();
      final p = e.state.activePlayer;
      // Plenty of tiles to draw, and more extra tiles than fit.
      for (var i = 0; i < t.maxDraw; i++) {
        p.bag.add(_tile('E', t));
      }
      p.extraDraw = t.maxDraw;
      expect(e.drawCountOf(p), t.maxDraw);
      expect(e.extraDrawLost(p), t.maxDraw - (t.maxDraw - e.handSizeOf(p)));
      e.endShop();
      expect(p.hand.length, t.maxDraw);
      expect(p.extraDraw, 0);
    });

    test('a swap discards a hand tile and draws a different one', () {
      final e = newEngine(items: loadItems());
      toSpell(e);
      final p = e.state.activePlayer;
      expect(e.swapTile(p.hand.first.id), Failure.noSwapsLeft);
      p.swaps = 1;
      final out = p.hand.first;
      final size = p.hand.length;
      expect(e.swapTile(out.id), isNull);
      expect(p.hand.length, size);
      expect(p.hand.contains(out), isFalse);
      expect(p.discard.contains(out), isTrue);
      expect(p.swaps, 0);
    });

    test('unused swaps expire when the word is locked in', () {
      final e = newEngine(items: loadItems());
      toSpell(e);
      final p = e.state.activePlayer;
      p.swaps = 1;
      e.pass();
      expect(p.swaps, 0);
    });

    test('Anchor keeps an unused tile in hand; it counts toward the next hand',
        () {
      final e = _spelling((t) => [
            _tile('T', t),
            _tile('E', t),
            _tile('A', t),
            _tile('K', t, items: ['anchor']),
            _tile('Z', t),
          ]);
      final p = e.state.activePlayer;
      final k = p.hand.firstWhere((x) => x.letter == 'K');
      e.submitWord(_ids(p, 'TEA'));
      expect(p.hand, [k]);
      expect(p.discard.any((x) => x.letter == 'Z'), isTrue);

      // Next turn the hand fills up to hand size, K included.
      toSpell(e);
      e.pass();
      e.continueFromShowdown();
      while (e.state.activePlayer != p) {
        toSpell(e);
        e.pass();
      }
      toSpell(e);
      expect(p.hand.length, t.handSize);
      expect(p.hand.contains(k), isTrue);
    });

    test('a played Anchor tile goes to the discard as usual', () {
      final e = _spelling((t) => [
            _tile('T', t, items: ['anchor']),
            _tile('E', t),
            _tile('A', t),
          ]);
      final p = e.state.activePlayer;
      e.submitWord(_ids(p, 'TEA'));
      expect(p.hand, isEmpty);
    });

    test('a passed turn keeps every Anchor tile', () {
      final e = _spelling((t) => [_tile('K', t, items: ['anchor']), _tile('Z', t)]);
      final p = e.state.activePlayer;
      e.pass();
      expect(p.hand.map((x) => x.letter), ['K']);
    });
  });

  group('Chameleon', () {
    test('plays as a vowel and scores its own value', () {
      final e = _spelling((t) => [
            _tile('T', t),
            _tile('E', t),
            _tile('K', t, items: ['chameleon']),
          ]);
      final p = e.state.activePlayer;
      final k = p.hand.firstWhere((x) => x.letter == 'K');
      expect(e.wildLetters(k), 'AEIOU');
      final ids = [..._ids(p, 'TE'), k.id];

      final check = e.checkWord(ids, playAs: {k.id: 'A'});
      expect(check.status, WordStatus.ok);
      expect(check.word, 'TEA');
      expect(check.preview!.tileValues.last, 6);

      expect(e.submitWord(ids, playAs: {k.id: 'B'}), Failure.cannotPlayAs);
      expect(e.submitWord(ids, playAs: {k.id: 'A'}), isNull);
      expect(p.submission!.word, 'TEA');
    });

    test('other tiles cannot be played as another letter', () {
      final e = _spelling((t) => [_tile('T', t), _tile('E', t), _tile('K', t)]);
      final p = e.state.activePlayer;
      final k = p.hand.firstWhere((x) => x.letter == 'K');
      expect(e.wildLetters(k), '');
      expect(e.submitWord([..._ids(p, 'TE'), k.id], playAs: {k.id: 'A'}),
          Failure.cannotPlayAs);
    });
  });

  group('draft', () {
    test('after a draft round: lower HP picks first, then the next round', () {
      final e = newEngine(items: loadItems());
      final first = t.draftRounds.first;
      for (var round = 1; round < first; round++) {
        _passRound(e);
        expect(e.continueFromShowdown(), isNull);
        expect(e.state.phase, Phase.handoff);
      }
      _passRound(e);
      e.state.players[1].hp -= 3;
      expect(e.continueFromShowdown(), isNull);

      expect(e.state.phase, Phase.draft);
      final d = e.state.draft!;
      expect(d.offers.length, t.draftSize);
      expect(d.offers.toSet().length, t.draftSize);
      expect(d.order, [1, 0]);
      expect(d.reason, DraftReason.lowerHp);

      // Only offered items can be taken.
      expect(e.draftPick('no_such_item'), Failure.notOffered);
      final pick1 = d.offers[2], pick2 = d.offers[0];
      expect(e.draftPick(pick1), isNull);
      expect(e.draftPick(pick1), Failure.notOffered);
      expect(e.state.draft!.picker, 0);
      expect(e.draftPick(pick2), isNull);

      expect(e.state.players[1].itemTray, [pick1]);
      expect(e.state.players[0].itemTray, [pick2]);
      expect(e.state.draft, isNull);
      expect(e.state.phase, Phase.handoff);
      expect(e.state.round, first + 1);
    });

    test('equal HP: the loser of the last round picks first', () {
      final e = newEngine(items: loadItems());
      for (var round = 1; round < t.draftRounds.first; round++) {
        _passRound(e);
        e.continueFromShowdown();
      }
      _passRound(e);
      // Pretend player 0 lost the last round at no HP cost.
      final r = e.state.history.removeLast();
      e.state.history.add(RoundResult(
          round: r.round,
          order: r.order,
          scores: r.scores,
          losses: [1, 0],
          bonuses: [0, 0],
          hpBefore: r.hpBefore,
          hpAfter: r.hpAfter,
          income: r.income));
      e.continueFromShowdown();
      expect(e.state.draft!.order, [0, 1]);
      expect(e.state.draft!.reason, DraftReason.lostLastRound);
    });

    test('equal HP and a tie: a coin toss; no items means no draft', () {
      final e = newEngine(items: loadItems());
      for (var round = 1; round <= t.draftRounds.first; round++) {
        _passRound(e);
        if (round < t.draftRounds.first) e.continueFromShowdown();
      }
      e.continueFromShowdown();
      expect(e.state.draft!.reason, DraftReason.coinToss);

      final plain = newEngine();
      for (var round = 1; round <= t.draftRounds.first; round++) {
        _passRound(plain);
        plain.continueFromShowdown();
      }
      expect(plain.state.phase, Phase.handoff);
    });

    test('the draft and item effects survive save and load', () {
      final e = newEngine(items: loadItems());
      for (var round = 1; round <= t.draftRounds.first; round++) {
        _passRound(e);
        e.continueFromShowdown();
      }
      e.state.players[0]
        ..extraDraw = 1
        ..swaps = 1
        ..freeRerolls = 1;
      final json = jsonEncode(e.state.toJson());
      final back = GameState.fromJson(
          Map<String, dynamic>.from(jsonDecode(json) as Map));
      expect(jsonEncode(back.toJson()), json);
      expect(back.draft!.offers, e.state.draft!.offers);
      expect(back.players[0].swaps, 1);
    });
  });
}
