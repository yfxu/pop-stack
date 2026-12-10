import 'package:island_pop/engine/engine.dart';
import 'package:test/test.dart';

void main() {
  test('same seed gives the same sequence', () {
    final a = Rng(42), b = Rng(42);
    for (var i = 0; i < 1000; i++) {
      expect(a.nextUint32(), b.nextUint32());
    }
  });

  test('different seeds diverge', () {
    final a = Rng(1), b = Rng(2);
    final sa = [for (var i = 0; i < 8; i++) a.nextUint32()];
    final sb = [for (var i = 0; i < 8; i++) b.nextUint32()];
    expect(sa, isNot(sb));
  });

  test('matches reference Mulberry32 output', () {
    // Reference values from the canonical JavaScript implementation, seed 1.
    final r = Rng(1);
    expect(
      [for (var i = 0; i < 3; i++) r.nextUint32()],
      [2693262067, 11749833, 2265367787],
    );
  });

  test('resumes exactly from saved state', () {
    final a = Rng(7);
    for (var i = 0; i < 50; i++) {
      a.nextUint32();
    }
    final b = Rng.fromState(a.state);
    for (var i = 0; i < 100; i++) {
      expect(b.nextInt(7), a.nextInt(7));
    }
  });

  test('nextInt stays in range and covers every value', () {
    final r = Rng(99);
    final counts = List.filled(7, 0);
    for (var i = 0; i < 70000; i++) {
      final v = r.nextInt(7);
      expect(v, inInclusiveRange(0, 6));
      counts[v]++;
    }
    for (final c in counts) {
      expect(c, inInclusiveRange(9000, 11000));
    }
  });
}
