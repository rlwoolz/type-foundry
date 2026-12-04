import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../engine/dictionary.dart';
import '../engine/item.dart';
import '../engine/tuning.dart';
import 'theme/game_theme.dart';

/// Loads all data files from the app bundle. The engine never does IO;
/// the app loads here and hands the parsed objects to the engine.
class GameAssets {
  GameAssets({
    required this.tuning,
    required this.items,
    required this.theme,
    required this.dictionary,
  }) : itemBook = itemsById(items);

  static const configDir = 'assets/config/';
  static const themesDir = 'assets/themes/';
  static const wordListPath = 'assets/words/enable.txt';

  final Tuning tuning;
  final List<ItemDef> items;

  /// [items] by id.
  final Map<String, ItemDef> itemBook;
  final GameTheme theme;
  final Dictionary dictionary;

  static Future<GameAssets> load() async {
    Future<dynamic> json(String path) async =>
        jsonDecode(await rootBundle.loadString(path));

    final app = Map<String, dynamic>.from(await json('${configDir}app.json') as Map);
    final themeName = app['theme'] as String;
    final themeBase = '$themesDir$themeName/';

    final tuning = Tuning.fromJson(
        Map<String, dynamic>.from(await json('${configDir}tuning.json') as Map));
    final items = parseItems(await json('${configDir}items.json') as List);
    final theme = GameTheme.fromJson(
      Map<String, dynamic>.from(await json('${themeBase}theme.json') as Map),
      basePath: themeBase,
    );
    final dictionary = Dictionary(
        const LineSplitter().convert(await rootBundle.loadString(wordListPath)));

    return GameAssets(
        tuning: tuning, items: items, theme: theme, dictionary: dictionary);
  }
}
