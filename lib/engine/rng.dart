/// Seeded pseudo-random generator (Mulberry32).
///
/// Its whole state is one 32-bit integer, so it serialises trivially into a
/// saved game, and it produces identical sequences on every platform: all
/// arithmetic is kept inside 32 bits, with no reliance on 64-bit overflow.
class Rng {
  Rng(int seed) : _state = seed & _mask;

  /// Resumes a generator from [state], as returned by [state].
  Rng.fromState(int state) : _state = state & _mask;

  static const _mask = 0xFFFFFFFF;
  static const _range = 0x100000000; // 2^32

  int _state;

  /// The current state; feed it to [Rng.fromState] to continue the sequence.
  int get state => _state;

  /// Next value in [0, 2^32).
  int nextUint32() {
    _state = (_state + 0x6D2B79F5) & _mask;
    var t = _state;
    t = _imul(t ^ (t >>> 15), t | 1);
    t ^= (t + _imul(t ^ (t >>> 7), t | 61)) & _mask;
    return (t ^ (t >>> 14)) & _mask;
  }

  /// Uniform integer in [0, max), without modulo bias.
  int nextInt(int max) {
    assert(max > 0 && max <= _range);
    final limit = _range - (_range % max);
    while (true) {
      final v = nextUint32();
      if (v < limit) return v % max;
    }
  }

  /// 32-bit wrapping multiply, like JavaScript's Math.imul.
  static int _imul(int a, int b) {
    final aHi = (a >>> 16) & 0xFFFF;
    final aLo = a & 0xFFFF;
    return (aLo * b + (((aHi * b) & 0xFFFF) << 16)) & _mask;
  }
}
