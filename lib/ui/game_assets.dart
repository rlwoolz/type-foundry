import 'dart:convert';

import 'package:flutter/services.dart' show rootBundle;

import '../engine/bot.dart';
import '../engine/dictionary.dart';
import '../engine/item.dart';
import '../engine/tuning.dart';
import '../engine/word_finder.dart';
import '../engine/word_list.dart';
import 'sound/sounds.dart';
import 'theme/game_theme.dart';
import 'tutorial/tutorial.dart';

/// The turn timer's choices (app.json `turnTimer`): a time limit for
/// spelling a word, picked on the Settings screen. 0 seconds means no
/// limit.
class TurnTimerConfig {
  const TurnTimerConfig({
    this.optionsSeconds = const [0],
    this.defaultSeconds = 0,
    this.warnAtSeconds = 0,
  });

  /// The limits a player can pick, in seconds.
  final List<int> optionsSeconds;
  final int defaultSeconds;

  /// The countdown changes colour when this many seconds are left.
  final int warnAtSeconds;

  factory TurnTimerConfig.fromJson(Map<String, dynamic> j) => TurnTimerConfig(
        optionsSeconds: [
          for (final s in (j['optionsSeconds'] ?? const [0]) as List)
            (s as num).toInt(),
        ],
        defaultSeconds: ((j['defaultSeconds'] ?? 0) as num).toInt(),
        warnAtSeconds: ((j['warnAtSeconds'] ?? 0) as num).toInt(),
      );

  /// [seconds] if it is one of the choices, else the default.
  int valid(int? seconds) =>
      seconds != null && optionsSeconds.contains(seconds)
          ? seconds
          : defaultSeconds;
}

/// Loads all data files from the app bundle. The engine never does IO;
/// the app loads here and hands the parsed objects to the engine.
class GameAssets {
  GameAssets({
    required this.tuning,
    required this.items,
    required this.theme,
    Map<String, GameTheme>? themes,
    required this.dictionary,
    this.wordList,
    this.sounds = SoundConfig.empty,
    BotConfig? bots,
    WordFinder? wordFinder,
    this.tutorial,
    this.turnTimer = const TurnTimerConfig(),
    this.maxNameLength = 0,
  })  : itemBook = itemsById(items),
        themes = themes ?? {theme.id: theme},
        bots = bots ?? const BotConfig(levels: []),
        _finder = wordFinder == null ? null : Future.value(wordFinder);

  static const configDir = 'assets/config/';
  static const themesDir = 'assets/themes/';
  static const soundsDir = 'assets/sounds/';
  static const wordListPath = 'assets/words/words.txt';

  final Tuning tuning;
  final List<ItemDef> items;

  /// [items] by id.
  final Map<String, ItemDef> itemBook;

  /// The default theme (app.json `theme`).
  final GameTheme theme;

  /// Every theme the player can pick, by id, in app.json order.
  final Map<String, GameTheme> themes;
  final Dictionary dictionary;

  /// The words grouped by how common they are (for the computer opponent);
  /// null treats them all alike.
  final WordList? wordList;
  final SoundConfig sounds;

  /// The computer opponent's difficulty levels (bots.json).
  final BotConfig bots;

  /// The tutorial (tutorial.json), or null if there is none.
  final Tutorial? tutorial;

  /// The turn timer's choices (app.json).
  final TurnTimerConfig turnTimer;

  /// The most characters a player's name can have (app.json), so a name
  /// fits every place that shows it; 0 means no limit.
  final int maxNameLength;

  Future<WordFinder>? _finder;

  /// The anagram index the computer opponent spells with. Built on first
  /// use, a slice at a time so the screen keeps animating meanwhile.
  Future<WordFinder> wordFinder() => _finder ??= WordFinder.build(
      wordList ?? WordList.plain(dictionary.words),
      pause: () => Future<void>.delayed(Duration.zero));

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
    final bots = BotConfig.fromJson(
        Map<String, dynamic>.from(await json('${configDir}bots.json') as Map));
    final sounds = SoundConfig.fromJson(
        Map<String, dynamic>.from(await json('${soundsDir}sounds.json') as Map),
        dir: soundsDir);
    final wordList = WordList.parse(await rootBundle.loadString(wordListPath));
    final tutorial = Tutorial.fromJson(Map<String, dynamic>.from(
        await json('${configDir}tutorial.json') as Map));

    return GameAssets(
        tuning: tuning,
        items: items,
        theme: themes[defaultId]!,
        themes: themes,
        dictionary: Dictionary(wordList.words),
        wordList: wordList,
        sounds: sounds,
        bots: bots,
        tutorial: tutorial,
        turnTimer: TurnTimerConfig.fromJson(
            Map<String, dynamic>.from((app['turnTimer'] ?? const {}) as Map)),
        maxNameLength: ((app['maxNameLength'] ?? 0) as num).toInt());
  }
}
