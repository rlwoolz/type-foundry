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
      p.bag.add(lead(e, 'Q'));
      p.discard.add(lead(e, 'K', star: 1));
      expect(p.ownedShopLetters, {'Q', 'K'});
      expect(p.ownedTiles.length, e.t.starters.length + 2);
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

    test('favour counts what was owned when the turn began, not new buys',
        () {
      final e = newEngine();
      final me = e.state.active;
      final p = e.state.activePlayer;
      p.bag.add(lead(e, 'K')); // owned before the turn
      e.beginTurn();
      expect(e.shopFavoured(p), {'K'});

      // Bought this turn: not favoured on a reroll.
      p.coins = 100;
      offer(e, 'D');
      e.buy(0);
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
      p.bag.add(lead(e, 'Q'));
      expect(e.shopFavoured(p), {'Q'});
    });

    test('a letter owned at the top star is no longer offered', () {
      final e = inShop(coins: 100000);
      final p = e.state.activePlayer;
      final gold = e.t.maxStar;
      p.discard.add(lead(e, 'E', star: gold));
      p.bag.add(lead(e, 'R', star: gold - 1)); // a Silver: still offered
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
    test('buy pays, puts the tile on top of the bag and empties the slot',
        () {
      final e = inShop(coins: 20);
      final p = e.state.activePlayer;
      final tile = p.shop[0]!;
      expect(e.buy(0), isNull);
      expect(p.coins, 20 - e.costOf(tile));
      expect(p.bag.first.id, tile.id);
      expect(p.boughtThisTurn, {tile.id});
      expect(p.shop[0], isNull);
      expect(e.buy(0), Failure.emptySlot);
      // So it is drawn this turn.
      e.endShop();
      expect(p.hand.map((x) => x.id), contains(tile.id));
      expect(p.boughtThisTurn, isEmpty);
    });

    test('too poor is refused; there is no limit on tiles owned', () {
      final e = inShop(coins: 0);
      expect(e.buy(0), Failure.notEnoughCoins);

      final e2 = inShop();
      final p = e2.state.activePlayer;
      for (final l in ['Q', 'Z', 'X', 'J', 'K', 'W', 'V', 'Y']) {
        offer(e2, l);
        expect(e2.buy(0), isNull);
      }
      expect(p.bag.length, e2.t.starters.length + 8);
      // The last one bought is on top.
      expect(p.bag.first.letter, 'Y');
    });

    test('a save from before the bench was removed: bench tiles go on top '
        'of the bag', () {
      final e = inShop();
      final me = e.state.active;
      final json = jsonDecode(jsonEncode(e.state.toJson())) as Map<String, dynamic>;
      final player = (json['players'] as List)[me] as Map<String, dynamic>;
      player['bench'] = [lead(e, 'Q').toJson()];
      final p = GameState.fromJson(json).players[me];
      expect(p.bag.first.letter, 'Q');
      expect(p.bag.length, e.t.starters.length + 1);
    });
  });

  group('forging', () {
    test('three copies bought in one turn: the Silver is on top of the bag',
        () {
      final e = inShop();
      final p = e.state.activePlayer;
      for (var i = 0; i < 3; i++) {
        offer(e, 'R');
        e.buy(0);
      }
      final silver = p.bag.first;
      expect(silver.letter, 'R');
      expect(silver.star, 1);
      expect(p.ownedTiles.where((x) => !x.isStarter), [silver]);
      expect(silver.baseValue(e.t),
          e.t.rarities[e.t.rarityIndexOf('R')].baseValue * e.t.stars[1].valueMultiplier);
    });

    test('copies in the bag and the discard: the Silver goes on top of the '
        'bag and is drawn', () {
      final e = inShop();
      final p = e.state.activePlayer;
      p.bag.add(lead(e, 'R'));
      p.discard.add(lead(e, 'R'));
      offer(e, 'R');
      expect(e.wouldFuse(0), isTrue);
      e.buy(0);
      expect(p.bag.first.star, 1);
      expect(p.ownedTiles.where((x) => x.letter == 'R' && !x.isStarter).length, 1);
      final silverId = p.bag.first.id;
      e.endShop();
      expect(p.hand.map((x) => x.id), contains(silverId));
    });

    test('fuses chain: the last Silver needed makes a Gold', () {
      final e = inShop();
      final p = e.state.activePlayer;
      for (var i = 0; i < e.t.fuseCount(1) - 1; i++) {
        p.discard.add(lead(e, 'K', star: 1));
      }
      for (var i = 0; i < e.t.fuseCount(0) - 1; i++) {
        p.discard.add(lead(e, 'K'));
      }
      offer(e, 'K');
      e.buy(0);
      expect(e.lastFused.map((x) => x.star), [1, 2]);
      expect(p.bag.first.star, 2);
      expect(e.copiesIn(p.bag.first), e.t.copiesInStar(2));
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
      p.discard.addAll([a, b]);
      offer(e, 'S');
      p.shop[0]!.items.add('lucky');
      e.buy(0);
      final silver = p.bag.first;
      // The copies are taken bag first, then the discard; the Silver has 2
      // slots, so the third item goes back.
      expect(silver.items, ['lucky', 'serif']);
      expect(p.itemTray, ['gilded']);
      expect(e.lastReturnedItems, 1);
    });

    test('a Silver with 2 items + 3 Leads (2 with items) make a Gold with 3',
        () {
      final e = inShop();
      final p = e.state.activePlayer;
      p.bag.add(lead(e, 'S', star: 1)..items.addAll(['serif', 'gilded']));
      p.discard.addAll([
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
      p.discard.add(lead(e, 'E'));
      offer(e, 'E');
      expect(e.wouldFuse(0), isFalse);
      e.buy(0);
      expect(e.lastFused, isEmpty);
    });
  });

  group('selling', () {
    test('a tile bought this turn sells at full price, any other at half '
        '(rounded down)', () {
      final e = inShop(coins: 100);
      final p = e.state.activePlayer;
      final t = e.t;
      expect(t.sellRefundSameTurn, 1.0);
      final cost = t.rarities[t.rarityIndexOf('K')].cost;
      final old = lead(e, 'D'); // uncommon, owned before this turn
      p.discard.add(old);

      offer(e, 'K');
      e.buy(0);
      final k = p.bag.first;
      expect(e.boughtThisTurn(k), isTrue);
      expect(e.sellValue(k), cost);
      var coins = p.coins;
      final poolK = e.pool.count('K');
      expect(e.sell(k.id), isNull);
      expect(p.coins, coins + cost);
      expect(e.pool.count('K'), poolK + 1);
      expect(p.boughtThisTurn, isEmpty);

      coins = p.coins;
      e.sell(old.id);
      expect(p.coins,
          coins + (t.rarities[t.rarityIndexOf('D')].cost * t.sellRefund).floor());
    });

    test('a Silver forged from three copies bought this turn sells in full; '
        'with an older copy it sells at half', () {
      final e = inShop(coins: 100);
      final p = e.state.activePlayer;
      final t = e.t;
      final cost = t.rarities[t.rarityIndexOf('K')].cost;
      for (var i = 0; i < 3; i++) {
        offer(e, 'K');
        e.buy(0);
      }
      final silver = p.bag.first;
      expect(silver.star, 1);
      expect(p.boughtThisTurn, {silver.id});
      expect(e.sellValue(silver), cost * t.copiesInStar(1));

      p.discard.add(lead(e, 'W')); // owned before this turn
      for (var i = 0; i < 2; i++) {
        offer(e, 'W');
        e.buy(0);
      }
      final mixed = p.bag.first;
      expect(mixed.letter, 'W');
      expect(mixed.star, 1);
      expect(e.boughtThisTurn(mixed), isFalse);
      expect(p.boughtThisTurn, {silver.id});
      final costW = t.rarities[t.rarityIndexOf('W')].cost;
      expect(e.sellValue(mixed),
          (costW * t.copiesInStar(1) * t.sellRefund).floor());
    });

    test('after the draw, a tile bought this turn sells at half; the save '
        'keeps what was bought this turn', () {
      final e = inShop(coins: 100);
      final me = e.state.active;
      final p = e.state.activePlayer;
      offer(e, 'K');
      e.buy(0);
      final k = p.bag.first;
      final full = e.sellValue(k);
      final resumed =
          GameState.fromJson(jsonDecode(jsonEncode(e.state.toJson())));
      expect(resumed.players[me].boughtThisTurn, {k.id});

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
      expect(e.boughtThisTurn(k), isFalse);
      expect(e.sellValue(k), lessThan(full));
    });

    test('starters cannot be sold; sold items return to the tray', () {
      final e = inShop();
      final p = e.state.activePlayer;
      expect(e.sell(p.bag.first.id), Failure.cannotSellStarter);
      final x = lead(e, 'Z')..items.add('magnet');
      p.discard.add(x);
      e.sell(x.id);
      expect(p.itemTray, ['magnet']);
      expect(e.sell(99999), Failure.tileNotFound);
    });

    test('shop actions are refused outside the shop phase', () {
      final e = newEngine();
      expect(e.reroll(), Failure.wrongPhase);
      expect(e.buy(0), Failure.wrongPhase);
      expect(e.toggleLock(), Failure.wrongPhase);
    });
  });

  group('the bag', () {
    test('tilesLeft counts the bag; a refill during the draw is flagged '
        'until the next draw', () {
      final e = inShop();
      final me = e.state.active;
      final p = e.state.activePlayer;
      final all = e.t.starters.length;
      expect(p.tilesLeft, all);
      expect(p.bagRefilled, isFalse);
      e.endShop();
      e.pass();
      // Back in the shop: the hand went to the discard.
      void toMyShop() {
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

      toMyShop();
      expect(p.tilesLeft, all - e.t.handSize);
      expect(p.bagRefilled, isFalse);
      // The second draw runs the bag out (8 starters, 5 a turn).
      e.endShop();
      expect(p.bagRefilled, isTrue);
      final resumed =
          GameState.fromJson(jsonDecode(jsonEncode(e.state.toJson())));
      expect(resumed.players[me].bagRefilled, isTrue);
      e.pass();
      toMyShop();
      expect(p.bagRefilled, isTrue); // the shop can say so
      // What the refill put back, less the tiles drawn after it.
      expect(p.tilesLeft, e.t.handSize - (2 * e.t.handSize - all));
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
        final bought = p.ownedTiles.where((x) => !x.isStarter).toList();
        if (bought.length > 2) e.sell(bought.last.id);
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
