/// Every sound the game plays. The names are the keys in
/// `assets/sounds/sounds.json` (and in a theme's optional `sounds`).
enum Sfx {
  tilePick,
  tileDrop,
  shuffle,
  draw,
  turnStart,
  buy,
  sell,
  reroll,
  lock,
  fuse,
  attach,
  refuse,
  submit,
  pass,
  scoreTile,
  scoreWord,
  damage,
  draft,
  gameOver,
}

/// One effect's file (an asset path) and its volume (0..1).
class SoundSpec {
  const SoundSpec(this.asset, this.volume);

  final String asset;
  final double volume;
}

/// `assets/sounds/sounds.json`: a master volume and, per effect, a file in
/// that folder and an optional volume.
class SoundConfig {
  const SoundConfig({this.volume = 1.0, this.effects = const {}});

  static const empty = SoundConfig();

  factory SoundConfig.fromJson(Map<String, dynamic> j, {required String dir}) {
    final effects = <Sfx, SoundSpec>{};
    final raw = Map<String, dynamic>.from((j['effects'] ?? const {}) as Map);
    for (final s in Sfx.values) {
      final e = raw[s.name];
      if (e is! Map) continue;
      effects[s] = SoundSpec(
          '$dir${e['file']}', ((e['volume'] ?? 1.0) as num).toDouble());
    }
    return SoundConfig(
        volume: ((j['volume'] ?? 1.0) as num).toDouble(), effects: effects);
  }

  final double volume;
  final Map<Sfx, SoundSpec> effects;
}

/// Plays the game's sound effects. This base class is silent (used in
/// tests and until sound is ready); `SoundBoard` makes the noise.
class Sounds {
  const Sounds();

  static const silent = Sounds();

  void play(Sfx sfx) {}

  /// Called on the player's first tap: browsers only allow sound that
  /// starts from a tap, so this readies every effect at once.
  void unlock() {}

  /// Uses [overrides] (effect → asset path) in place of the defaults,
  /// for a theme with its own sounds.
  void useOverrides(Map<Sfx, String> overrides) {}
}
