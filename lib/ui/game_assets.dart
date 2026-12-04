import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../engine/dictionary.dart';
import '../engine/item.dart';
import '../engine/tuning.dart';
import 'sound/sounds.dart';
import 'theme/game_theme.dart';

/// Loads all data files from the app bundle. The engine never does IO;
/// the app loads here and hands the parsed objects to the engine.
class GameAssets {
  GameAssets({
    required this.tuning,
    required this.items,
    required this.theme,
    Map<String, GameTheme>? themes,
    required this.dictionary,
    this.sounds = SoundConfig.empty,
  })  : itemBook = itemsById(items),
        themes = themes ?? {theme.id: theme};

  static const configDir = 'assets/config/';
  static const themesDir = 'assets/themes/';
  static const soundsDir = 'assets/sounds/';
  static const wordListPath = 'assets/words/enable.txt';

  final Tuning tuning;
  final List<ItemDef> items;

  /// [items] by id.
  final Map<String, ItemDef> itemBook;

  /// The default theme (app.json `theme`).
  final GameTheme theme;

  /// Every theme the player can pick, by id, in app.json order.
  final Map<String, GameTheme> themes;
  final Dictionary dictionary;
  final SoundConfig sounds;

  /// The theme with [id], or the default if there is none.
  GameTheme themeFor(String id) => themes[id] ?? theme;

  static Future<GameAssets> load() async {
    Future<dynamic> json(String path) async =>
        jsonDecode(await rootBundle.loadString(path));
    Future<GameTheme> loadTheme(String id) async {
      final base = '$themesDir$id/';
      return GameTheme.fromJson(
          Map<String, dynamic>.from(await json('${base}theme.json') as Map),
          basePath: base);
    }

    final app = Map<String, dynamic>.from(await json('${configDir}app.json') as Map);
    final defaultId = app['theme'] as String;
    final ids = [
      defaultId,
      for (final id in (app['themes'] ?? const []) as List)
        if (id != defaultId) id as String,
    ];
    final themes = {for (final id in ids) id: await loadTheme(id)};

    final tuning = Tuning.fromJson(
        Map<String, dynamic>.from(await json('${configDir}tuning.json') as Map));
    final items = parseItems(await json('${configDir}items.json') as List);
    final sounds = SoundConfig.fromJson(
        Map<String, dynamic>.from(await json('${soundsDir}sounds.json') as Map),
        dir: soundsDir);
    final dictionary = Dictionary(
        const LineSplitter().convert(await rootBundle.loadString(wordListPath)));

    return GameAssets(
        tuning: tuning,
        items: items,
        theme: themes[defaultId]!,
        themes: themes,
        dictionary: dictionary,
        sounds: sounds);
  }
}
