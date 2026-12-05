import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:type_foundry/engine/game_engine.dart';
import 'package:type_foundry/engine/game_state.dart';
import 'package:type_foundry/engine/pool.dart';
import 'package:type_foundry/engine/rng.dart';
import 'package:type_foundry/engine/tile.dart';
import 'package:type_foundry/engine/tuning.dart';

import 'test_helpers.dart';

/// All first-star copies in the game: pool + shop offers + owned shop tiles.
int totalCopies(GameEngine e) {
  var n = e.pool.total;
  for (final p in e.state.players) {
    n += p.shop.whereType<Tile>().length;
    for (final x in p.ownedTiles) {
      if (!x.isStarter) n += e.copiesIn(x);
    }
  }
  return n;
}

/// Engine in the active player's shop phase, rich enough to buy anything.
GameEngine inShop({int seed = 42, int coins = 100}) {
  final e = newEngine(seed: seed);
  e.beginTurn();
  e.state.activePlayer.coins = coins;
  return e;
}

var _nextId = 10000;
Tile lead(GameEngine e, String letter, {int star = 0}) =>
    shopTile(_nextId++, letter, e.t, star: star);

/// Puts an offer of [letter] in shop slot 0 (taken from the pool).
void offer(GameEngine e, String letter) {
  final p = e.state.activePlayer;
  final old = p.shop[0];
  if (old != null) e.pool.put(old.letter, 1);
  e.pool.put(letter, -1);
  p.shop[0] = lead(e, letter);
}

void main() {
  group('shop offers', () {
    test('beginTurn fills the shop from the pool; copies are conserved', () {
      final e = newEngine();
      final full = Pool.full(e.t).total;
      e.beginTurn();
      final p = e.state.activePlayer;
      expect(p.shop.whereType<Tile>().length, e.t.shopSize);
      expect(e.pool.total, full - e.t.shopSize);
      expect(totalCopies(e), full);
    });

    test('round 1 odds never offer rarities with zero weight', () {
      final zeroRarities = [
        for (var r = 0; r < e0.t.rarities.length; r++)
          if (e0.t.shopWeightsForRound(1)[r] == 0) r,
      ];
      for (var seed = 0; seed < 200; seed++) {
        final e = newEngine(seed: seed);
        e.beginTurn();
        for (final x in e.state.activePlayer.shop.whereType<Tile>()) {
          expect(zeroRarities, isNot(contains(x.rarity)));
        }
      }
    });

    test('reroll costs coins and is refused when too poor', () {
      final e = inShop(coins: e0.t.rerollCost);
      final p = e.state.activePlayer;
      expect(e.reroll(), isNull);
      expect(p.coins, 0);
      final before = jsonEncode(e.state.toJson());
      expect(e.reroll(), Failure.notEnoughCoins);
      expect(jsonEncode(e.state.toJson()), before);
    });

    test('free rerolls are used before coins', () {
      final e = inShop(coins: 10);
      final p = e.state.activePlayer..freeRerolls = 1;
      e.reroll();
      expect(p.freeRerolls, 0);
      expect(p.coins, 10);
    });

    test('a reroll never shows the same letters again; copies conserved', () {
      final e = inShop(coins: 1000);
      final full = Pool.full(e.t).total;
      final p = e.state.activePlayer;
      for (var i = 0; i < 100; i++) {
        final before = (p.shop.whereType<Tile>().map((x) => x.letter).toList()
              ..sort())
            .join();
        e.reroll();
        final after = (p.shop.whereType<Tile>().map((x) => x.letter).toList()
              ..sort())
            .join();
        expect(after, isNot(before));
        expect(totalCopies(e), full);
      }
    });

    test('owned letters: shop tiles in any zone, never starters', () {
      final e = inShop();
      final p = e.state.activePlayer;
      expect(p.ownedShopLetters, isEmpty); // only starters so far
      p.bench.add(lead(e, 'Q'));
      p.discard.add(lead(e, 'K', star: 1));
      expect(p.ownedShopLetters, {'Q', 'K'});
      expect(p.deck.length, e.t.starters.length + 1); // bench not included
    });

    test('letters the player owns are favoured by ownedLetterWeight', () {
      final t = e0.t;
      final common = t.rarities.first.letters.split('');
      final rng = Rng(7);
      const draws = 20000;
      double share({required bool favoured}) {
        final pool = Pool.full(t);
        var hits = 0;
        for (var i = 0; i < draws; i++) {
          final l = pool.takeFromRarity(t, 0, rng,
              favoured: favoured ? {common.first} : const {});
          if (l == common.first) hits++;
          pool.put(l!, 1);
        }
        return hits / draws;
      }

      // Every common letter has the same copies, so the expected shares are
      // 1/n without favour and w/(w + n - 1) with it.
      final n = common.length, w = t.ownedLetterWeight;
      expect(share(favoured: false), closeTo(1 / n, 0.01));
      expect(share(favoured: true), closeTo(w / (w + n - 1), 0.01));
    });

    test('favour counts what was in play when the turn began, not new buys',
        () {
      final e = newEngine();
      final me = e.state.active;
      final p = e.state.activePlayer;
      p.bag.add(lead(e, 'K')); // in play before the turn
      p.bench.add(lead(e, 'Q')); // owned, but never put into play
      e.beginTurn();
      expect(e.shopFavoured(p), {'K'});

      // Bought and put into play this turn: not favoured on a reroll.
      p.coins = 100;
      offer(e, 'D');
      e.buy(0);
      e.putIntoPlay(p.bench.firstWhere((x) => x.letter == 'D').id);
      e.reroll();
      expect(e.shopFavoured(p), {'K'});
      // A resume mid-shop keeps the same favour.
      final resumed =
          GameState.fromJson(jsonDecode(jsonEncode(e.state.toJson())));
      expect(resumed.players[me].favouredLetters, {'K'});

      // From the next turn on it is.
      e.endShop();
      e.pass();
      toSpell(e);
      e.pass();
      e.continueFromShowdown();
      while (e.state.active != me) {
        toSpell(e);
        e.pass();
      }
      e.beginTurn();
      expect(e.shopFavoured(p), {'K', 'D'});
    });

    test('without favourFromNextTurn every owned letter counts at once', () {
      final t = Tuning.fromJson(
          loadTuning().toJson()..['favourFromNextTurn'] = false);
      final e = newEngine(tuning: t);
      e.beginTurn();
      final p = e.state.activePlayer;
      p.bench.add(lead(e, 'Q'));
      expect(e.shopFavoured(p), {'Q'});
    });

    test('a letter owned at the top star is no longer offered', () {
      final e = inShop(coins: 100000);
      final p = e.state.activePlayer;
      final gold = e.t.maxStar;
      p.discard.add(lead(e, 'E', star: gold));
      p.bench.add(lead(e, 'R', star: gold - 1)); // a Silver: still offered
      expect(e.shopExcluded(p), {'E'});
      var sawR = false;
      for (var i = 0; i < 300; i++) {
        e.reroll();
        final letters = p.shop.whereType<Tile>().map((x) => x.letter);
        expect(letters, isNot(contains('E')));
        sawR |= letters.contains('R');
      }
      expect(sawR, isTrue);

      // Sold, the letter comes back.
      e.sell(p.discard.firstWhere((x) => x.letter == 'E').id);
      expect(e.shopExcluded(p), isEmpty);

      final off = Tuning.fromJson(
          loadTuning().toJson()..['topStarLeavesShop'] = false);
      final e2 = newEngine(tuning: off);
      e2.state.activePlayer.bag.add(lead(e2, 'E', star: gold));
      expect(e2.shopExcluded(e2.state.activePlayer), isEmpty);
    });

    test('an excluded letter is never taken from the pool', () {
      final t = e0.t;
      final common = t.rarities.first.letters.split('');
      final pool = Pool.full(t);
      final rng = Rng(3);
      for (var i = 0; i < 2000; i++) {
        final l = pool.takeFromRarity(t, 0, rng, excluded: {common.first});
        expect(l, isNot(common.first));
        pool.put(l!, 1);
      }
      // Only excluded letters left in a rarity: nothing to take there.
      final only = Pool({common.first: 5});
      expect(only.takeFromRarity(t, 0, rng, excluded: {common.first}), isNull);
    });

    test('a locked shop keeps its offers into the next round', () {
      final e = newEngine();
      final me = e.state.active;
      e.beginTurn();
      e.toggleLock();
      final ids = e.state.players[me].shop.map((x) => x?.id).toList();
      e.endShop();
      e.pass();
      toSpell(e);
      e.pass();
      e.continueFromShowdown();
      while (e.state.active != me) {
        toSpell(e);
        e.pass();
      }
      e.beginTurn();
      expect(e.state.players[me].shop.map((x) => x?.id).toList(), ids);
      // The lock lasts one turn.
      expect(e.state.players[me].shopLocked, isFalse);
    });

    test('a locked shop fills the slots that were bought', () {
      final e = inShop();
      final me = e.state.active;
      final p = e.state.players[me];
      final kept = [p.shop[0]!.id, p.shop[2]!.id, p.shop[4]!.id];
      expect(e.buy(1), isNull);
      expect(e.buy(3), isNull);
      expect(p.shop[1], isNull);
      e.toggleLock();
      e.endShop();
      e.pass();
      toSpell(e);
      e.pass();
      e.continueFromShowdown();
      while (e.state.active != me) {
        toSpell(e);
        e.pass();
      }
      e.beginTurn();
      expect([p.shop[0]!.id, p.shop[2]!.id, p.shop[4]!.id], kept);
      expect(p.shop.whereType<Tile>().length, e.t.shopSize);
      expect(totalCopies(e), Pool.full(e.t).total);
    });
  });

  group('buying', () {
    test('buy pays, moves the tile to the bench and empties the slot', () {
      final e = inShop(coins: 20);
      final p = e.state.activePlayer;
      final tile = p.shop[0]!;
      expect(e.buy(0), isNull);
      expect(p.coins, 20 - e.costOf(tile));
      expect(p.bench.single.id, tile.id);
      expect(p.shop[0], isNull);
      expect(e.buy(0), Failure.emptySlot);
    });

    test('too poor and full bench are refused', () {
      final e = inShop(coins: 0);
      expect(e.buy(0), Failure.notEnoughCoins);

      final e2 = inShop();
      final p = e2.state.activePlayer;
      for (var i = 0; i < e2.t.benchSize; i++) {
        p.bench.add(lead(e2, 'Q'));
      }
      offer(e2, 'E');
      expect(e2.buy(0), Failure.benchFull);
    });

    test('a full bench still accepts a buy that completes a match 3', () {
      final e = inShop();
      final p = e.state.activePlayer;
      p.bench.addAll([lead(e, 'E'), lead(e, 'E')]);
      while (p.bench.length < e.t.benchSize) {
        p.bench.add(lead(e, 'Q'));
      }
      offer(e, 'E');
      expect(e.wouldFuse(0), isTrue);
      expect(e.buy(0), isNull);
      expect(e.lastFused.single.star, 1);
    });
  });

  group('match 3', () {
    test('all three on the bench: the Silver stays on the bench', () {
      final e = inShop();
      final p = e.state.activePlayer;
      p.bench.addAll([lead(e, 'R'), lead(e, 'R')]);
      offer(e, 'R');
      e.buy(0);
      expect(p.bench.length, 1);
      expect(p.bench.single.letter, 'R');
      expect(p.bench.single.star, 1);
      expect(p.bench.single.baseValue(e.t),
          e.t.rarities[e.t.rarityIndexOf('R')].baseValue * e.t.stars[1].valueMultiplier);
    });

    test('any copy in play: the Silver goes on top of the bag and is drawn',
        () {
      final e = inShop();
      final p = e.state.activePlayer;
      p.bench.add(lead(e, 'R'));
      p.discard.add(lead(e, 'R'));
      offer(e, 'R');
      e.buy(0);
      expect(p.bench, isEmpty);
      expect(p.bag.first.star, 1);
      expect(p.discard.where((x) => x.letter == 'R'), isEmpty);
      final silverId = p.bag.first.id;
      e.endShop();
      expect(p.hand.map((x) => x.id), contains(silverId));
    });

    test('fuses chain: the last Silver needed makes a Gold', () {
      final e = inShop();
      final p = e.state.activePlayer;
      for (var i = 0; i < e.t.fuseCount(1) - 1; i++) {
        p.bench.add(lead(e, 'K', star: 1));
      }
      for (var i = 0; i < e.t.fuseCount(0) - 1; i++) {
        p.bench.add(lead(e, 'K'));
      }
      offer(e, 'K');
      e.buy(0);
      expect(e.lastFused.map((x) => x.star), [1, 2]);
      expect(p.bench.single.star, 2);
      expect(e.copiesIn(p.bench.single), e.t.copiesInStar(2));
    });

    test('two Silvers make a Gold with the shipped tuning', () {
      final t = loadTuning();
      expect(t.fuseCount(0), 3);
      expect(t.fuseCount(1), 2);
      expect(t.copiesInStar(2), 6);
    });

    test('items carry over; extras beyond the slots go to the tray', () {
      final e = inShop();
      final p = e.state.activePlayer;
      final a = lead(e, 'S')..items.add('serif');
      final b = lead(e, 'S')..items.add('gilded');
      p.bench.addAll([a, b]);
      offer(e, 'S');
      p.shop[0]!.items.add('lucky');
      e.buy(0);
      final silver = p.bench.single;
      // Items keep their order; the Silver has 2 slots, so the third goes back.
      expect(silver.items, ['serif', 'gilded']);
      expect(p.itemTray, ['lucky']);
      expect(e.lastReturnedItems, 1);
    });

    test('a Silver with 2 items + 3 Leads (2 with items) make a Gold with 3',
        () {
      final e = inShop();
      final p = e.state.activePlayer;
      p.bag.add(lead(e, 'S', star: 1)..items.addAll(['serif', 'gilded']));
      p.bench.addAll([
        lead(e, 'S')..items.add('lucky'),
        lead(e, 'S')..items.add('magnet'),
      ]);
      offer(e, 'S'); // the third Lead, no item
      e.buy(0);
      expect(e.lastFused.map((x) => x.star), [1, 2]);
      final gold = p.bag.first;
      expect(gold.star, 2);
      // Four items, three slots: the first three stay, the last goes back.
      expect(gold.items.length, e.t.stars[2].itemSlots);
      expect([...gold.items, ...p.itemTray]..sort(),
          ['gilded', 'lucky', 'magnet', 'serif']);
      expect(p.itemTray.length, 1);
      expect(e.lastReturnedItems, 1);
    });

    test('starters never fuse with shop tiles', () {
      final e = inShop();
      final p = e.state.activePlayer;
      // The bag already holds a starter E.
      p.bench.add(lead(e, 'E'));
      offer(e, 'E');
      expect(e.wouldFuse(0), isFalse);
      e.buy(0);
      expect(e.lastFused, isEmpty);
    });
  });

  group('selling and playing', () {
    test('bench sells at full price, in play at half (rounded down)', () {
      final e = inShop(coins: 0);
      final p = e.state.activePlayer;
      final k = lead(e, 'K'); // rare
      final silverK = lead(e, 'K', star: 1);
      final d = lead(e, 'D'); // uncommon
      p.bench.addAll([k, silverK]);
      p.bag.add(d);
      final cost = e.t.rarities[e.t.rarityIndexOf('K')].cost;

      final poolK = e.pool.count('K');
      e.sell(k.id);
      expect(p.coins, cost);
      e.sell(silverK.id);
      expect(p.coins, cost + cost * e.t.copiesInStar(1));
      expect(e.pool.count('K'), poolK + 1 + e.t.copiesInStar(1));

      final before = p.coins;
      e.sell(d.id);
      expect(p.coins,
          before + (e.t.rarities[e.t.rarityIndexOf('D')].cost * e.t.sellRefundInPlay).floor());
    });

    test('starters cannot be sold; sold items return to the tray', () {
      final e = inShop();
      final p = e.state.activePlayer;
      expect(e.sell(p.bag.first.id), Failure.cannotSellStarter);
      final x = lead(e, 'Z')..items.add('magnet');
      p.bench.add(x);
      e.sell(x.id);
      expect(p.itemTray, ['magnet']);
      expect(e.sell(99999), Failure.tileNotFound);
    });

    test('put into play moves a bench tile to the top of the bag', () {
      final e = inShop(coins: 20);
      final p = e.state.activePlayer;
      e.buy(0);
      final id = p.bench.single.id;
      expect(e.putIntoPlay(id), isNull);
      expect(p.bench, isEmpty);
      expect(p.bag.first.id, id);
      e.endShop();
      expect(p.hand.map((x) => x.id), contains(id));
    });

    test('shop actions are refused outside the shop phase', () {
      final e = newEngine();
      expect(e.reroll(), Failure.wrongPhase);
      expect(e.buy(0), Failure.wrongPhase);
      expect(e.toggleLock(), Failure.wrongPhase);
    });
  });

  group('income', () {
    test('stipend + capped interest + loser bonus, paid at the showdown', () {
      final e = newEngine();
      final first = e.state.firstPlayerThisRound;
      final second = 1 - first;
      e.state.players[first].coins = 12; // interest 2
      e.state.players[second].coins = 100; // interest capped
      playAny(e, const ['ration', 'senator', 'stone', 'notes', 'rate', 'tea', 'ten', 'art', 'oat']);
      toSpell(e);
      e.state.players[second].coins = 100;
      e.pass(); // second player loses
      final r = e.state.lastResult!;
      final stipend = e.t.stipendForRound(1);
      expect(r.income[first], stipend + 2);
      expect(r.income[second], stipend + e.t.interestCap + e.t.loserBonus);
      expect(e.state.players[first].coins, 12 + r.income[first]);

      // The parts, for the next shop to show.
      final a = r.incomeParts![first], b = r.incomeParts![second];
      expect([a.perRound, a.interest, a.forLosing, a.fromItems],
          [stipend, 2, 0, 0]);
      expect([b.perRound, b.interest, b.forLosing, b.fromItems],
          [stipend, e.t.interestCap, e.t.loserBonus, 0]);
      expect([a.total, b.total], r.income);
      final again = RoundResult.fromJson(
          jsonDecode(jsonEncode(r.toJson())) as Map<String, dynamic>);
      expect(again.incomeParts![second].toJson(), b.toJson());
    });

    test('interest pays interestPerStep coins for each step', () {
      final t = Tuning.fromJson({...loadTuning().toJson(), 'interestPerStep': 2});
      final e = newEngine(tuning: t);
      final first = e.state.firstPlayerThisRound;
      e.state.players[first].coins = t.interestStep * 2; // two steps
      playAny(e, const ['ration', 'senator', 'stone', 'notes', 'rate', 'tea', 'ten', 'art', 'oat']);
      toSpell(e);
      e.pass();
      expect(e.state.lastResult!.incomeParts![first].interest, 2 * 2);
    });

    test('a whole game of shopping keeps every copy accounted for', () {
      final e = newEngine(seed: 5);
      final full = Pool.full(e.t).total;
      for (var turn = 0; turn < 30; turn++) {
        if (e.state.phase == Phase.showdown) e.continueFromShowdown();
        e.beginTurn();
        final p = e.state.activePlayer;
        for (var i = 0; i < p.shop.length; i++) {
          e.buy(i);
        }
        e.reroll();
        if (p.bench.isNotEmpty) e.putIntoPlay(p.bench.first.id);
        if (p.bench.length > 2) e.sell(p.bench.last.id);
        expect(totalCopies(e), full);
        e.endShop();
        e.pass();
      }
      final json = jsonEncode(e.state.toJson());
      expect(jsonEncode(GameState.fromJson(jsonDecode(json)).toJson()), json);
    });
  });
}

/// A fresh engine for reading tuning in test bodies.
final e0 = newEngine();
