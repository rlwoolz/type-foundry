import 'package:flutter_test/flutter_test.dart';

import 'package:type_foundry/engine/bot.dart';
import 'package:type_foundry/engine/game_engine.dart';
import 'package:type_foundry/engine/game_state.dart';
import 'package:type_foundry/engine/tile.dart';
import 'package:type_foundry/engine/word_finder.dart';

import 'test_helpers.dart';

Tile starter(int id, String letter) =>
    Tile(id: id, letter: letter, kind: TileKind.starter);

/// Puts exactly [tiles] in the active player's hand, in the spell phase.
GameEngine withHand(List<Tile> Function(GameEngine e) tiles) {
  final e = newEngine(items: loadItems());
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
              letter: 'Q',
              kind: TileKind.shop,
              rarity: e.t.rarityIndexOf('Q'),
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

  test('two bots play a whole game with items, the same way every time', () {
    final words = botGame(5);
    expect(words.where((w) => w.isNotEmpty), isNotEmpty);
    expect(botGame(5), words);
  });
}
