/// Small seeded random generator (mulberry32). Its whole state is one 32-bit
/// int, so it is saved with the game, and it gives identical results on the
/// Dart VM (tests, simulator) and on the web (the app).
class Rng {
  Rng(int seed) : state = seed & _mask;

  int state;

  static const _mask = 0xFFFFFFFF;

  /// 32-bit multiply that stays exact on the web (no 64-bit ints there).
  static int _imul(int a, int b) {
    final ah = (a >>> 16) & 0xFFFF, al = a & 0xFFFF;
    final bh = (b >>> 16) & 0xFFFF, bl = b & 0xFFFF;
    final high = ((ah * bl + al * bh) & 0xFFFF) << 16;
    return (al * bl + high) & _mask;
  }

  int nextUint32() {
    state = (state + 0x6D2B79F5) & _mask;
    var t = state;
    t = _imul(t ^ (t >>> 15), t | 1);
    t = (t ^ ((t + _imul(t ^ (t >>> 7), t | 61)) & _mask)) & _mask;
    return (t ^ (t >>> 14)) & _mask;
  }

  /// Uniform in [0, 1).
  double nextDouble() => nextUint32() / 4294967296.0;

  /// Uniform in [0, max). [max] must be positive.
  int nextInt(int max) => (nextDouble() * max).floor();

  /// True with probability 1 / [oneIn].
  bool oneIn(int oneIn) => nextInt(oneIn) == 0;

  /// Fisher–Yates shuffle in place.
  void shuffle<T>(List<T> list) {
    for (var i = list.length - 1; i > 0; i--) {
      final j = nextInt(i + 1);
      final tmp = list[i];
      list[i] = list[j];
      list[j] = tmp;
    }
  }
}
