import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

import 'sounds.dart';

/// Sound effects through the audioplayers package: one player per effect,
/// loaded at start and kept (so a replay is quick and, on iPad Safari, stays
/// allowed after the first tap).
///
/// [isOn] is asked before every sound (the Settings switch).
class SoundBoard extends Sounds {
  SoundBoard(this.config, {required this.isOn}) {
    _load(const {});
  }

  final SoundConfig config;
  final bool Function() isOn;

  /// Full asset paths are used as given (the cache adds no folder).
  final AudioCache _cache = AudioCache(prefix: '');
  final Map<Sfx, AudioPlayer> _players = {};

  /// Effects ready to play, with the asset each one has loaded.
  final Map<Sfx, String> _loaded = {};

  /// Effects played once silently inside a tap (see [unlock]), or being.
  final Map<Sfx, Future<void>> _primed = {};

  void _load(Map<Sfx, String> overrides) {
    for (final e in config.effects.entries) {
      final asset = overrides[e.key] ?? e.value.asset;
      if (_loaded[e.key] == asset) continue;
      // A new source is a new audio element: it needs priming again.
      _loaded.remove(e.key);
      _primed.remove(e.key);
      final player = _players[e.key] ??= AudioPlayer()..audioCache = _cache;
      unawaited(_prepare(e.key, player, asset));
    }
  }

  Future<void> _prepare(Sfx sfx, AudioPlayer player, String asset) async {
    try {
      // Keep the loaded sound after it finishes, ready to play again.
      await player.setReleaseMode(ReleaseMode.stop);
      await player.setSource(AssetSource(asset));
      _loaded[sfx] = asset;
    } catch (e) {
      debugPrint('Sound "${sfx.name}" not loaded: $e');
    }
  }

  @override
  void useOverrides(Map<Sfx, String> overrides) => _load(overrides);

  @override
  void play(Sfx sfx) {
    if (!isOn() || !_loaded.containsKey(sfx)) return;
    final volume = config.volume * (config.effects[sfx]?.volume ?? 1.0);
    unawaited(_start(sfx, volume));
  }

  Future<void> _start(Sfx sfx, double volume) async {
    final player = _players[sfx]!;
    try {
      // Let a silent priming run finish first, or it would stop this play.
      await _primed[sfx];
      await player.stop();
      await player.setVolume(volume);
      await player.resume();
    } catch (_) {
      // A sound that cannot play is not worth interrupting the game for.
    }
  }

  /// Called on every tap; cheap once everything loaded has been primed.
  @override
  void unlock() {
    for (final sfx in _loaded.keys) {
      _primed.putIfAbsent(sfx, () => _prime(_players[sfx]!));
    }
  }

  /// Plays a sound silently once, inside the tap, so later plays started
  /// by a timer (the showdown) are allowed too.
  Future<void> _prime(AudioPlayer player) async {
    try {
      await player.setVolume(0);
      await player.resume();
      await player.stop();
    } catch (_) {}
  }
}
