// Shared by the command-line tools: loading config files and --set.
import 'dart:convert';
import 'dart:io';

import 'package:type_foundry/engine/bot.dart';
import 'package:type_foundry/engine/item.dart';
import 'package:type_foundry/engine/tuning.dart';
import 'package:type_foundry/engine/word_list.dart';

const defaultTuningPath = 'assets/config/tuning.json';
const itemsPath = 'assets/config/items.json';
const botsPath = 'assets/config/bots.json';
const wordListPath = 'assets/words/words.txt';

BotConfig loadBots([String path = botsPath]) => BotConfig.fromJson(
    Map<String, dynamic>.from(jsonDecode(File(path).readAsStringSync()) as Map));

/// Reads tuning.json at [path] and applies each `key=value` in [sets].
Tuning loadTuning(String path, List<String> sets) {
  final json =
      Map<String, dynamic>.from(jsonDecode(File(path).readAsStringSync()) as Map);
  for (final s in sets) {
    applySet(json, s);
  }
  return Tuning.fromJson(json);
}

List<ItemDef> loadItems([String path = itemsPath]) =>
    parseItems(jsonDecode(File(path).readAsStringSync()) as List);

/// The word list, grouped by how common the words are.
WordList loadWords() => WordList.parse(File(wordListPath).readAsStringSync());

/// Applies `path=value`: a dotted path into the tuning JSON (list indexes
/// are numbers) and a JSON value.
void applySet(Map<String, dynamic> json, String set) {
  final eq = set.indexOf('=');
  if (eq < 0) throw FormatException('--set needs key=value: $set');
  final path = set.substring(0, eq).split('.');
  final raw = set.substring(eq + 1);
  dynamic value;
  try {
    value = jsonDecode(raw);
  } on FormatException {
    value = raw;
  }
  dynamic node = json;
  for (var i = 0; i < path.length - 1; i++) {
    final key = path[i];
    node = node is List ? node[int.parse(key)] : (node as Map)[key];
  }
  final last = path.last;
  if (node is List) {
    node[int.parse(last)] = value;
  } else {
    (node as Map)[last] = value;
  }
}
