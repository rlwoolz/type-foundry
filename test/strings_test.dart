import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:type_foundry/engine/game_state.dart';
import 'package:type_foundry/engine/item.dart';
import 'package:type_foundry/engine/scoring.dart';
import 'package:type_foundry/engine/tile.dart';
import 'package:type_foundry/engine/tuning.dart';
import 'package:type_foundry/ui/strings.dart';

import 'engine/test_helpers.dart';

void main() {
  final t = loadTuning();
  final book = itemsById(loadItems(all: true));

  List<Tile> starters(String word) => [
        for (var i = 0; i < word.length; i++)
          Tile(id: i, letter: word[i], kind: TileKind.starter),
      ];

  test('no two title tiles of one colour sit side by side', () {
    final title = Strings.gameTitle.toUpperCase().replaceAll(' ', '');
    for (final ch in Strings.titleStarterLetters.split('')) {
      expect(title, contains(ch));
    }
    // A starting tile, or the letter's rarity.
    int colour(String ch) => Strings.titleStarterLetters.contains(ch)
        ? -1
        : t.rarityIndexOf(ch);
    for (var i = 1; i < title.length; i++) {
      expect(colour(title[i]), isNot(colour(title[i - 1])),
          reason: '${title[i - 1]}${title[i]}');
    }
  });

  group('the score line while spelling', () {
    test('shows the length bonus, and the rounding when there is some', () {
      final b = scoreWord(starters('SLATE'), 'SLATE', t);
      expect(b.total, 6);
      expect(Strings.scoreParts(b, t),
          '5 tile points × 1.25 for 5 letters = 6.25, rounded to 6');
      final six = scoreWord(starters('STOLEN'), 'STOLEN', t);
      expect(Strings.scoreParts(six, t), '6 tile points × 1.5 for 6 letters');
    });

    test('a short word says where the length bonus starts', () {
      final b = scoreWord(starters('RAT'), 'RAT', t);
      expect(Strings.scoreParts(b, t),
          '3 tile points. Words of 5 or more letters earn a length bonus.');
    });

    test('names the items that add to or multiply the word', () {
      final tiles = [
        shopTile(1, 'L', t)..items.addAll(['consonance', 'capital']),
        ...starters('ANTERN'),
      ];
      final b = scoreWord(tiles, 'LANTERN', t, items: book);
      final text = Strings.scoreParts(b, t);
      expect(text, startsWith('(8 tile points + 5 Consonance)'));
      expect(text, contains('× 1.75 for 7 letters'));
      expect(text, contains('× 1.5 Capital'));
    });
  });

  group('How to play', () {
    test('Losing HP gives the loss by round and the big-win rule', () {
      // The loss by round is short here: the round table has every round.
      expect(
          Strings.damageRule(t),
          'The player whose word scores less loses HP. The loser loses 5 HP '
          'in round 1. The loss grows by 1 HP each round. '
          'In a tie, nobody loses HP.');
      final steps = Tuning.fromJson({
        ...t.toJson(),
        'damageByRound': [6, 6, 9],
        'damageGrowthAfterSchedule': 3,
      });
      expect(
          Strings.damageRule(steps),
          contains('The loser loses 6 HP in round 1. The loss grows as the '
              'game goes on, to 9 HP in round 3. From round 4 on, the loss '
              'grows by 3 HP each round.'));
      final flat = Tuning.fromJson({
        ...t.toJson(),
        'damageByRound': [4, 4],
        'damageGrowthAfterSchedule': 0,
      });
      expect(Strings.damageRule(flat), contains('The loser loses 4 HP each round.'));
      final text = Strings.bigWinRule(t);
      expect(
          text,
          contains('A win by many points costs the loser extra HP. '
              'A big win is a score at least 2 times the loser\'s score, '
              'and it costs 3 extra HP. '
              'A huge win is a score at least 3 times the loser\'s score, '
              'and it costs 6 extra HP. '
              'A crushing win is a score at least 5 times the loser\'s '
              'score, and it costs 9 extra HP. '
              'The loser loses this extra HP only if the two scores are at '
              'least 5 points apart. '
              'For these wins, a pass counts as 3 points.'));
      expect(text.contains('points apart'), t.marginMinDifference > 0);
      // The names, by how big the win is; a level past the last name keeps
      // the last name.
      expect([for (var l = 1; l <= 4; l++) Strings.winName(l)],
          ['Big win', 'Huge win', 'Crushing win', 'Crushing win']);
      expect(Strings.bigWinDamage(9, 3), 'Crushing win −9');
      // The showdown's line after a big win, and what a tap on it says.
      expect(Strings.roundBigWin('Ann', 'Kai', 7, 9, 3),
          'Crushing win for Ann. Kai loses 7 + 9 HP.');
      expect(Strings.bigWinShort('Kai', 9, 3),
          'Crushing win: Kai loses 9 extra HP.');
      expect(Strings.bigWinReason(5.0, 3),
          "A crushing win is a score at least 5 times the loser's score.");
      expect(Strings.passCounts(3), 'A pass counts as 3 points.');
      // With a pass counting as the 0 points it scores.
      final zero = {...t.toJson(), 'marginPassScore': 0};
      expect(
          Strings.bigWinRule(Tuning.fromJson(zero)),
          contains('A pass scores 0 points, so a win of at least 5 points '
              'against a pass is a crushing win.'));
      final open = Tuning.fromJson({...zero, 'marginMinDifference': 0});
      expect(Strings.bigWinRule(open),
          contains('so any win against a pass is a crushing win.'));

      final gated =
          Tuning.fromJson({...t.toJson(), 'marginMinDifference': 5});
      expect(Strings.bigWinRule(gated), contains('at least 5 points apart'));
      // Both are sections of the same chapter.
      final headings = [
        for (final s in Strings.howToPlaySections(t)) s.heading,
      ];
      expect(headings, containsAllInOrder(['Losing HP', Strings.winsHeading]));
    });

    test('says Health Points before it says HP', () {
      final first = Strings.howToPlaySections(t).first.body;
      expect(first, contains(Strings.hpLong));
    });
  });

  test('the forge line names an item that went back, and says why', () {
    const forged = 'Forged! Your K is now Gold. You will draw it this turn.';
    expect(Strings.fused('K', 2), forged);
    expect(
        Strings.fused('K', 2,
            returned: [(id: 'double_strike', repeat: true)], slots: 3),
        '$forged Double Strike went back to your item tray. '
        'A tile cannot hold two of the same item.');
    expect(
        Strings.fused('K', 2,
            returned: [(id: 'full_stop', repeat: false)], slots: 3),
        '$forged A Gold tile holds 3 items, so Full Stop, the item you '
        'attached last, went back to your item tray.');
  });

  test('every item text is a full sentence about points or the turn', () {
    for (final d in book.values) {
      final text = Strings.itemText(d);
      expect(text, endsWith('.'), reason: d.id);
      expect(text.contains('×') || text.contains('+'), isFalse, reason: d.id);
      // With the tuning and on each star too.
      for (final star in [null, 0, 1, 2]) {
        final onTile = Strings.itemText(d, t: t, star: star);
        expect(onTile, endsWith('.'), reason: '${d.id} $star');
        expect(onTile.contains('×') || onTile.contains('+'), isFalse,
            reason: '${d.id} $star');
      }
    }
  });

  test('an item that adds points gives its number for the tile it is on', () {
    expect(t.flatItemsScaleWithStar, isTrue);
    final serif = book['serif']!;
    // Not on a tile yet, or on a tile of the first star: what it grows to.
    const growing = 'Adds 1 point to the tile on each side of this tile. '
        'The bonus is 3 points on a Silver tile and 6 points on a Gold tile.';
    expect(Strings.itemText(serif, t: t), growing);
    expect(Strings.itemText(serif, t: t, star: 0), growing);
    // On a Silver or Gold tile: the number that counts, and why.
    expect(
        Strings.itemText(serif, t: t, star: 1),
        'Adds 3 points to the tile on each side of this tile. That is 1 '
        'point multiplied by 3, because this is a Silver tile.');
    expect(
        Strings.itemText(book['consonance']!, t: t, star: 2),
        'Adds 6 points to your word for each consonant in it. That is 1 '
        'point multiplied by 6, because this is a Gold tile.');
    // Items that multiply say nothing about stars.
    final ds = book['double_strike']!;
    expect(Strings.itemText(ds, t: t, star: 2), Strings.itemText(ds));

    // With the rule off, the plain text.
    final off =
        Tuning.fromJson({...t.toJson(), 'flatItemsScaleWithStar': false});
    expect(Strings.itemText(serif, t: off, star: 2),
        'Adds 1 point to the tile on each side of this tile.');

    // How to play has a section about it, naming the items.
    final shipped = loadItems();
    expect(
        Strings.strongerTileRule(shipped, t),
        'Brackets, Elementary and Consonance add a set number of points. They add more '
        'when they are on a stronger tile: 3 times as many points on a '
        'Silver tile and 6 times as many on a Gold tile. For example, the '
        'bonus from Brackets is 1 point on a plain tile, 3 points on a Silver '
        'tile and 6 points on a Gold tile. Each item\'s card shows the '
        'number for the tile it is on. Items that multiply do not change '
        'with the tile.');
    expect(
        Strings.strongerTileRule([serif], t),
        startsWith('Brackets adds a set number of points. It adds more when '
            'it is on a stronger tile: '));
    expect(Strings.strongerTileRule(shipped, off), isEmpty);
    final sections = Strings.howToPlaySections(t, items: shipped);
    expect(sections.map((s) => s.heading),
        contains('Items on Silver and Gold tiles'));
  });

  test('the tile draw rule mentions extra tiles only when an item adds them',
      () {
    String rule(List<ItemDef> items) => Strings.howToPlaySections(t, items: items)
        .firstWhere((s) => s.heading == Strings.tileDraw)
        .body;
    const extra = 'An item can add extra tiles for one turn. You never draw '
        'more than 10 tiles in a turn.';
    // Magnet is switched off: nothing in the game adds tiles.
    final shipped = rule(loadItems());
    expect(shipped, contains('up to 10 tiles.'));
    expect(shipped, isNot(contains('extra tiles')));
    expect(shipped,
        endsWith('If you sell the tile, your tile draw goes down again.'));
    expect(rule([book['magnet']!]), endsWith(extra));
  });

  test('Ligature adds its neighbours\' numbers, and the same on every tile',
      () {
    final mirror = book['mirror']!;
    const text = 'Adds the points shown on the tiles on both sides of this '
        'tile to this tile. It adds only the numbers shown on those tiles, '
        'not the bonuses from their items.';
    for (final star in [null, 0, 1, 2]) {
      expect(Strings.itemText(mirror, t: t, star: star), text);
    }
    final rule = Strings.scoreRule(loadItems());
    expect(rule, contains('add to the tile (Brackets and Ligature)'));
    expect(
        rule,
        endsWith('Ligature adds only the numbers shown on the tiles beside '
            'it, not the bonuses from those tiles\' items.'));
    expect(rule, contains('add to the whole word (Elementary and Consonance)'));
    expect(
        Strings.itemText(book['elementary']!, t: t),
        'Adds 1 point to your word for each starting tile in it. The bonus '
        'is 3 points on a Silver tile and 6 points on a Gold tile.');
    // The numbers reach the cards (Lucky 1 in 2, Ampersand 4).
    expect(Strings.itemText(book['lucky']!, t: t),
        matches(RegExp('1.in.2.chance')));
    expect(Strings.itemText(book['twin']!, t: t), endsWith('4.'));
    // The spelling screen names the item by its name on screen.
    expect(Strings.itemName('lucky'), 'Horseshoe');
    expect(Strings.itemName('bridge'), 'Bridge');
    expect(Strings.wordScoreLucky('LEARN', 12),
        'LEARN scores 12 points, or more if Horseshoe brings luck.');
    expect(rule, contains('Brackets beside a Double Strike tile adds +2 to it, '
        'not +1'));
  });
  test('How to play says how to sell an item, with the coins of the tuning',
      () {
    final t = Tuning.fromJson(
        jsonDecode(File('assets/config/tuning.json').readAsStringSync()));
    expect(
        Strings.sellItemRule(t),
        'To sell an item you do not want, tap it in your item tray while '
        'you are in your shop, and then tap Sell. An item sells for 3 coins. '
        'An item you bought this turn sells for 7 coins, until you draw your '
        'tiles. You cannot sell an item that is on a tile.');
    final items = Strings.howToPlayChapters(t).last;
    expect([for (final s in items.sections) s.heading],
        containsAllInOrder(['Keeping items', 'Selling items']));
    // Without an item for sale in the shop, nothing is bought this turn.
    final none = Tuning.fromJson({...t.toJson(), 'shopItemFromRound': 0});
    expect(Strings.sellItemRule(none), isNot(contains('this turn')));
    expect(Strings.sellItemRule(none), contains('sells for 3 coins.'));
  });

  group('three players', () {
    test('the showdown says who has the best word and what the others lose',
        () {
      expect(Strings.roundResult(['Ann'], [('Bob', 1), ('Kai', 5)]),
          'Ann has the best word. Bob loses 1 HP and Kai loses 5 HP.');
      expect(Strings.roundResult(['Ann', 'Bob'], [('Kai', 5)]),
          'Ann and Bob have the best word. Kai loses 5 HP.');
      // After a big win, that loser's HP is a sum.
      expect(
          Strings.roundResult(['Ann'], [('Bob', 2), ('Kai', 5)],
              extras: [6, 0]),
          'Ann has the best word. Bob loses 2 + 6 HP and Kai loses 5 HP.');
      expect(Strings.bigWinShort('Bob', 6, 2),
          'Huge win: Bob loses 6 extra HP.');
      expect(Strings.shareWin(['Ann', 'Bob']), 'Ann and Bob share the win!');
      expect(Strings.hpLeft([('Ann', 31), ('Kai', 12), ('Bob', 0)]),
          'HP left: Ann 31, Kai 12, Bob 0');
    });

    test('the draft line names the order', () {
      expect(Strings.draftFirst('Ann', DraftReason.lowerHp),
          'Ann picks first (less HP).');
      expect(
          Strings.draftFirst('Kai', DraftReason.lostLastRound,
              then: ['Ann', 'Bob']),
          'Kai picks first (lost more HP in the last round), then Ann, then '
          'Bob.');
    });

    test('How to play explains the game for three with the tuning\'s numbers',
        () {
      final sections = Strings.howToPlaySections(t);
      String body(String heading) =>
          sections.firstWhere((s) => s.heading == heading).body;
      expect(body('The game'), contains('two or three players'));
      expect(body(Strings.threePlayersHeading),
          contains('The player with the most HP left wins'));
      final hp = body(Strings.threePlayersHpHeading);
      final share = t.damageShareForRound(1, 1, 3);
      expect(
          hp,
          contains('a third of that, rounded to the nearest whole number '
              '($share HP in round 1)'));
      expect(Strings.shareName(0.5), 'half');
      expect(Strings.shareName(0.25), 'a quarter');
      expect(Strings.shareName(0.2), 'a fifth');
      expect(Strings.shareName(0.4), '40%');
      expect(hp, contains('(${t.damageForRound(1)} HP in round 1)'));
      expect(hp, contains('${t.loserBonus} coins for losing'));
      // No section says "both players" any more.
      for (final s in sections) {
        expect(s.body.toLowerCase(), isNot(contains('both players')),
            reason: s.heading);
      }
      // With two players only, nothing mentions three.
      final two = Tuning.fromJson({
        ...jsonDecode(File('assets/config/tuning.json').readAsStringSync())
            as Map<String, dynamic>,
        'maxPlayers': 2,
      });
      for (final s in Strings.howToPlaySections(two)) {
        expect('${s.heading} ${s.body}'.toLowerCase(), isNot(contains('three')),
            reason: s.heading);
      }
    });
  });
}
