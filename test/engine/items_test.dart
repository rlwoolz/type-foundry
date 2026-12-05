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
  final e = newEngine(seed: seed, items: loadItems());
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
  final book = itemsById(loadItems());

  group('scoring with items', () {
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
      // A(2) with Arrow, K(5) with Double Strike, T(2) with Arrow (last).
      final tiles = [
        _tile('A', t, items: ['arrow']),
        _tile('K', t, items: ['double_strike']),
        _tile('T', t, items: ['arrow']),
      ];
      final b = scoreWord(tiles, 'AKT', t, items: book);
      final arrow = book['arrow']!.number('factor');
      final ds = book['double_strike']!.number('factor');
      expect(b.tileValues, [2, 5 * ds * arrow, 2]);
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

    test('Long Tail adds per letter beyond the 4th, before multipliers', () {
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
      expect(scoreWord(tiles, 'KAT', t, items: defs).total, 5 + 2 + 2);
      expect(scoreWord(tiles, 'KAT', t, items: defs, rng: Rng(1)).total,
          5 * 3 + 2 + 2);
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
        if (b.tileValues.first != 5) hits++;
      }
      expect(hits / n, closeTo(1 / d.number('oneIn'), 0.03));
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
      p.bench.add(mine);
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

    test('a tile holds one of each item; a match 3 sends a repeat back', () {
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
      final made = fuseAll(p, t, 'Z', () => _nextId++);
      expect(made.single.items, ['lucky', 'serif']);
      expect(p.itemTray, ['lucky']);
    });

    test('with the rule off, a tile may hold repeats', () {
      final loose =
          Tuning.fromJson({...t.toJson(), 'oneOfEachItemPerTile': false});
      final e = newEngine(tuning: loose, items: loadItems());
      e.beginTurn();
      final p = e.state.activePlayer;
      final k = shopTile(_nextId++, 'K', loose, star: 1);
      p.bench.add(k);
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
  });

  group('when-played items', () {
    test('Full Stop and Gilded pay coins at the showdown', () {
      final e = _spelling((t) => [
            _tile('T', t, items: ['gilded']),
            _tile('E', t),
            _tile('A', t, items: ['full_stop']),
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
          base + book['gilded']!.number('coins') + book['full_stop']!.number('coins'));
      expect(r.incomeParts![a].fromItems,
          book['gilded']!.number('coins') + book['full_stop']!.number('coins'));
    });

    test('Full Stop pays nothing when not last', () {
      final e = _spelling((t) => [
            _tile('A', t, items: ['full_stop']),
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
      // Two Magnets, but extra draws are capped.
      expect(p.extraDraw, t.maxExtraDraw);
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

    test('an extra draw adds one tile to the next hand, once', () {
      final e = newEngine(items: loadItems());
      e.beginTurn();
      final p = e.state.activePlayer;
      p.extraDraw = 5;
      e.endShop();
      expect(p.hand.length, t.handSize + t.maxExtraDraw);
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
      expect(check.preview!.tileValues.last, 5);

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
          loser: 0,
          damage: 0,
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
