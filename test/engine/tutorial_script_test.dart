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

  void draw(GameEngine e) {
    script.beforeDraw(e);
    expect(e.endShop(), isNull);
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

    // Round 1: buy an L, put it into play, buy another; SLATE loses to
    // PARTS by a little.
    open(e);
    expect(p.shop.map((x) => x?.letter).join(), 'LHLUB');
    expect(e.buy(slotOf(p, 'L')), isNull);
    expect(e.putIntoPlay(p.bench.single.id), isNull);
    expect(e.buy(slotOf(p, 'L')), isNull);
    expect(p.coins, t.startingCoins - 2 * t.rarities[0].cost);
    draw(e);
    expect(p.hand.map((x) => x.letter).join(), 'SLATE');
    submit('SLATE');
    computer(e);
    var r = s.lastResult!;
    expect(r.scores[me].total, 8);
    expect(r.scores[cpu].total, 9);
    expect(r.loser, me);
    expect(p.hp, t.startingHp - t.damageForRound(1));
    expect(p.coins, 8);
    showdownSeen(e);

    // Round 2: the computer goes first; the third L makes a Silver; the
    // 6 coins kept earn interest.
    computer(e);
    open(e);
    final slot = slotOf(p, 'L');
    expect(e.wouldFuse(slot), isTrue);
    expect(e.buy(slot), isNull);
    expect(e.lastFused.single.star, 1);
    expect(e.handSizeOf(p), t.handSize + 1);
    expect(p.coins, 6);
    draw(e);
    submit('STOLEN');
    r = s.lastResult!;
    expect(r.scores[me].total, 17);
    expect(r.scores[cpu].total, 4);
    expect(r.incomeParts![me].interest, 1);
    expect(c.hp, t.startingHp - t.damageForRound(2) - 2);
    showdownSeen(e);

    // Round 3: reroll, buy Double Strike for the Silver L, lock the shop
    // with the K in it (too dear for now).
    open(e);
    expect(p.shopItem, 'capital');
    expect(e.reroll(), isNull);
    script.afterReroll(e);
    expect(p.shop.map((x) => x?.letter).join(), 'KAEDI');
    expect(p.shopItem, 'double_strike');
    expect(e.buyItem(), isNull);
    final silver = p.deck.firstWhere((x) => x.letter == 'L');
    expect(e.attachItem('double_strike', silver.id), isNull);
    expect(p.coins < e.costOf(p.shop[slotOf(p, 'K')]!), isTrue);
    expect(e.toggleLock(), isNull);
    draw(e);
    submit('TONSIL');
    computer(e);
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

    // Round 4: the computer plays itself; the locked shop kept the K.
    expect(s.round, 4);
    expect(script.playComputerTurn(e), isFalse);
    playAny(e, const ['rain', 'tars', 'arts', 'rats', 'star', 'tear']);
    open(e);
    expect(p.shop.first?.letter, 'K');
    expect(e.buy(0), isNull);
    expect(e.putIntoPlay(p.bench.firstWhere((x) => x.letter == 'K').id),
        isNull);
    draw(e);
    expect(p.hand.map((x) => x.letter).join(), 'KLINES');

    // No tile was made or lost along the way.
    expect(_supply(s), supply);
  });
}
