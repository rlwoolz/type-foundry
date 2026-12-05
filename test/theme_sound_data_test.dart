import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import 'package:type_foundry/engine/bot.dart';
import 'package:type_foundry/engine/tuning.dart';
import 'package:type_foundry/ui/sound/sounds.dart';
import 'package:type_foundry/ui/strings.dart';
import 'package:type_foundry/ui/theme/game_theme.dart';

Map<String, dynamic> _json(String path) =>
    Map<String, dynamic>.from(jsonDecode(File(path).readAsStringSync()) as Map);

void main() {
  final app = _json('assets/config/app.json');
  final ids = [for (final id in app['themes'] as List) id as String];
  final pubspec = File('pubspec.yaml').readAsStringSync();

  test('app.json lists the default theme among its themes', () {
    expect(ids, contains(app['theme']));
  });

  // Swapping the skin must never hit a missing key: every theme defines
  // everything the default theme does.
  for (final id in ids) {
    test('theme "$id" has every key the default theme has', () {
      final base = _json('assets/themes/${app['theme']}/theme.json');
      final j = _json('assets/themes/$id/theme.json');
      for (final section in ['colors', 'sizes', 'durationsMs', 'layout']) {
        final want = (base[section] as Map).keys.toSet();
        final have = (j[section] as Map).keys.toSet();
        expect(want.difference(have), isEmpty,
            reason: '$id theme.json: $section is missing keys');
      }
      final theme = GameTheme.fromJson(j, basePath: 'assets/themes/$id/');
      expect(theme.id, id);
      final tuning = Tuning.fromJson(_json('assets/config/tuning.json'));
      for (final r in tuning.rarities) {
        expect(theme.rarityColors, contains(r.id), reason: '$id: rarity colour');
      }
      expect(theme.starBorders.length, tuning.stars.length);
      expect(pubspec, contains('- assets/themes/$id/'),
          reason: 'pubspec.yaml must list the theme folder');
    });
  }

  test('sounds.json has a sound for every effect, and the files exist', () {
    final config = SoundConfig.fromJson(_json('assets/sounds/sounds.json'),
        dir: 'assets/sounds/');
    for (final s in Sfx.values) {
      final spec = config.effects[s];
      expect(spec, isNotNull, reason: 'no sound for ${s.name}');
      expect(File(spec!.asset).existsSync(), isTrue, reason: spec.asset);
      expect(spec.volume, inInclusiveRange(0, 1));
    }
    expect(config.volume, inInclusiveRange(0, 1));
    expect(pubspec, contains('- assets/sounds/'));
  });

  test('bots.json: valid levels, a name and note for each, real items', () {
    // fromJson throws on an unknown shop policy.
    final bots = BotConfig.fromJson(_json('assets/config/bots.json'));
    expect(bots.levels, isNotEmpty);
    expect(Strings.botLevelNames, hasLength(bots.levels.length));
    expect(Strings.botLevelNotes, hasLength(bots.levels.length));
    expect(bots.defaultLevel, inInclusiveRange(1, bots.levels.length));
    for (final l in bots.levels) {
      expect(l.skill.vocabulary, inInclusiveRange(0, 1));
      expect(l.skill.sight, inInclusiveRange(0, 1));
    }
    // The computer drafts only items that are switched on.
    final items = {
      for (final i in jsonDecode(File('assets/config/items.json')
          .readAsStringSync()) as List)
        if ((i as Map)['enabled'] != false) i['id']
    };
    expect(items.containsAll(bots.draftOrder), isTrue);
    expect(Strings.aiNames, isNotEmpty);
  });
}
