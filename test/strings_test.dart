import 'package:flutter_test/flutter_test.dart';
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
    test('Losing HP gives the loss by round and the wide-margin rule', () {
      final text = Strings.damageRule(t);
      expect(text, contains('2 HP in rounds 1 to 3'));
      expect(text, contains('5 HP in rounds 10 to 12'));
      expect(text, contains('From round 13 on'));
      expect(text, contains('1 extra HP if the winner scored at least 1.5'));
      expect(text, contains('2 extra HP if the winner scored at least 2 '));
      expect(text.contains('points apart'), t.marginMinDifference > 0);

      final gated =
          Tuning.fromJson({...t.toJson(), 'marginMinDifference': 5});
      expect(Strings.damageRule(gated), contains('at least 5 points apart'));
    });

    test('says Health Points before it says HP', () {
      final first = Strings.howToPlaySections(t).first.body;
      expect(first, contains(Strings.hpLong));
    });
  });

  test('every item text is a full sentence about points or the turn', () {
    for (final d in book.values) {
      final text = Strings.itemText(d);
      expect(text, endsWith('.'), reason: d.id);
      expect(text.contains('×') || text.contains('+'), isFalse, reason: d.id);
    }
  });
}
