import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:type_foundry/engine/item.dart';
import 'package:type_foundry/engine/tuning.dart';

void main() {
  late Tuning t;

  setUp(() {
    t = Tuning.fromJson(
        jsonDecode(File('assets/config/tuning.json').readAsStringSync()));
  });

  test('tuning.json parses and matches the plan', () {
    expect(t.handSize, 5);
    expect(t.maxHandSize, 10);
    expect(t.startingHp, 100);
    expect(t.rarities.map((r) => r.id), ['common', 'uncommon', 'rare', 'epic']);
    // Every letter but Q, which is not in the game.
    final letters = t.rarities.expand((r) => r.letters.split('')).toSet();
    expect(letters.length, 25);
    expect(letters, isNot(contains('Q')));
    expect(t.starters, ['A', 'E', 'I', 'O']);
    expect(t.randomStarters, 4);
    expect(t.randomStarterPool, ['D', 'N', 'R', 'T', 'L', 'S']);
    expect(t.starterCount, 8);
  });

  test('empty JSON falls back to defaults that equal tuning.json', () {
    final fromDefaults = Tuning.defaultTuning();
    expect(fromDefaults.toJson(), t.toJson());
  });

  test('rarerLettersRise follows the shop odds', () {
    expect(t.rarerLettersRise, isTrue);
    final flat = Tuning.fromJson({
      ...t.toJson(),
      'shopOdds': [
        {'fromRound': 1, 'weights': [44, 26, 17, 13]},
      ],
    });
    expect(flat.rarerLettersRise, isFalse);
  });

  test('a wide margin can also need a minimum lead in points', () {
    // 6 against 2 is three times the score, but only 4 points apart.
    final base = t.damageForRound(1), most = t.marginBonuses.last.bonus;
    final some = t.marginBonuses.first.bonus;
    // (With a pass counting as the 0 points it scores.)
    final json = {...t.toJson(), 'marginPassScore': 0};
    final open = Tuning.fromJson({...json, 'marginMinDifference': 0});
    expect(open.damage(1, 6, 2), base + t.marginBonuses[1].bonus);
    final gated = Tuning.fromJson({...json, 'marginMinDifference': 5});
    expect(gated.damage(1, 6, 2), base);
    expect(gated.damage(1, 10, 5), base + some);
    final middle = t.marginBonuses[1].bonus;
    expect(gated.damage(1, 15, 5), base + middle);
    expect(gated.damage(1, 24, 5), base + middle);
    expect(gated.damage(1, 25, 5), base + most);
    expect(gated.damage(1, 4, 0), base);
    expect(gated.damage(1, 5, 0), base + most);
    // Which bonus applied: the one with the most extra damage among those
    // met.
    expect(gated.marginTierFor(10, 9), isNull);
    expect(gated.marginTierFor(6, 2), isNull);
    expect(gated.marginTierFor(15, 10), isNull);
    expect(gated.marginTierFor(20, 10)!.ratio, t.marginBonuses.first.ratio);
    expect(gated.marginTierFor(30, 10)!.ratio, t.marginBonuses[1].ratio);
    expect(gated.marginTierFor(50, 10)!.ratio, t.marginBonuses.last.ratio);
    expect(gated.marginBonusFor(20, 10), some);
    // How big the win is: 0 for none, then 1, 2, 3 by the bonus.
    expect([
      for (final w in [15, 20, 30, 49, 50]) gated.marginLevelFor(w, 10),
    ], [0, 1, 2, 2, 3]);
    expect(gated.marginLevelFor(5, 0), 3);
    expect(gated.marginLevelFor(4, 0), 0);
  });

  test('for the margin bonus a pass counts as a number of points', () {
    final base = t.damageForRound(1);
    final bonuses = [for (final m in t.marginBonuses) m.bonus];
    final ratios = [for (final m in t.marginBonuses) m.ratio];
    final gap = t.marginMinDifference, pass = t.marginPassScore;
    expect(pass, greaterThan(0));
    expect(t.marginScoreOf(0), pass);
    expect(t.marginScoreOf(pass + 1), pass + 1);
    expect(t.marginCountsPass(0), isTrue);
    expect(t.marginCountsPass(pass), isFalse);
    // Against a pass every score gives what it gives against a word of
    // that many points.
    for (var score = 0; score <= ratios.last * pass + 1; score++) {
      expect(t.damage(1, score, 0), t.damage(1, score, pass));
    }
    // The lead is counted from there too.
    expect(t.damage(1, pass + gap - 1, 0), base);
    // The biggest win needs its ratio of that score.
    final most = (ratios.last * pass).ceil();
    expect(t.damage(1, most, 0), base + bonuses.last);
    expect(t.marginLevelFor(most, 0), bonuses.length);
    expect(t.marginLevelFor(most - 1, 0), lessThan(bonuses.length));
    // 0 switches it off: any word of the minimum lead against a pass is
    // the biggest win.
    final off = Tuning.fromJson({...t.toJson(), 'marginPassScore': 0});
    expect(off.marginScoreOf(0), 0);
    expect(off.marginCountsPass(0), isFalse);
    expect(off.damage(1, gap, 0), base + bonuses.last);
  });

  test('a single key can be overridden', () {
    final custom = Tuning.fromJson({'handSize': 6});
    expect(custom.handSize, 6);
    expect(custom.startingHp, Tuning.defaultTuning().startingHp);
  });

  test('round lookups', () {
    expect(t.stipendForRound(1), 4);
    expect(t.stipendForRound(10), 7);
    expect(t.stipendForRound(12), 7);
    expect(t.stipendForRound(13), 8);
    expect(t.stipendForRound(15), 8);
    expect(t.damageForRound(1), 5);
    expect(t.damageForRound(2), 6);
    expect(t.damageForRound(12), 16);
    expect(t.damageForRound(13), 17);
    expect(t.damageForRound(15), 19);
    // The first 12 rounds cost as much as the old steps of 6, 9, 12 and 15.
    expect([for (var r = 1; r <= 12; r++) t.damageForRound(r)].reduce((a, b) => a + b), 126);
    expect(t.lengthMultiplierFor(3), 1.0);
    expect(t.lengthMultiplierFor(5), 1.25);
    expect(t.lengthMultiplierFor(7), 1.75);
    expect(t.lengthMultiplierFor(8), 2.0);
    expect(t.lengthMultiplierFor(9), 2.5);
    expect(t.lengthMultiplierFor(10), 3.0);
    expect(t.lengthMultiplierFor(11), 3.0);
    expect(t.handSizeFor(0), 5);
    expect(t.handSizeFor(2), 7);
    expect(t.handSizeFor(5), 10);
    expect(t.handSizeFor(9), 10);
    expect(t.maxTilesInHand, 10);
    expect(t.maxDraw, 10);
    expect(t.shopWeightsForRound(1), [73, 25, 2, 0]);
    expect(t.shopWeightsForRound(4), [55, 31, 12, 2]);
    expect(t.shopWeightsForRound(20), [20, 30, 30, 20]);
    expect(t.rarityIndexOf('z'), 3);
    expect(t.rarityIndexOf('E'), 0);
  });

  test('an old single copiesToFuse number still loads, for every star', () {
    final old = Tuning.fromJson({'copiesToFuse': 3});
    expect(old.copiesToFuse, [3, 3]);
    expect(old.copiesInStar(2), 9);
    expect(() => Tuning.fromJson({'copiesToFuse': [3, 1]}),
        throwsFormatException);
  });

  test('bad tuning is rejected', () {
    expect(
      () => Tuning.fromJson({
        'shopOdds': [
          {'fromRound': 1, 'weights': [100]},
        ],
      }),
      throwsFormatException,
    );
  });

  test('items.json parses with known effects', () {
    final json =
        jsonDecode(File('assets/config/items.json').readAsStringSync()) as List;
    final items = parseItems(json);
    expect(items.length, 12);
    // Ids are unique, switched-off items included.
    expect(json.map((e) => (e as Map)['id']).toSet().length, json.length);
  });
}
