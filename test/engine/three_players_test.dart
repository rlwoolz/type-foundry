import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:type_foundry/engine/game_engine.dart';
import 'package:type_foundry/engine/game_state.dart';
import 'package:type_foundry/engine/tile.dart';
import 'package:type_foundry/engine/tuning.dart';

import 'test_helpers.dart';

const _three = ['Ann', 'Bob', 'Kai'];

/// The active player plays [word] from a hand planted for it: starting
/// tiles, except the letters in [shop], which are shop tiles. Null: a pass.
void _play(GameEngine e, String? word, {String shop = ''}) {
  toSpell(e);
  if (word == null) {
    expect(e.pass(), isNull);
    return;
  }
  final hand = [
    for (final ch in word.split(''))
      shop.contains(ch)
          ? shopTile(e.state.nextTileId++, ch, e.t)
          : Tile(id: e.state.nextTileId++, letter: ch, kind: TileKind.starter),
  ];
  e.state.activePlayer.hand
    ..clear()
    ..addAll(hand);
  expect(e.submitWord([for (final x in hand) x.id]), isNull);
}

/// One round in which player i plays `words[i]` (null: a pass); K is a
/// shop tile. Ends at the showdown.
RoundResult _round(GameEngine e, List<String?> words) {
  for (var n = 0; n < words.length; n++) {
    _play(e, words[e.state.active], shop: 'K');
  }
  expect(e.state.phase, Phase.showdown);
  return e.state.lastResult!;
}

void main() {
  final t = loadTuning();
  // What the words below score: starting tiles are worth 1 point each.
  final k = t.rarities[t.rarityIndexOf('K')].baseValue;
  final full = t.damageForRound(1);
  // What second place loses in round 1.
  final second = t.damageShareForRound(1, 1, 3);

  test('the words of these tests score what the tests assume', () {
    expect(t.starterValue, 1);
    final e = newEngine(names: _three);
    final r = _round(e, ['TRAIN', 'RATE', 'RAT']);
    expect([for (final s in r.scores) s.total], [6, 4, 3]);
    // No big win among these, so the losses below are the round's damage.
    expect(t.marginBonusFor(6, 3), 0);
    expect(k, greaterThan(t.starterValue));
  });

  group('turn order', () {
    test('the first player moves on by one seat each round', () {
      final e = newEngine(names: _three, startingPlayer: 1);
      expect(e.state.orderThisRound, [1, 2, 0]);
      final seen = <int>[];
      for (var n = 0; n < 3; n++) {
        seen.add(e.state.active);
        _play(e, null);
      }
      expect(seen, [1, 2, 0]);
      expect(e.state.lastResult!.order, [1, 2, 0]);
      e.continueFromShowdown();
      expect(e.state.round, 2);
      expect(e.state.orderThisRound, [2, 0, 1]);
      expect(e.state.active, 2);
      _round(e, [null, null, null]);
      e.continueFromShowdown();
      expect(e.state.orderThisRound, [0, 1, 2]);
    });

    test('two players take turns as before', () {
      final e = newEngine(startingPlayer: 1);
      expect(e.state.orderThisRound, [1, 0]);
      _round(e, [null, null]);
      e.continueFromShowdown();
      expect(e.state.orderThisRound, [0, 1]);
    });

    test('no more players than the tuning allows', () {
      expect(t.maxPlayers, 3);
      expect(() => newEngine(names: const ['A', 'B', 'C', 'D']),
          throwsArgumentError);
    });
  });

  group('HP loss', () {
    test('last place loses the round\'s whole loss, second place a share',
        () {
      expect(second, (full * t.secondPlaceDamageShare).round());
      expect(second, greaterThan(0));
      expect(second, lessThan(full));
      // A third, rounded to the nearest whole number, of 5, 6, 7, 8 ... HP.
      expect(t.damageShareRounding, Rounding.nearest);
      expect([for (var r = 1; r <= 13; r++) t.damageShareForRound(r, 1, 3)],
          [2, 2, 2, 3, 3, 3, 4, 4, 4, 5, 5, 5, 6]);
      // The lowest score loses what the loser of a two-player game loses.
      expect(t.damageShareForRound(1, 2, 3), t.damageShareForRound(1, 1, 2));
      final e = newEngine(names: _three);
      final hp = e.state.startingHp;
      final r = _round(e, ['RAT', 'TRAIN', 'RATE']);
      expect(r.best, [1]);
      expect(r.losses, [full, 0, second]);
      expect(r.bonuses, [0, 0, 0]);
      expect(r.losers, [0, 2]);
      expect([for (final p in e.state.players) p.hp],
          [hp - full, hp, hp - second]);
      expect(r.hpAfter, [hp - full, hp, hp - second]);
      // Everyone who lost HP gets the coins for losing.
      expect([for (final i in r.incomeParts!) i.forLosing],
          [t.loserBonus, 0, t.loserBonus]);
      // More than one player lost HP: no single loser.
      expect(r.loser, isNull);
      expect(r.winner, 1);
      expect(r.isTie, isFalse);
    });

    test('a share that is not a whole number rounds as the tuning says', () {
      // Half of 5 HP is 2.5: a half goes up, as a score's half point does.
      for (final (how, share) in [
        (Rounding.nearest, 3),
        (Rounding.up, 3),
        (Rounding.down, 2),
      ]) {
        final odd = Tuning.fromJson({
          ...t.toJson(),
          'damageByRound': [5],
          'secondPlaceDamageShare': 0.5,
          'damageShareRounding': how.name,
        });
        expect(odd.damageShareForRound(1, 0, 3), 0);
        expect(odd.damageShareForRound(1, 1, 3), share);
        expect(odd.damageShareForRound(1, 2, 3), 5);
        // Two players: all or nothing.
        expect(odd.damageShareForRound(1, 1, 2), 5);
        // An even loss halves exactly.
        expect(odd.damageShareForRound(2, 1, 3), 3);
        // A fifth of 6 HP is 1.2: down to 1, or up to 2.
        final fifth = Tuning.fromJson(
            {...odd.toJson(), 'secondPlaceDamageShare': 0.2});
        expect(fifth.damageShareForRound(2, 1, 3), how == Rounding.up ? 2 : 1);
      }
    });

    test('two tied for the best word are both safe', () {
      final e = newEngine(names: _three);
      final r = _round(e, ['RATE', 'RAT', 'TEAR']);
      expect(r.best, [0, 2]);
      expect(r.losses, [0, full, 0]);
      expect(r.loser, 1);
      // Two share the best word: no single winner of the round.
      expect(r.winner, isNull);
    });

    test('two tied behind the best word both lose the smaller share', () {
      final e = newEngine(names: _three);
      final r = _round(e, ['RATE', 'TRAIN', 'TEAR']);
      expect(r.losses, [second, 0, second]);
    });

    test('all the same score: nobody loses HP or gets the coins', () {
      final e = newEngine(names: _three);
      final r = _round(e, [null, null, null]);
      expect(r.isTie, isTrue);
      expect(r.best, [0, 1, 2]);
      expect(r.losses, [0, 0, 0]);
      expect([for (final i in r.incomeParts!) i.forLosing], [0, 0, 0]);
    });

    test('a big win is measured against the best word, for each loser', () {
      expect(t.marginBonusAppliesTo, MarginScope.all);
      final e = newEngine(names: _three);
      // KITE 9, RAT 3 (3 times, 6 apart), a pass (which counts as 3 points
      // for this).
      final r = _round(e, ['KITE', 'RAT', null]);
      expect(r.scores[0].total, k + 3);
      final huge = t.marginBonusFor(k + 3, 3);
      final overPass = t.marginBonusFor(k + 3, 0);
      expect(huge, greaterThan(0));
      expect(t.marginPassScore, 3);
      expect(overPass, huge);
      expect(r.bonuses, [0, huge, overPass]);
      expect(r.losses, [0, second + huge, full + overPass]);
    });

    test('with the bonus for last place only, second place loses no bonus',
        () {
      final last =
          Tuning.fromJson({...t.toJson(), 'marginBonusAppliesTo': 'last'});
      final e = newEngine(names: _three, tuning: last);
      final r = _round(e, ['KITE', 'RAT', null]);
      expect(r.bonuses, [0, 0, last.marginBonusFor(k + 3, 0)]);
      expect(r.losses[1], second);
      // Two tied for last both count as last.
      final e2 = newEngine(names: _three, tuning: last);
      final r2 = _round(e2, ['KITE', 'RAT', 'TAR']);
      expect(r2.bonuses, [0, last.marginBonusFor(k + 3, 3),
          last.marginBonusFor(k + 3, 3)]);
    });

    test('two players: the loser loses the whole loss, as before', () {
      final e = newEngine();
      final r = _round(e, ['KITE', 'RAT']);
      expect(r.losses, [0, e.damageFor(k + 3, 3)]);
      expect(r.bonuses, [0, t.marginBonusFor(k + 3, 3)]);
      expect(r.loser, 1);
      expect(r.winner, 0);
      expect(r.damage, full + t.marginBonusFor(k + 3, 3));
    });
  });

  group('the end of the game', () {
    test('the first knockout ends it; the most HP left wins', () {
      final e = newEngine(names: _three);
      e.state.players[0].hp = 40;
      e.state.players[1].hp = 2;
      e.state.players[2].hp = 30;
      _round(e, ['RATE', 'RAT', 'TRAIN']);
      // Ann lost a little as second, Bob is out, Kai had the best word.
      expect(e.state.players[1].hp, lessThanOrEqualTo(0));
      expect(e.state.isOver, isTrue);
      expect(e.state.winners, [0]);
      expect(e.state.winner, 0);
      e.continueFromShowdown();
      expect(e.state.phase, Phase.gameOver);
    });

    test('equal HP at the end shares the win', () {
      final e = newEngine(names: _three);
      e.state.players[0].hp = 30 + second;
      e.state.players[1].hp = 1;
      e.state.players[2].hp = 30;
      _round(e, ['RATE', 'RAT', 'TRAIN']);
      expect(e.state.winners, [0, 2]);
      expect(e.state.winner, isNull);
      expect(e.state.isOver, isTrue);
    });

    test('nobody at 0 HP: the game goes on', () {
      final e = newEngine(names: _three);
      _round(e, ['RATE', 'RAT', 'TRAIN']);
      expect(e.state.isOver, isFalse);
      expect(e.state.winners, isEmpty);
      e.continueFromShowdown();
      expect(e.state.phase, Phase.handoff);
    });
  });

  group('the draft', () {
    GameEngine atDraftRound(List<String?> lastWords) {
      final e = newEngine(names: _three, items: loadItems());
      for (var round = 1; round < t.draftRounds.first; round++) {
        _round(e, [null, null, null]);
        e.continueFromShowdown();
      }
      _round(e, lastWords);
      return e;
    }

    test('lowest HP picks first, then the next lowest; 4 items', () {
      final e = atDraftRound([null, null, null]);
      e.state.players[0].hp = 70;
      e.state.players[1].hp = 90;
      e.state.players[2].hp = 50;
      e.continueFromShowdown();
      final d = e.state.draft!;
      expect(d.order, [2, 0, 1]);
      expect(d.reason, DraftReason.lowerHp);
      expect(d.offers, hasLength(t.draftSize));
      // Three picks: the last picker chooses from what two picks left.
      for (var n = 0; n < 3; n++) {
        expect(e.state.phase, Phase.draft);
        expect(d.remaining, hasLength(t.draftSize - n));
        e.draftPick(d.remaining.first);
      }
      expect(e.state.players.every((p) => p.itemTray.length == 1), isTrue);
      expect(e.state.phase, Phase.handoff);
      expect(e.state.round, t.draftRounds.first + 1);
    });

    test('equal HP: who lost more HP in the last round picks first', () {
      final e = atDraftRound(['TRAIN', 'RAT', 'RATE']);
      for (final p in e.state.players) {
        p.hp = 60;
      }
      e.continueFromShowdown();
      expect(e.state.draft!.order, [1, 2, 0]);
      expect(e.state.draft!.reason, DraftReason.lostLastRound);
    });

    test('lower HP first, and a coin toss between two who are level', () {
      final orders = <String>{};
      for (var seed = 1; seed <= 12; seed++) {
        final e = newEngine(names: _three, items: loadItems(), seed: seed);
        for (var round = 1; round <= t.draftRounds.first; round++) {
          _round(e, [null, null, null]);
          if (round < t.draftRounds.first) e.continueFromShowdown();
        }
        e.state.players[2].hp = 10;
        e.continueFromShowdown();
        final d = e.state.draft!;
        expect(d.order.first, 2);
        expect(d.reason, DraftReason.lowerHp);
        orders.add(d.order.join());
      }
      expect(orders, {'201', '210'});
    });

    test('all level: a coin toss decides the whole order', () {
      final firsts = <int>{};
      for (var seed = 1; seed <= 20; seed++) {
        final e = newEngine(names: _three, items: loadItems(), seed: seed);
        for (var round = 1; round <= t.draftRounds.first; round++) {
          _round(e, [null, null, null]);
          if (round < t.draftRounds.first) e.continueFromShowdown();
        }
        e.continueFromShowdown();
        final d = e.state.draft!;
        expect(d.reason, DraftReason.coinToss);
        expect(d.order.toSet(), {0, 1, 2});
        firsts.add(d.order.first);
      }
      expect(firsts, {0, 1, 2});
    });
  });

  group('numbers by how many play', () {
    test('starting HP and the shared supply can differ for three', () {
      final own = Tuning.fromJson({
        ...t.toJson(),
        'startingHpByPlayers': {'3': 120},
        'poolScaleByPlayers': {'3': 1.5},
      });
      final three = newEngine(names: _three, tuning: own);
      expect(three.state.startingHp, 120);
      expect(three.state.players.map((p) => p.hp), everyElement(120));
      final copies = own.rarities.first.poolCopies;
      expect(three.state.pool.count('E'), (copies * 1.5).round());
      final two = newEngine(tuning: own);
      expect(two.state.startingHp, own.startingHp);
      expect(two.state.pool.count('E'), copies);
      // The numbers survive saving with the game.
      final again = Tuning.fromJson(
          jsonDecode(jsonEncode(own.toJson())) as Map<String, dynamic>);
      expect(again.startingHpFor(3), 120);
      expect(again.poolCopiesFor(again.rarities.first, 3),
          (copies * 1.5).round());
      expect(again.startingHpFor(2), own.startingHp);
    });
  });

  group('saved games', () {
    test('a three-player game survives saving', () {
      final e = newEngine(names: _three);
      _round(e, ['KITE', 'RAT', null]);
      final json = jsonEncode(e.state.toJson());
      final loaded = GameState.fromJson(jsonDecode(json));
      expect(jsonEncode(loaded.toJson()), json);
      expect(loaded.lastResult!.losses, e.state.lastResult!.losses);
      expect(loaded.lastResult!.bonuses, e.state.lastResult!.bonuses);
    });

    test('a two-player game saved before this version is still read', () {
      final e = newEngine();
      final now = _round(e, ['KITE', 'RAT']);
      expect(now.bonuses[1], greaterThan(0));
      // The old shape: one loser and its damage, one winner.
      final j = jsonDecode(jsonEncode(e.state.toJson())) as Map<String, dynamic>;
      j['saveVersion'] = 2;
      j.remove('winners');
      j['winner'] = null;
      for (final r in j['history'] as List) {
        final m = r as Map<String, dynamic>;
        m.remove('losses');
        m.remove('bonuses');
        m['loser'] = now.loser;
        m['damage'] = now.damage;
      }
      final loaded = GameState.fromJson(j);
      expect(loaded.lastResult!.losses, now.losses);
      expect(loaded.lastResult!.bonuses, now.bonuses);
      expect(loaded.winners, isEmpty);
      expect(loaded.isOver, isFalse);

      // A finished old game keeps its winner; an old tie has no loser.
      j['winner'] = 0;
      (j['history'] as List).first
        ..['loser'] = null
        ..['damage'] = 0;
      final over = GameState.fromJson(j);
      expect(over.winners, [0]);
      expect(over.lastResult!.losses, [0, 0]);
      expect(over.lastResult!.isTie, isTrue);
    });

    test('a save from a later or much older version is dropped', () {
      final e = newEngine();
      for (final v in [1, GameState.saveVersion + 1, null, 'x']) {
        final j = e.state.toJson()..['saveVersion'] = v;
        expect(() => GameState.fromJson(j), throwsFormatException);
      }
    });
  });
}
