import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../engine/game_state.dart';

/// Saves the game in progress, the last player names and the settings on
/// the device.
class SaveStore {
  static const _gameKey = 'type_foundry.savedGame';
  static const _namesKey = 'type_foundry.playerNames';
  static const _themeKey = 'type_foundry.theme';
  static const _soundKey = 'type_foundry.soundOn';
  static const _turnTimerKey = 'type_foundry.turnTimer';
  static const _vsComputerKey = 'type_foundry.vsComputer';
  // A new key since the levels were renumbered (December 2026), so that a
  // number saved before is not read as a different opponent.
  static const _botLevelKey = 'type_foundry.botLevel2';
  static const _playersKey = 'type_foundry.players';
  static const _computersKey = 'type_foundry.computers';

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  /// The saved game, or null if none or unreadable (an unreadable save,
  /// e.g. from an older version, is deleted).
  Future<GameState?> loadGame() async {
    final prefs = await _prefs;
    final raw = prefs.getString(_gameKey);
    if (raw == null) return null;
    try {
      final state = GameState.fromJson(
          Map<String, dynamic>.from(jsonDecode(raw) as Map));
      if (state.phase == Phase.gameOver) {
        await prefs.remove(_gameKey);
        return null;
      }
      return state;
    } catch (_) {
      await prefs.remove(_gameKey);
      return null;
    }
  }

  Future<void> saveGame(GameState state) async =>
      (await _prefs).setString(_gameKey, jsonEncode(state.toJson()));

  Future<void> clearGame() async => (await _prefs).remove(_gameKey);

  Future<List<String>?> loadNames() async =>
      (await _prefs).getStringList(_namesKey);

  Future<void> saveNames(List<String> names) async =>
      (await _prefs).setStringList(_namesKey, names);

  Future<String?> loadTheme() async => (await _prefs).getString(_themeKey);

  Future<void> saveTheme(String id) async =>
      (await _prefs).setString(_themeKey, id);

  Future<bool?> loadSoundOn() async => (await _prefs).getBool(_soundKey);

  Future<void> saveSoundOn(bool on) async =>
      (await _prefs).setBool(_soundKey, on);

  /// The turn timer in seconds (0: off).
  Future<int?> loadTurnTimer() async => (await _prefs).getInt(_turnTimerKey);

  Future<void> saveTurnTimer(int seconds) async =>
      (await _prefs).setInt(_turnTimerKey, seconds);

  /// The last new game's opponent: true for the computer, and its level.
  Future<(bool?, int?)> loadOpponent() async {
    final prefs = await _prefs;
    return (prefs.getBool(_vsComputerKey), prefs.getInt(_botLevelKey));
  }

  /// How many players the last new game had, the computer included.
  Future<int?> loadPlayers() async => (await _prefs).getInt(_playersKey);

  Future<void> savePlayers(int players) async =>
      (await _prefs).setInt(_playersKey, players);

  Future<void> saveOpponent({required bool vsComputer, required int level}) async {
    final prefs = await _prefs;
    await prefs.setBool(_vsComputerKey, vsComputer);
    await prefs.setInt(_botLevelKey, level);
  }
  /// How many players the computer played in the last new game (null if
  /// never saved: [loadOpponent] then says whether it played at all).
  Future<int?> loadComputers() async => (await _prefs).getInt(_computersKey);

  Future<void> saveComputers(int computers) async =>
      (await _prefs).setInt(_computersKey, computers);
}
