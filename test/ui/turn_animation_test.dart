import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:island_pop/engine/engine.dart';
import 'package:island_pop/ui/board/board_geometry.dart';
import 'package:island_pop/ui/board/flying_tiles.dart';
import 'package:island_pop/ui/board/turn_animation.dart';

import '../engine/helpers.dart';

void main() {
  const engine = GameEngine();
  const g = BoardGeometry(tile: 30, columns: 4, rows: 20);

  // Column 0: [red, red, blue, green]; tapping the reds drops blue and green
  // by two, then the push lifts everything by one.
  final before = stateFrom(
    [
      [0, 0, 1, 2],
      [3],
      [1],
      [2],
    ],
    upcoming: [
      [1, 2, 3, 1],
    ],
  );
  final (after, result) = engine.apply(before, tap(0, 0));
  final anim = TurnAnimation(state: after, result: result, startMs: 1000);

  Map<Cell, Rect> rects(double now) => {
    for (final f in anim.tiles(now, g, 0.4)) f.finalCell: f.rect,
  };

  test('starts from the board before the tap', () {
    final r = rects(1000);
    // Blue (now at final row 1) is drawn at its old row 2.
    expect(r[const Cell(0, 1)], g.cellRect(0, 2));
    // The pushed tile starts in the preview strip.
    expect(r[const Cell(0, 0)], g.previewRect(0));
  });

  test('ends at the engine state', () {
    final end = 1000 + anim.endMs;
    expect(anim.isDone(end), isTrue);
    for (final (cell, _) in after.board.tiles) {
      expect(rects(end)[cell], g.cellRect(cell.col, cell.row), reason: '$cell');
    }
  });

  test('a full turn stays around 400 ms, even for huge islands', () {
    expect(anim.endMs, lessThanOrEqualTo(450));
    final big = stateFrom([
      List.filled(20, 0),
      List.filled(20, 0),
      List.filled(20, 0),
      [1],
    ]);
    final (s, r) = engine.apply(big, tap(0, 0));
    final bigAnim = TurnAnimation(state: s, result: r, startMs: 0);
    expect(bigAnim.endMs, lessThanOrEqualTo(560));
  });

  test('tiles above wait for the last launch, then fall', () {
    // Wave of 2 steps: the last tile launches at 15 ms, falls start 70 ms on.
    expect(anim.fallStart, TurnTiming.waveStep + TurnTiming.fallDelay);
    final r = rects(1000 + anim.fallStart);
    expect(r[const Cell(0, 1)], g.cellRect(0, 2), reason: 'not moved yet');
  });

  group('FlyingTile', () {
    FlyingTile fly(int seed) => FlyingTile(
      origin: const Offset(45, 300),
      colorIndex: 0,
      startMs: 100,
      tile: 30,
      exitY: 700,
      seed: seed,
    );

    test('launches upward, then falls off below the exit line', () {
      for (var seed = 0; seed < 50; seed++) {
        final f = fly(seed);
        expect(f.vy, lessThan(0), reason: 'kicked upward');
        expect(f.spin, isNot(0));
        expect(f.isDone(f.endMs - 1), isFalse);
        expect(f.isDone(f.endMs), isTrue);
        // At endMs the tile's top edge is past the exit line.
        final t = (f.endMs - f.startMs) / 1000;
        final y = 300 + (f.vy * t + 0.5 * FlyingTile.gravity * t * t) * 30;
        expect(y - 15, greaterThanOrEqualTo(700 - 0.01));
      }
    });

    test('trajectories vary per tile but are repeatable', () {
      expect(fly(1).vx, fly(1).vx);
      final kicks = {for (var s = 0; s < 20; s++) fly(s).vx.toStringAsFixed(3)};
      expect(kicks.length, greaterThan(15));
      final spins = [for (var s = 0; s < 40; s++) fly(s).spin.sign];
      expect(spins, containsAll([-1.0, 1.0]));
    });

    test('tumbles off within about a second', () {
      for (var seed = 0; seed < 50; seed++) {
        expect(fly(seed).endMs - 100, inInclusiveRange(300, 1200));
      }
    });
  });
}
