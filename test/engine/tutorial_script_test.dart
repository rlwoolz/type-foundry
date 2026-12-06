import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:type_foundry/engine/game_engine.dart';
import 'package:type_foundry/engine/game_script.dart';
import 'package:type_foundry/engine/game_state.dart';
import 'package:type_foundry/engine/player_state.dart';
import 'package:type_foundry/engine/tile.dart';

import 'test_helpers.dart';

Map<String, dynamic> _json() => Map<String, dynamic>.from(
    jsonDecode(File('assets/config/tutorial.json').readAsStringSync()) as Map);

/// Pool plus every tile in shops and owned by players, by letter: shop
/// tiles only (starters are not in the pool).
Map<String, int> _supply(GameState s) {
  final counts = Map<String, int>.of(s.pool.counts);
  for (final p in s.players) {
    for (final x in [...p.shop.whereType<Tile>(), ...p.ownedTiles]) {
      if (x.isStarter) continue;
      counts[x.letter] =
          (counts[x.letter] ?? 0) + s.tuning.copiesInStar(x.star);
    }
  }
  return counts;
}

void main() {
  final script = TutorialScript.fromJson(_json());
  const me = TutorialScript.person, cpu = TutorialScript.computer;

  GameEngine start() {
    final state = GameEngine.newGame(
      tuning: loadTuning(),
      seed: script.seed,
      names: const ['Ann', 'Pip'],
      botLevels: [null, script.computerLevel],
      startingPlayer: me,
      starters: script.starters,
    );
    return GameEngine(state,
        dictionary: loadDictionary(), items: loadItems());
  }

  // The person's side of a turn, with the calls the app makes.
  void open(GameEngine e) {
    expect(e.state.active, me);
    e.beginTurn();
    script.turnStarted(e);
  }

  /// Draws the person's hand, and checks that the script kept to the
  /// rules: the tiles left in the bag are drawn first, and only then is the
  /// bag refilled. (The Bag row shows the player which tiles are left.)
  void draw(GameEngine e) {
    final p = e.state.activePlayer;
    final inBag = {for (final x in p.bag) x.id};
    final size = e.handSizeOf(p);
    script.beforeDraw(e);
    expect(e.endShop(), isNull);
    final hand = {for (final x in p.hand) x.id};
    expect(hand.length, size);
    if (inBag.length >= size) {
      expect(inBag.containsAll(hand), isTrue);
      expect(p.bagRefilled, isFalse);
    } else {
      expect(hand.containsAll(inBag), isTrue);
      expect(p.bagRefilled, isTrue);
    }
  }

  int slotOf(PlayerState p, String letter) =>
      p.shop.indexWhere((x) => x?.letter == letter);

  void computer(GameEngine e) {
    expect(e.state.active, cpu);
    expect(script.playComputerTurn(e), isTrue);
  }

  void showdownSeen(GameEngine e) {
    expect(e.state.phase, Phase.showdown);
    e.continueFromShowdown();
    if (e.state.phase == Phase.draft) script.draftStarted(e);
  }

  test('every scripted word is in the word list and every item is on', () {
    final dict = loadDictionary();
    final items = {for (final d in loadItems()) d.id};
    for (final r in script.rounds.values) {
      for (final w in [r.word, r.computer?.word]) {
        if (w != null) expect(dict.contains(w), isTrue, reason: w);
      }
      for (final id in [
        r.shopItem,
        r.rerollItem,
        r.computerPick,
        ...?r.draftOffers,
      ]) {
        if (id != null) expect(items, contains(id), reason: id);
      }
    }
  });

  test('the scripted rounds play out as the tutorial tells them', () {
    final e = start();
    final s = e.state;
    final t = s.tuning;
    final p = s.players[me], c = s.players[cpu];
    final supply = _supply(s);
    void submit(String word) => expect(e.submitLetters(word), isNull);

    String hand() => p.hand.map((x) => x.letter).join();
    int owned() => p.ownedTiles.length;

    // Round 1: buy an L (it goes on top of the bag); LEARN loses to PARTS
    // by a little.
    open(e);
    expect(p.shop.map((x) => x?.letter).join(), 'LHTUB');
    expect(e.buy(slotOf(p, 'L')), isNull);
    expect(p.bag.first.letter, 'L');
    expect(p.coins, t.startingCoins - t.rarities[0].cost);
    draw(e);
    expect(hand(), 'LEARN');
    submit('LEARN');
    computer(e);
    expect([c.tilesLeft, c.bagRefilled], [4, false]);
    var r = s.lastResult!;
    expect(r.scores[me].total, 8);
    expect(r.scores[cpu].total, 9);
    expect(r.loser, me);
    expect(p.hp, t.startingHp - t.damageForRound(1));
    expect(p.coins, 10);
    showdownSeen(e);

    // Round 2: the computer goes first, and its bag runs out. The Bag row
    // shows 4 of 9 tiles left. The second and third L forge a Silver; the
    // 6 coins kept earn interest.
    computer(e);
    expect([c.tilesLeft, c.bagRefilled], [4, true]);
    open(e);
    expect([p.tilesLeft, owned()], [4, 9]);
    expect(p.shop.map((x) => x?.letter).join(), 'DLGLC');
    expect(e.wouldFuse(1), isFalse);
    expect(e.buy(1), isNull);
    expect(e.wouldFuse(3), isTrue);
    expect(e.buy(3), isNull);
    expect(e.lastFused.single.star, 1);
    expect(p.bag.first.star, 1);
    expect(e.handSizeOf(p), t.handSize + 1);
    expect(p.coins, 6);
    expect([p.tilesLeft, owned()], [5, 9]);
    draw(e);
    expect(hand(), 'TONSIL');
    submit('TONSIL');
    r = s.lastResult!;
    expect(r.scores[me].total, 17);
    expect(r.scores[cpu].total, 4);
    expect(r.incomeParts![me].interest, 1);
    expect(c.hp,
        t.startingHp - t.damageForRound(2) - t.marginBonusFor(17, 4));
    showdownSeen(e);

    // Round 3: the shop says the bag was refilled (3 of 9 left). Reroll,
    // buy Double Strike for the Silver L, lock the shop with the K in it
    // (too dear for now).
    open(e);
    expect(p.bagRefilled, isTrue);
    expect([p.tilesLeft, owned()], [3, 9]);
    expect(p.shopItem, 'capital');
    expect(e.reroll(), isNull);
    script.afterReroll(e);
    expect(p.shop.map((x) => x?.letter).join(), 'KAEDI');
    expect(p.shopItem, 'double_strike');
    expect(e.buyItem(), isNull);
    final silver = p.ownedTiles.firstWhere((x) => x.letter == 'L');
    expect(e.attachItem('double_strike', silver.id), isNull);
    expect(p.coins < e.costOf(p.shop[slotOf(p, 'K')]!), isTrue);
    expect(e.toggleLock(), isNull);
    draw(e);
    expect(hand(), 'RETAIL');
    submit('RETAIL');
    computer(e);
    expect([c.tilesLeft, c.bagRefilled], [2, false]);
    r = s.lastResult!;
    expect(r.scores[me].total, 26);
    expect(r.scores[cpu].total, 16);
    expect(r.loser, cpu);
    showdownSeen(e);

    // The draft: the computer has less HP, so it picks first.
    expect(s.phase, Phase.draft);
    expect(s.draft!.offers, script.rounds[3]!.draftOffers);
    expect(s.draft!.picker, cpu);
    expect(e.draftPick(script.computerDraftPick(e)!), isNull);
    expect(s.draft!.picker, me);
    expect(e.draftPick(s.draft!.remaining.first), isNull);

    // Round 4: the computer plays itself; the locked shop kept the K, which
    // goes on top of the bag (4 of 10 left).
    expect(s.round, 4);
    expect(script.playComputerTurn(e), isFalse);
    playAny(e, const ['rain', 'tars', 'arts', 'rats', 'star', 'tear', 'oats',
      'spa', 'sap', 'ape', 'pea', 'ear', 'era', 'are', 'eat', 'tea', 'ate']);
    open(e);
    expect(p.shop.first?.letter, 'K');
    expect(e.buy(0), isNull);
    expect([p.tilesLeft, owned()], [4, 10]);
    draw(e);
    expect(hand(), 'KLINOS');

    // No tile was made or lost along the way.
    expect(_supply(s), supply);
  });
}
