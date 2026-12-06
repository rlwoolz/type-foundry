import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';

import 'package:type_foundry/engine/bot.dart';
import 'package:type_foundry/engine/game_engine.dart';
import 'package:type_foundry/engine/game_state.dart';
import 'package:type_foundry/engine/tile.dart';
import 'package:type_foundry/engine/tuning.dart';
import 'package:type_foundry/engine/word_finder.dart';
import 'package:type_foundry/engine/word_list.dart';

import 'test_helpers.dart';

Tile starter(int id, String letter) =>
    Tile(id: id, letter: letter, kind: TileKind.starter);

/// Puts exactly [tiles] in the active player's hand, in the spell phase.
GameEngine withHand(List<Tile> Function(GameEngine e) tiles) {
  final e = newEngine(items: loadItems(all: true));
  toSpell(e);
  e.state.activePlayer.hand
    ..clear()
    ..addAll(tiles(e));
  return e;
}

Bot perfectBot({SpellingSkill skill = SpellingSkill.perfect}) =>
    Bot(policy: shopPolicies.first, finder: loadWordFinder(), skill: skill);

/// Plays a whole game between two bots; returns every word played.
List<String> botGame(int seed) {
  final e = newEngine(seed: seed, items: loadItems());
  final bots = [
    for (var i = 0; i < 2; i++)
      Bot(
        policy: shopPolicies[i + 1],
        finder: loadWordFinder(),
        skill: const SpellingSkill(vocabulary: 0.6, sight: 0.8),
        seed: seed * 2 + i,
      ),
  ];
  var steps = 0;
  final s = e.state;
  while (s.phase != Phase.gameOver) {
    if (++steps > 5000) fail('the game did not end');
    switch (s.phase) {
      case Phase.handoff:
        e.beginTurn();
      case Phase.shop:
        bots[s.active].shop(e);
        expect(e.endShop(), isNull);
      case Phase.spell:
        bots[s.active].spell(e);
      case Phase.showdown:
        e.continueFromShowdown();
      case Phase.draft:
        expect(e.draftPick(bots[s.draft!.picker].pickDraft(e)), isNull);
      case Phase.gameOver:
        break;
    }
  }
  expect(s.winner, isNotNull);
  return [for (final r in s.history) for (final b in r.scores) b.word];
}

void main() {
  test('the anagram index files words under their sorted letters', () {
    expect(WordFinder.keyOf('tea'), 'AET');
    expect(loadWordFinder().wordsFor('AET'), containsAll(['ATE', 'EAT', 'TEA']));
    expect(loadWordFinder().wordsFor('QQQ'), isEmpty);
  });

  test('the index built a slice at a time is the same', () async {
    var pauses = 0;
    final f = await WordFinder.build(WordList.plain(['tea', 'eat', 'ate', 'tee']),
        pause: () async => pauses++, slice: 2);
    expect(pauses, 2);
    expect(f.wordsFor('AET'), ['TEA', 'EAT', 'ATE']);
    expect(f.wordsFor('EET'), ['TEE']);
  });

  test('the word file groups words from most to least common', () {
    final list = WordList.parse('# a comment\n'
        '#tier 10\ncat\nhouse\n'
        '#tier 80\nzax\n\n'
        '#tier 100\nAIOLI\n');
    expect(list.groups, [
      ['cat', 'house'],
      ['zax'],
      ['aioli'],
    ]);
    final f = WordFinder.fromList(list);
    expect(f.commonSpan('CAT'), (0.0, 0.5));
    expect(f.commonSpan('zax'), (0.5, 0.25));
    expect(f.commonSpan('aioli'), (0.75, 0.25));
    expect(f.commonSpan('unknown'), (0.0, 1.0));

    // The real list: everyday words come first, odd ones last.
    final real = loadWordFinder();
    expect(real.commonSpan('house').$1, lessThan(real.commonSpan('zax').$1));
    expect(real.commonSpan('zax').$1, lessThan(real.commonSpan('aioli').$1));
  });

  test('a bot that knows half the words knows the common ones', () {
    final list = WordList([
      ['cat', 'act'],
      ['tac'],
    ]);
    final f = WordFinder.fromList(list);
    for (var seed = 0; seed < 20; seed++) {
      final b = Bot(
          policy: shopPolicies.first,
          finder: f,
          skill: const SpellingSkill(vocabulary: 0.6),
          seed: seed);
      final e = newEngine(seed: seed);
      toSpell(e);
      final p = e.state.activePlayer;
      p.discard.addAll(p.hand);
      p.hand
        ..clear()
        ..addAll([
          shopTile(e.state.nextTileId++, 'C', e.t),
          shopTile(e.state.nextTileId++, 'A', e.t),
          shopTile(e.state.nextTileId++, 'T', e.t),
        ]);
      // "TAC" is in the least common third: a 60% vocabulary never has it.
      expect(b.bestPlay(e)?.word, isNot('TAC'));
    }
  });

  test('a computer player is saved with its level; old saves are people', () {
    final s = GameEngine.newGame(
        tuning: loadTuning(), seed: 5, names: ['Ann', 'AI Bob'],
        botLevels: [null, 4]);
    expect(s.players[0].isBot, isFalse);
    expect(s.players[1].botLevel, 4);
    final back = GameState.fromJson(
        jsonDecode(jsonEncode(s.toJson())) as Map<String, dynamic>);
    expect(back.players[0].botLevel, isNull);
    expect(back.players[1].botLevel, 4);
    expect(back.players[1].botSeed, s.players[1].botSeed);
    // A computer player does not change the deal.
    final people = GameEngine.newGame(
        tuning: loadTuning(), seed: 5, names: ['Ann', 'Bob']);
    expect(people.startingPlayer, s.startingPlayer);
    expect([for (final x in people.players[1].bag) x.letter],
        [for (final x in s.players[1].bag) x.letter]);
  });

  test('levels: easiest first, the policy fixed by the seed, best drafting',
      () {
    final config = BotConfig.fromJson({
      'draftOrder': ['capital', 'lucky'],
      'levels': [
        {'vocabulary': 0.2, 'sight': 0.5, 'policies': ['roller']},
        {'policies': ['saver', 'chaser'], 'draft': 'best'},
      ],
    });
    final easy = config.botFor(1);
    expect(easy.policy.name, 'roller');
    expect(easy.skill.vocabulary, 0.2);
    expect(easy.draftOrder, isNull);
    final hard = config.botFor(2, seed: 7);
    expect(hard.skill.vocabulary, 1.0);
    expect(hard.draftOrder, ['capital', 'lucky']);
    expect(config.botFor(2, seed: 7).policy, hard.policy);
    expect({for (var s = 0; s < 20; s++) config.botFor(2, seed: s).policy.name},
        {'saver', 'chaser'});
    // Out of range clamps.
    expect(config.botFor(9).draftOrder, isNotNull);

    // Best drafting: the first item of the order that is on offer.
    final e = newEngine(items: loadItems());
    e.state.draft = Draft(
        offers: ['serif', 'lucky', 'anchor'],
        order: [0, 1],
        reason: DraftReason.coinToss);
    expect(hard.pickDraft(e), 'lucky');
    e.state.draft = Draft(
        offers: ['serif', 'anchor'], order: [0, 1], reason: DraftReason.coinToss);
    expect(['serif', 'anchor'], contains(hard.pickDraft(e)));
  });

  test('a bot picks the best word and puts a Capital tile first', () {
    final e = withHand((e) => [
          starter(901, 'A'),
          starter(902, 'T'),
          Tile(
              id: 900,
              letter: 'C',
              kind: TileKind.shop,
              rarity: e.t.rarityIndexOf('C'),
              items: ['capital']),
        ]);
    final play = perfectBot().bestPlay(e)!;
    // ACT scores 5; CAT has the Capital tile first: 5 x 1.5.
    expect(play.word, 'CAT');
    final check = e.checkWord([for (final x in play.tiles) x.id]);
    expect(check.isOk, isTrue);
    expect(play.score, check.preview!.total);
  });

  test('a bot plays a Chameleon tile as a vowel when that makes a word', () {
    final e = withHand((e) => [
          Tile(
              id: 900,
              letter: 'Z',
              kind: TileKind.shop,
              rarity: e.t.rarityIndexOf('Z'),
              items: ['chameleon']),
          starter(901, 'T'),
          starter(902, 'N'),
        ]);
    final bot = perfectBot();
    final play = bot.bestPlay(e)!;
    expect(play.playAs.keys, [900]);
    expect('AEIOU'.contains(play.playAs[900]!), isTrue);
    final player = e.state.activePlayer;
    bot.spell(e);
    expect(player.submission!.word, play.word);
  });

  test('a bot that knows no words passes', () {
    final e = withHand((e) => [
          for (final (i, l) in 'TEA'.split('').indexed) starter(900 + i, l)
        ]);
    final bot = perfectBot(skill: const SpellingSkill(vocabulary: 0));
    expect(bot.bestPlay(e), isNull);
    final player = e.state.activePlayer;
    bot.spell(e);
    expect(player.submission!.isPass, isTrue);
  });

  test('a bot puts each item where it suits', () {
    final e = newEngine(items: loadItems());
    e.beginTurn();
    final t = e.t;
    final p = e.state.activePlayer;
    // Silver A (6, starter A too), K (5), E (2, starter E too), U (2).
    final a = shopTile(900, 'A', t, star: 1), k = shopTile(901, 'K', t);
    final ee = shopTile(902, 'E', t), u = shopTile(903, 'U', t);
    p.discard
      ..clear()
      ..addAll([a, k, ee, u]);
    p.itemTray
      ..clear()
      ..addAll(['twin', 'bridge', 'mirror', 'double_strike']);
    perfectBot().attachItems(e);
    // Twin: the best tile whose letter the player owns twice.
    expect(a.items, contains('twin'));
    // Bridge: a consonant.
    expect(k.items, contains('bridge'));
    // Ligature (id mirror): a cheap tile, to sit between big ones.
    expect([...ee.items, ...u.items], contains('mirror'));
    // Double Strike: the most valuable tile with a free slot.
    expect(a.items, contains('double_strike'));
  });

  test('a collector buys toward a Silver of a new letter, not a second Silver',
      () {
    for (final (name, buysK) in [('collector', false), ('balanced', true)]) {
      final e = newEngine(items: loadItems());
      e.beginTurn();
      final t = e.t;
      final p = e.state.activePlayer;
      p.bag.addAll([shopTile(900, 'K', t, star: 1), shopTile(901, 'B', t)]);
      p.shop
        ..clear()
        ..addAll([shopTile(902, 'K', t), shopTile(903, 'B', t)]);
      // Enough for one buy above the interest reserve, not for a reroll.
      p.coins = t.interestStep + e.costOf(p.shop[0]!);
      Bot(policy: shopPolicyNamed(name)).shop(e);
      expect(p.shop[0] == null, buysK, reason: name);
      expect(p.shop[1] == null, !buysK, reason: name);
    }
  });

  test('a patient bot starts a letter only from a pair of cheap letters', () {
    for (final (name, buysT, buysL) in [
      ('patient', false, true),
      ('balanced', true, false),
    ]) {
      final e = newEngine(items: loadItems());
      e.beginTurn();
      final t = e.t;
      final p = e.state.activePlayer;
      // One T, a pair of L (cheap) and a pair of K (not cheap).
      p.shop
        ..clear()
        ..addAll([
          shopTile(900, 'T', t),
          shopTile(901, 'L', t),
          shopTile(902, 'L', t),
          shopTile(903, 'K', t),
          shopTile(904, 'K', t),
        ]);
      // Coins for the cheap letters above balanced's reserve; too few for
      // the patient bot to reroll.
      p.coins = t.interestStep + 3 * e.costOf(p.shop[0]!);
      final bot = Bot(policy: shopPolicyNamed(name))..shop(e);
      List<String> owned() =>
          [for (final x in p.ownedTiles) if (!x.isStarter) x.letter];
      expect(owned().contains('T'), buysT, reason: name);
      expect(owned().where((l) => l == 'L').length, buysL ? 2 : 0,
          reason: name);
      expect(owned(), isNot(contains('K')), reason: name);
      if (name == 'patient') expect(bot.stats.rerolls, 0);
    }
  });

  test('a patient bot rerolls only with coins above full interest', () {
    for (final spare in [false, true]) {
      final e = newEngine(items: loadItems());
      e.beginTurn();
      final t = e.t;
      final p = e.state.activePlayer;
      p.shop.fillRange(0, p.shop.length, null);
      p.coins = t.interestStep * t.interestCap + t.rerollCost - (spare ? 0 : 1);
      final bot = Bot(policy: shopPolicyNamed('patient'))..shop(e);
      expect(bot.stats.rerolls > 0, spare);
      expect(p.coins, greaterThanOrEqualTo(
          spare ? 0 : t.interestStep * t.interestCap));
    }
  });

  test('a focused bot collects at most 4 letters at once', () {
    for (final ownedLetters in ['DGB', 'DGBC']) {
      final e = newEngine(items: loadItems());
      e.beginTurn();
      final t = e.t;
      final p = e.state.activePlayer;
      p.bag.addAll([
        for (final (i, l) in ownedLetters.split('').indexed)
          shopTile(900 + i, l, t),
      ]);
      p.shop
        ..clear()
        ..addAll([shopTile(910, 'T', t)]);
      // Enough for the T above its reserve, not for a reroll after it.
      p.coins = t.interestStep + e.costOf(p.shop[0]!);
      Bot(policy: shopPolicyNamed('focused')).shop(e);
      final boughtT = p.ownedTiles.any((x) => !x.isStarter && x.letter == 'T');
      expect(boughtT, ownedLetters.length < 4, reason: ownedLetters);
    }
  });

  test('a bot that may remove a starter removes one it has another tile of',
      () {
    final t = Tuning.fromJson(
        loadTuning().toJson()..['topStarRemovesStarter'] = true);
    final e = newEngine(tuning: t, items: loadItems());
    e.beginTurn();
    final p = e.state.activePlayer;
    p.bag.add(shopTile(900, 'E', t));
    p.starterRemovals = 1;
    p.coins = 0;
    final bot = Bot(policy: shopPolicyNamed('saver'))..shop(e);
    expect(p.starterRemovals, 0);
    expect(bot.stats.startersRemoved, 1);
    expect([for (final x in p.ownedTiles) if (x.isStarter) x.letter],
        isNot(contains('E')));
  });

  test('a bot attaches items to its most valuable tile with room', () {
    final e = newEngine(items: loadItems());
    e.beginTurn();
    final t = e.t;
    final p = e.state.activePlayer;
    final cheap = shopTile(900, 'E', t);
    final silver = shopTile(901, 'K', t, star: 1);
    p.bag.addAll([cheap, silver]);
    p.itemTray.addAll(['double_strike', 'lucky', 'serif']);
    perfectBot().attachItems(e);
    expect(silver.items, ['double_strike', 'lucky']);
    expect(cheap.items, ['serif']);
    expect(p.itemTray, isEmpty);
  });

  test('a bot buys the item for sale if it has coins to spare and room', () {
    final t = Tuning.fromJson(
        {...loadTuning().toJson(), 'shopItemFromRound': 1, 'shopItemCost': 6});
    final e = newEngine(tuning: t, items: loadItems());
    e.beginTurn();
    final p = e.state.activePlayer;
    final k = shopTile(900, 'K', t);
    p.bag.add(k);
    final id = p.shopItem!;
    // No letters on offer, so only the item is in question.
    p.shop.fillRange(0, p.shop.length, null);
    // Saver keeps its interest reserve: not enough to spare.
    p.coins = t.interestStep * t.interestCap + t.shopItemCost - 1;
    final saver = Bot(policy: shopPolicyNamed('saver'))..shop(e);
    expect(saver.stats.itemsBought, isEmpty);

    // With more coins it buys the item first, and attaches it.
    p.shop.fillRange(0, p.shop.length, null);
    p.shopItem = id;
    p.coins = t.interestStep * t.interestCap + t.shopItemCost;
    final rich = Bot(policy: shopPolicyNamed('saver'))..shop(e);
    expect(rich.stats.itemsBought.map((x) => x.$1), contains(id));
    expect(p.itemTray, isEmpty);
  });

  test('a bot puts Arrow on a cheap tile and never two of an item on one', () {
    // Arrow is switched off; its effect still works.
    final e = newEngine(items: loadItems(all: true));
    e.beginTurn();
    final t = e.t;
    final p = e.state.activePlayer;
    final cheap = shopTile(900, 'E', t);
    final mid = shopTile(901, 'D', t);
    final silver = shopTile(902, 'K', t, star: 1);
    p.bag.addAll([cheap, mid, silver]);
    p.itemTray.addAll(['arrow', 'lucky', 'lucky']);
    perfectBot().attachItems(e);
    expect(cheap.items, ['arrow']);
    expect(silver.items, ['lucky']);
    expect(mid.items, ['lucky']);
  });

  test('two bots play a whole game with items, the same way every time', () {
    final words = botGame(5);
    expect(words.where((w) => w.isNotEmpty), isNotEmpty);
    expect(botGame(5), words);
  });
}
