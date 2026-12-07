import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:type_foundry/engine/game_engine.dart';
import 'package:type_foundry/engine/game_state.dart';
import 'package:type_foundry/engine/player_state.dart';
import 'package:type_foundry/engine/rng.dart';
import 'package:type_foundry/engine/scoring.dart';
import 'package:type_foundry/engine/tile.dart';
import 'package:type_foundry/engine/tuning.dart';

import 'test_helpers.dart';

const _words = [
  'senator', 'treason', 'atones', 'stoner', 'tenors', 'orates', 'notes',
  'stone', 'tones', 'snore', 'roast', 'rates', 'tears', 'rain', 'note',
  'tone', 'rose', 'sore', 'rat', 'tar', 'art', 'ore', 'roe', 'toe', 'tea',
  'eat', 'sea', 'son', 'ten', 'net', 'tin', 'sin', 'ion', 'one',
];

void main() {
  group('Rng', () {
    test('same seed gives same sequence; state round-trips', () {
      final a = Rng(7), b = Rng(7);
      final seqA = [for (var i = 0; i < 20; i++) a.nextUint32()];
      final seqB = [for (var i = 0; i < 20; i++) b.nextUint32()];
      expect(seqA, seqB);
      final c = Rng(a.state);
      expect(c.nextUint32(), a.nextUint32());
    });

    test('nextInt stays in range and covers it', () {
      final r = Rng(1);
      final seen = <int>{};
      for (var i = 0; i < 1000; i++) {
        final v = r.nextInt(6);
        expect(v, inInclusiveRange(0, 5));
        seen.add(v);
      }
      expect(seen.length, 6);
    });
  });

  group('new game', () {
    test('each player has the starters in their bag and full HP', () {
      final e = newEngine();
      final t = e.t;
      for (final p in e.state.players) {
        expect(p.bag.map((x) => x.letter).toList()..sort(),
            List.of(testStarters)..sort());
        expect(p.bag.every((x) => x.isStarter), isTrue);
        expect(p.hp, t.startingHp);
        expect(p.hand, isEmpty);
      }
      expect(e.state.phase, Phase.handoff);
      expect(e.state.active, e.state.startingPlayer);
    });

    test('starting tiles: the fixed ones, plus random ones that both '
        'players share', () {
      final t = loadTuning();
      List<String> letters(PlayerState p) =>
          p.bag.map((x) => x.letter).toList()..sort();
      final seen = <String>{};
      for (var seed = 0; seed < 300; seed++) {
        final s =
            GameEngine.newGame(tuning: t, seed: seed, names: const ['A', 'B']);
        final mine = letters(s.players[0]);
        expect(letters(s.players[1]), mine);
        expect(mine.length, t.starterCount);
        expect(mine.toSet().length, mine.length); // no letter twice
        expect(mine, containsAll(t.starters));
        final random = mine.where((l) => !t.starters.contains(l)).toList();
        expect(random.length, t.randomStarters);
        expect(t.randomStarterPool, containsAll(random));
        seen.add(random.join());
      }
      // Every choice of 4 from the 6 letters turns up.
      expect(seen.length, 15);

      // The same seed gives the same tiles.
      expect(GameEngine.startersFor(t, Rng(7)),
          GameEngine.startersFor(t, Rng(7)));

      // No random tiles: the fixed ones alone.
      final fixed = Tuning.fromJson(t.toJson()..['randomStarters'] = 0);
      final s =
          GameEngine.newGame(tuning: fixed, seed: 1, names: const ['A', 'B']);
      expect(letters(s.players[0]), List.of(fixed.starters)..sort());
      expect(fixed.starterCount, fixed.starters.length);
    });

    test('tile ids are unique', () {
      final e = newEngine();
      final ids = [
        for (final p in e.state.players) ...p.bag.map((x) => x.id),
      ];
      expect(ids.toSet().length, ids.length);
    });
  });

  group('drawing', () {
    test('draws hand size, then reshuffles the discard when the bag runs out',
        () {
      final e = newEngine();
      toSpell(e);
      final p = e.state.activePlayer;
      expect(p.hand.length, e.t.handSize);
      expect(p.bag.length, e.t.starterCount - e.t.handSize);

      e.pass();
      // All 7 hand tiles went to the discard.
      expect(p.discard.length, e.t.handSize);

      // Next round this player draws 1 from the bag, then the reshuffled rest.
      playAny(e, _words); // other player
      e.continueFromShowdown();
      while (e.state.active != e.state.players.indexOf(p)) {
        playAny(e, _words);
      }
      toSpell(e);
      expect(p.hand.length, e.t.handSize);
      expect(p.hand.length + p.bag.length + p.discard.length,
          e.t.starterCount);
    });

    test('each different Silver or Gold letter owned adds a tile, up to the cap',
        () {
      final e = newEngine();
      final t = e.t;
      final p = e.state.activePlayer;
      final step = t.handSizePerUpgradedLetter;
      expect(e.handSizeOf(p), t.handSize);
      final silverK = shopTile(900, 'K', t, star: 1);
      p.bag.add(silverK);
      expect(e.handSizeOf(p), t.handSize + step);
      // A second Silver of the same letter and a Lead tile add nothing.
      p.bag.addAll([shopTile(901, 'K', t, star: 1), shopTile(902, 'B', t)]);
      expect(e.handSizeOf(p), t.handSize + step);
      // A Gold of another letter counts in the discard too.
      p.discard.add(shopTile(903, 'Z', t, star: 2));
      expect(e.handSizeOf(p), t.handSize + 2 * step);
      toSpell(e);
      expect(p.hand.length, t.handSize + 2 * step);
      // Many different Silvers stop at the cap.
      for (final (i, l) in 'ABCDEFGHIJ'.split('').indexed) {
        p.discard.add(shopTile(910 + i, l, t, star: 1));
      }
      expect(e.handSizeOf(p), t.maxHandSize);
    });
  });

  group('removing a starter on a Gold', () {
    /// The active player's shop, with a Silver K and two K tiles owned and
    /// a K on offer: buying it makes a Gold.
    (GameEngine, PlayerState) goldReady(Tuning t) {
      final e = newEngine(tuning: t);
      e.beginTurn();
      final p = e.state.activePlayer;
      p.coins = 99;
      p.bag.add(shopTile(900, 'K', t, star: 1));
      p.discard.addAll([shopTile(901, 'K', t), shopTile(902, 'K', t)]);
      p.shop[0] = shopTile(903, 'K', t);
      return (e, p);
    }

    test('a Gold earns one removal for this shop', () {
      final t = loadTuning();
      final (e, p) = goldReady(t);
      final starters = p.bag.where((x) => x.isStarter).toList();
      expect(e.removeStarter(starters[0].id), Failure.noStarterRemoval);
      expect(e.buy(0), isNull);
      expect(e.lastFused.last.star, t.maxStar);
      expect(p.starterRemovals, 1);
      expect(e.removeStarter(e.lastFused.last.id), Failure.notAStarter);
      expect(e.removeStarter(starters[0].id), isNull);
      expect(p.ownedTiles.where((x) => x.isStarter).length,
          t.starterCount - 1);
      expect(e.removeStarter(starters[1].id), Failure.noStarterRemoval);
    });

    test('unused, it expires when the shop ends; kept, it is gone; off, none',
        () {
      final on = loadTuning();
      expect(on.topStarRemovesStarter, isTrue);
      final (e, p) = goldReady(on);
      e.buy(0);
      e.endShop();
      expect(p.starterRemovals, 0);
      expect(p.ownedTiles.where((x) => x.isStarter).length, on.starterCount);

      final (e2, p2) = goldReady(on);
      expect(e2.keepStarters(), Failure.noStarterRemoval);
      e2.buy(0);
      expect(e2.keepStarters(), isNull);
      expect(p2.starterRemovals, 0);
      expect(p2.ownedTiles.where((x) => x.isStarter).length, on.starterCount);

      final off = Tuning.fromJson(
          loadTuning().toJson()..['topStarRemovesStarter'] = false);
      final (e3, p3) = goldReady(off);
      e3.buy(0);
      expect(e3.lastFused.last.star, off.maxStar);
      expect(p3.starterRemovals, 0);
    });

    test('no more chances than starters left; saved with the game', () {
      final (e, p) = goldReady(loadTuning());
      final starters = p.ownedTiles.where((x) => x.isStarter).toList();
      p.bag.removeWhere((x) => x.isStarter && x != starters.first);
      p.discard.removeWhere((x) => x.isStarter && x != starters.first);
      p.starterRemovals = 0;
      e.buy(0);
      expect(p.starterRemovals, 1);
      final back = GameState.fromJson(
          jsonDecode(jsonEncode(e.state.toJson())) as Map<String, dynamic>);
      expect(back.activePlayer.starterRemovals, 1);
      expect(e.removeStarter(starters.first.id), isNull);
      expect(p.ownedTiles.where((x) => x.isStarter), isEmpty);
    });
  });

  group('spelling', () {
    test('live check reports each status', () {
      final e = newEngine();
      toSpell(e);
      final hand = e.state.activePlayer.hand;
      expect(e.checkWord([]).status, WordStatus.empty);
      expect(e.checkWord([hand[0].id, hand[1].id]).status, WordStatus.tooShort);

      final word = _words.firstWhere((w) => idsFor(e, w) != null);
      final check = e.checkWord(idsFor(e, word)!);
      expect(check.status, WordStatus.ok);
      expect(check.word, word.toUpperCase());
      expect(check.preview!.total, greaterThan(0));
    });

    test('nonsense is refused without changing state', () {
      final e = newEngine();
      toSpell(e);
      final hand = e.state.activePlayer.hand;
      // Three vowels-or-whatever in hand order is almost never a word; find
      // a 3-tile combination that is not in the dictionary.
      List<int>? bad;
      for (var i = 0; i < hand.length && bad == null; i++) {
        for (var j = 0; j < hand.length && bad == null; j++) {
          for (var k = 0; k < hand.length && bad == null; k++) {
            if (i == j || j == k || i == k) continue;
            final w = hand[i].letter + hand[j].letter + hand[k].letter;
            if (!e.dictionary.contains(w)) bad = [hand[i].id, hand[j].id, hand[k].id];
          }
        }
      }
      final before = jsonEncode(e.state.toJson());
      expect(e.submitWord(bad!), Failure.notAWord);
      expect(jsonEncode(e.state.toJson()), before);
    });

    test('tiles not in hand and duplicates are refused', () {
      final e = newEngine();
      toSpell(e);
      final hand = e.state.activePlayer.hand;
      expect(e.submitWord([hand[0].id, hand[0].id, hand[1].id]),
          Failure.duplicateTile);
      expect(e.submitWord([hand[0].id, hand[1].id, 9999]), Failure.tileNotInHand);
    });

    test('a word may be played again, unless noRepeatWords is on', () {
      // The game's own setting: words may be repeated (Robert, December
      // 2026).
      expect(loadTuning().noRepeatWords, isFalse);
      for (final rule in [false, true]) {
        final e = newEngine(
            tuning: Tuning.fromJson(
                loadTuning().toJson()..['noRepeatWords'] = rule));
        toSpell(e);
        // A word this hand can spell, played earlier in the game.
        final word = _words.firstWhere((w) => idsFor(e, w) != null);
        final p = e.state.activePlayer;
        p.wordsPlayed.add(word.toLowerCase());
        final ids = idsFor(e, word)!;
        expect(e.checkWord(ids).status,
            rule ? WordStatus.alreadyPlayed : WordStatus.ok);
        expect(e.submitWord(ids), rule ? Failure.alreadyPlayed : isNull);
        expect(p.wordsPlayed.where((w) => w == word.toLowerCase()),
            hasLength(rule ? 1 : 2));
      }
    });

    test('actions in the wrong phase are refused', () {
      final e = newEngine();
      expect(e.endShop(), Failure.wrongPhase);
      expect(e.pass(), Failure.wrongPhase);
      expect(e.continueFromShowdown(), Failure.wrongPhase);
    });
  });

  group('scoring', () {
    test('tiles add, then the length multiplier, then rounding', () {
      final t = loadTuning();
      final starters = [
        for (var i = 0; i < 5; i++)
          Tile(id: i, letter: 'STONE'[i], kind: TileKind.starter),
      ];
      final b = scoreWord(starters, 'STONE', t);
      final expected = (5 * t.starterValue * t.lengthMultiplierFor(5)).round();
      expect(b.total, expected);
      expect(b.steps.where((s) => s.kind == ScoreStepKind.tile).length, 5);
      expect(b.steps.last.kind, ScoreStepKind.total);
    });

    test('shop tiles use rarity value × star multiplier', () {
      final t = loadTuning();
      final z = shopTile(1, 'Z', t, star: 1);
      expect(z.baseValue(t),
          t.rarities[t.rarityIndexOf('Z')].baseValue * t.stars[1].valueMultiplier);
      final b = scoreWord([
        shopTile(1, 'C', t),
        Tile(id: 2, letter: 'A', kind: TileKind.starter),
        Tile(id: 3, letter: 'T', kind: TileKind.starter),
      ], 'CAT', t);
      expect(b.total,
          t.rarities[t.rarityIndexOf('C')].baseValue + 2 * t.starterValue);
    });

    test('a pass scores zero', () {
      expect(scoreWord([], '', loadTuning()).total, 0);
    });
  });

  group('showdown and damage', () {
    test('round flow: both play, lower score takes damage', () {
      final e = newEngine();
      final first = e.state.firstPlayerThisRound;
      playAny(e, _words);
      expect(e.state.phase, Phase.handoff);
      expect(e.state.active, 1 - first);
      toSpell(e);
      e.pass();
      expect(e.state.phase, Phase.showdown);

      final r = e.state.lastResult!;
      expect(r.order, [first, 1 - first]);
      expect(r.loser, 1 - first);
      // A pass counts as the lowest score a word can have, so a word of
      // the starting tiles against a pass is no big win.
      final score = r.scores[first].total;
      expect(e.t.marginBonusFor(score, 0), 0);
      expect(r.damage, e.t.damageForRound(1));
      expect(e.state.players[1 - first].hp, e.t.startingHp - r.damage);
      expect(e.state.players.every((p) => p.submission == null), isTrue);
    });

    test('tie deals no damage', () {
      final e = newEngine();
      toSpell(e);
      e.pass();
      toSpell(e);
      e.pass();
      final r = e.state.lastResult!;
      expect(r.isTie, isTrue);
      expect(r.damage, 0);
      expect(e.state.players.map((p) => p.hp), everyElement(e.t.startingHp));
    });

    test('margin bonus thresholds', () {
      final e = newEngine();
      final base = e.t.damageForRound(1);
      expect(e.damageFor(10, 9), base);
      expect(e.damageFor(15, 10), base);
      expect(e.damageFor(20, 10), base + 3);
      expect(e.damageFor(30, 10), base + 6);
      expect(e.damageFor(49, 10), base + 6);
      expect(e.damageFor(50, 10), base + 9);
      // Twice the score, but less than the minimum lead apart.
      expect(e.damageFor(6, 3), base);
      // A pass counts as 3 points: the same bonus as against a word of 3
      // points.
      expect(e.t.marginPassScore, 3);
      for (final (score, bonus) in [(5, 0), (7, 0), (8, 3), (9, 6), (14, 6), (15, 9)]) {
        expect(e.damageFor(score, 0), base + bonus, reason: '$score');
        expect(e.damageFor(score, 0), e.damageFor(score, 3));
      }
    });

    test('first player alternates each round', () {
      final e = newEngine();
      final r1 = e.state.firstPlayerThisRound;
      playAny(e, _words);
      playAny(e, _words);
      e.continueFromShowdown();
      expect(e.state.round, 2);
      expect(e.state.firstPlayerThisRound, 1 - r1);
      expect(e.state.active, 1 - r1);
      expect(e.state.phase, Phase.handoff);
    });

    test('a full game ends with a winner at 0 HP or less', () {
      final e = newEngine(seed: 3);
      var guard = 0;
      while (e.state.phase != Phase.gameOver && guard++ < 200) {
        if (e.state.phase == Phase.showdown) {
          e.continueFromShowdown();
        } else if (e.state.active == 0) {
          playAny(e, _words);
        } else {
          toSpell(e);
          e.pass();
        }
      }
      expect(e.state.phase, Phase.gameOver);
      expect(e.state.winner, 0);
      expect(e.state.players[1].hp, lessThanOrEqualTo(0));
      expect(e.continueFromShowdown(), Failure.wrongPhase);
    });
  });

  group('save and determinism', () {
    test('save/load round trip mid-game', () {
      final e = newEngine();
      playAny(e, _words);
      toSpell(e);
      final json = jsonEncode(e.state.toJson());
      final loaded = GameState.fromJson(jsonDecode(json));
      expect(jsonEncode(loaded.toJson()), json);
    });

    test('old save versions are rejected', () {
      final e = newEngine();
      final j = e.state.toJson()..['saveVersion'] = -1;
      expect(() => GameState.fromJson(j), throwsFormatException);
    });

    test('same seed and same moves give the same game', () {
      String run() {
        final e = newEngine(seed: 99);
        for (var i = 0; i < 6; i++) {
          if (e.state.phase == Phase.showdown) e.continueFromShowdown();
          playAny(e, _words);
        }
        return jsonEncode(e.state.toJson());
      }

      expect(run(), run());
    });
  });
}
