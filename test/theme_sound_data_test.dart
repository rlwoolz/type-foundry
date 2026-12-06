import 'dart:convert';
import 'dart:io';
import 'dart:ui' show Color;

import 'package:flutter_test/flutter_test.dart';

import 'package:type_foundry/engine/bot.dart';
import 'package:type_foundry/engine/tuning.dart';
import 'package:type_foundry/ui/sound/sounds.dart';
import 'package:type_foundry/ui/strings.dart';
import 'package:type_foundry/ui/theme/game_theme.dart';
import 'package:type_foundry/ui/widgets/hp_bar.dart';

Map<String, dynamic> _json(String path) =>
    Map<String, dynamic>.from(jsonDecode(File(path).readAsStringSync()) as Map);

void main() {
  final app = _json('assets/config/app.json');
  final ids = [for (final id in app['themes'] as List) id as String];
  final pubspec = File('pubspec.yaml').readAsStringSync();

  test('app.json lists the default theme among its themes', () {
    expect(ids, contains(app['theme']));
  });

  // A theme may name only fonts that ship with the game: a family declared
  // in pubspec.yaml whose files exist, with the font's licence beside them.
  for (final id in ids) {
    test('theme "$id" names only fonts that ship with the game', () {
      final theme = GameTheme.fromJson(_json('assets/themes/$id/theme.json'),
          basePath: 'assets/themes/$id/');
      final declared = <String, List<String>>{};
      String? family;
      for (final line in const LineSplitter().convert(pubspec)) {
        final f = RegExp(r'^\s*- family:\s*(.+)$').firstMatch(line);
        final a = RegExp(r'^\s*- asset:\s*(assets/fonts/.+)$').firstMatch(line);
        if (f != null) family = f.group(1)!.trim();
        if (a != null && family != null) {
          (declared[family] ??= []).add(a.group(1)!.trim());
        }
      }
      for (final name in [theme.fontFamily, theme.displayFontFamily]) {
        if (name == null) continue;
        expect(declared, contains(name),
            reason: '$id theme.json names a font pubspec.yaml does not have');
        for (final path in declared[name]!) {
          expect(File(path).existsSync(), isTrue, reason: path);
          expect(
              File(path).parent.listSync().whereType<File>().any((f) =>
                  RegExp(r'(OFL|LICENSE)\.txt$').hasMatch(f.path)),
              isTrue,
              reason: 'no licence file beside $path');
        }
      }
      // The sizes drawn in the display font are sizes the theme has.
      expect(theme.sizes.keys, containsAll(theme.displayText));
    });
  }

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

    test('theme "$id": Silver and Gold tiles have faces of their own', () {
      final theme = GameTheme.fromJson(_json('assets/themes/$id/theme.json'),
          basePath: 'assets/themes/$id/');
      final tuning = Tuning.fromJson(_json('assets/config/tuning.json'));
      // A plain bought tile shows its rarity colour.
      expect(theme.starFace(0), isNull);
      expect(theme.starPips.length, tuning.stars.length);
      final plain = [theme.starterTile, ...theme.rarityColors.values];
      for (var star = 1; star < tuning.stars.length; star++) {
        final face = theme.starFace(star);
        expect(face, isNotNull, reason: '$id: star $star has no face');
        // Darker than every plain face, so it cannot be taken for one, and
        // its pips and edge show on it.
        for (final c in plain) {
          expect(face!.last.computeLuminance(), lessThan(c.computeLuminance()),
              reason: '$id: star $star is as light as a plain tile');
        }
        expect(theme.starPip(star).computeLuminance(),
            lessThan(face!.last.computeLuminance()));
        // The highlight differs from the tile's own edge.
        expect(theme.starBorder(star), isNot(theme.highlight));
      }
    });

    test('theme "$id": HP bars go green, yellow, red as HP runs low', () {
      final theme = GameTheme.fromJson(_json('assets/themes/$id/theme.json'),
          basePath: 'assets/themes/$id/');
      final warn = theme.size('hpWarnAt');
      final danger = theme.size('hpDangerAt');
      expect(danger, lessThan(warn));
      Color at(double f) => HpBar.colourFor(theme, 1, f);
      expect(at(1), theme.hp);
      expect(at(warn), theme.color('hpWarn'));
      expect(at(danger), theme.color('hpDanger'));
      expect(HpBar.colourFor(theme, 0, 0), theme.color('hpDanger'));
      expect({theme.hp, theme.color('hpWarn'), theme.color('hpDanger')},
          hasLength(3));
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
    // Five levels, Medium offered first; the two hardest shop the same way
    // and differ in spelling and drafting.
    expect(Strings.botLevelNames,
        ['Easy', 'Medium', 'Hard', 'Very hard', 'Expert']);
    expect(Strings.botLevelNames[bots.defaultLevel - 1], 'Medium');
    expect(bots.levels[3].policies.map((p) => p.name), ['patient']);
    expect(bots.levels[3].skill.vocabulary, bots.levels[2].skill.vocabulary);
    expect(bots.levels[3].draftsBest, isFalse);
    expect(bots.levels[4].draftsBest, isTrue);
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
