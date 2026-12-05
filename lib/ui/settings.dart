import 'dart:async';

import 'package:flutter/widgets.dart';

import 'game_assets.dart';
import 'save_store.dart';
import 'sound/sounds.dart';

/// The player's choices that outlive a game: the look (theme id), whether
/// sound is on, and the turn timer. Saved on the device as soon as they
/// change.
class Settings extends ChangeNotifier {
  Settings({
    required this.store,
    required this._theme,
    this._soundOn = true,
    this._turnTimer = 0,
  });

  /// The saved settings; an unknown saved theme falls back to
  /// [defaultTheme], and a saved turn timer that is no longer one of
  /// [timer]'s choices falls back to its default.
  static Future<Settings> load(SaveStore store,
      {required String defaultTheme,
      required Iterable<String> themes,
      TurnTimerConfig timer = const TurnTimerConfig()}) async {
    final saved = await store.loadTheme();
    return Settings(
      store: store,
      theme: saved != null && themes.contains(saved) ? saved : defaultTheme,
      soundOn: await store.loadSoundOn() ?? true,
      turnTimer: timer.valid(await store.loadTurnTimer()),
    );
  }

  final SaveStore store;
  String _theme;
  bool _soundOn;
  int _turnTimer;

  String get theme => _theme;
  bool get soundOn => _soundOn;

  /// Seconds each player has to spell a word; 0 means no limit.
  int get turnTimer => _turnTimer;

  set theme(String id) {
    if (id == _theme) return;
    _theme = id;
    unawaited(store.saveTheme(id));
    notifyListeners();
  }

  set soundOn(bool on) {
    if (on == _soundOn) return;
    _soundOn = on;
    unawaited(store.saveSoundOn(on));
    notifyListeners();
  }

  set turnTimer(int seconds) {
    if (seconds == _turnTimer) return;
    _turnTimer = seconds;
    unawaited(store.saveTurnTimer(seconds));
    notifyListeners();
  }
}

/// Makes the settings and the sound player reachable from any screen.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.settings,
    required this.sounds,
    required super.child,
  });

  final Settings settings;
  final Sounds sounds;

  static AppScope? maybeOf(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>();

  static AppScope of(BuildContext context) => maybeOf(context)!;

  /// The sound player, or a silent one outside the app (widget tests).
  static Sounds soundsOf(BuildContext context) =>
      maybeOf(context)?.sounds ?? Sounds.silent;

  @override
  bool updateShouldNotify(AppScope old) =>
      settings != old.settings || sounds != old.sounds;
}
