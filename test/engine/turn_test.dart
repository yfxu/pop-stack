import 'dart:io';

import 'package:island_pop/engine/engine.dart';
import 'package:test/test.dart';

import 'helpers.dart';

const engine = GameEngine();

void main() {
  group('a turn', () {
    test('pops the island, applies gravity, then pushes the preview row', () {
      final s = stateFrom(
        [
          [0, 1, 2],
          [0, 3],
          [1],
          [2],
        ],
        upcoming: [
          [3, 3, 2, 1],
        ],
      );
      final (next, result) = engine.apply(s, tap(0, 0));

      expect(result.accepted, isTrue);
      expect(result.popped.map((p) => p.cell), [
        const Cell(0, 0),
        const Cell(1, 0),
      ]);
      expect(colorsOf(next.board), [
        [3, 1, 2],
        [3, 3],
        [2, 1],
        [1, 2],
      ]);
      expect(result.pushedRow!.map((t) => t.colorIndex), [3, 3, 2, 1]);
    });

    test('records falls with old and new rows', () {
      final s = stateFrom([
        [0, 1, 2],
        [1],
        [2],
        [3],
      ]);
      final (_, result) = engine.apply(s, tap(0, 0));
      expect(result.falls.map((m) => (m.col, m.fromRow, m.toRow)), [
        (0, 1, 0),
        (0, 2, 1),
      ]);
    });

    test('pushed row tiles get fresh unique ids', () {
      final s = stateFrom([
        [0],
        [1],
        [2],
        [3],
      ]);
      final (next, result) = engine.apply(s, tap(0, 0));
      final ids = [for (final (_, t) in next.board.tiles) t.id];
      expect(ids.toSet(), hasLength(ids.length));
      expect(result.pushedRow!.map((t) => t.id), [4, 5, 6, 7]);
      expect(next.nextTileId, 8);
    });

    test('the pushed row is exactly the previewed row', () {
      var s = engine.newGame(seed: 123);
      for (var i = 0; i < 30 && !s.isOver; i++) {
        final preview = s.nextRow;
        final (next, result) = engine.apply(s, tap(i % 4, 0));
        expect(result.pushedRow!.map((t) => t.colorIndex), preview);
        s = next;
      }
    });

    test('a single tile can be popped', () {
      final s = stateFrom([
        [0],
        [1],
        [2],
        [3],
      ]);
      final (_, result) = engine.apply(s, tap(2, 0));
      expect(result.popped, hasLength(1));
    });

    test('turn counter advances', () {
      final s = stateFrom([
        [0],
        [1],
        [2],
        [3],
      ], turn: 5);
      final (next, _) = engine.apply(s, tap(0, 0));
      expect(next.turn, 6);
    });
  });

  group('ignored taps', () {
    final s = stateFrom([
      [0],
      [],
      [2],
      [3],
    ]);

    for (final (name, action) in [
      ('empty cell', tap(1, 0)),
      ('above a column', tap(0, 1)),
      ('off the board', tap(9, 0)),
    ]) {
      test(name, () {
        final (next, result) = engine.apply(s, action);
        expect(result.accepted, isFalse);
        expect(identical(next, s), isTrue);
      });
    }

    test('after game over', () {
      final over = GameState.fromJson({...s.toJson(), 'isOver': true});
      final (next, result) = engine.apply(over, tap(0, 0));
      expect(result.accepted, isFalse);
      expect(identical(next, over), isTrue);
    });
  });

  group('overflow', () {
    // Column 0 is all colour 0 except a colour-1 tile on top that we tap,
    // so after the pop and push the column height is unchanged.
    List<int> column(int height) => [...List.filled(height - 1, 0), 1];

    test('19 tall plus a push is 20: alive', () {
      final s = stateFrom([
        column(19),
        [2],
        [3],
        [2],
      ]);
      final (next, result) = engine.apply(s, tap(1, 0));
      expect(next.board.heightOf(0), 20);
      expect(result.gameOver, isFalse);
      expect(next.isOver, isFalse);
      expect(next.turn, 1);
    });

    test('20 tall plus a push is 21: game over', () {
      final s = stateFrom([
        column(20),
        [2],
        [3],
        [2],
      ]);
      final (next, result) = engine.apply(s, tap(1, 0));
      expect(next.board.heightOf(0), 21);
      expect(result.gameOver, isTrue);
      expect(next.isOver, isTrue);
      expect(next.turn, 0, reason: 'the fatal turn is not survived');
      expect(next.score, 1, reason: 'the final pop still scores');
    });

    test('popping from a full column avoids overflow', () {
      final s = stateFrom([
        column(20),
        [2],
        [3],
        [2],
      ]);
      final (next, result) = engine.apply(s, tap(0, 19));
      expect(result.gameOver, isFalse);
      expect(next.board.heightOf(0), 20);
    });
  });

  group('colour ramp', () {
    const config = GameConfig();

    test('thresholds', () {
      for (final (turn, colors) in [
        (0, 4),
        (39, 4),
        (40, 5),
        (99, 5),
        (100, 6),
        (179, 6),
        (180, 7),
        (5000, 7),
      ]) {
        expect(activeColorsForTurn(config, turn), colors, reason: 'turn $turn');
      }
    });

    test('unlocks on the threshold turn; only new rows use it', () {
      final s = stateFrom(
        [
          [0],
          [1],
          [2],
          [3],
        ],
        turn: 39,
        upcoming: [
          [0, 1, 2, 3],
        ],
      );
      final (next, result) = engine.apply(s, tap(0, 0));
      expect(next.turn, 40);
      expect(result.unlockedColors, 5);
      expect(next.activeColors, 5);
      // The row that was already previewed was pushed unchanged.
      expect(result.pushedRow!.map((t) => t.colorIndex), [0, 1, 2, 3]);
    });

    test('rows only use colours that were active when generated', () {
      Set<int> previewColorsAfterTurn(int turn) {
        final seen = <int>{};
        for (var seed = 0; seed < 300; seed++) {
          final s = stateFrom(
            [
              [0],
              [1],
              [2],
              [3],
            ],
            turn: turn,
            seed: seed,
            activeColors: 4,
          );
          final (next, _) = engine.apply(s, tap(0, 0));
          for (final c in next.nextRow) {
            expect(c, lessThan(next.activeColors));
          }
          seen.addAll(next.nextRow);
        }
        return seen;
      }

      expect(previewColorsAfterTurn(38), {0, 1, 2, 3}); // turn 39: 4 colours
      expect(previewColorsAfterTurn(39), {0, 1, 2, 3, 4}); // turn 40: 5
    });
  });

  group('scoring', () {
    test('one point per tile popped', () {
      final s = stateFrom([
        [0, 0, 0],
        [0, 0, 0],
        [1],
        [2],
      ]);
      final (next, result) = engine.apply(s, tap(0, 0));
      expect(result.points, 6);
      expect(next.score, 6);
      expect(next.tilesPopped, 6);
      expect(next.biggestIsland, 6);
    });

    test('the scoring rule is swappable', () {
      const doubled = GameEngine(scoring: _Squared());
      final s = stateFrom([
        [0, 0, 0],
        [1],
        [2],
        [3],
      ]);
      final (next, result) = doubled.apply(s, tap(0, 0));
      expect(result.points, 9);
      expect(next.score, 9);
    });
  });

  test('the engine imports nothing from Flutter', () {
    for (final f in Directory('lib/engine').listSync().whereType<File>()) {
      final src = f.readAsStringSync();
      expect(src.contains("package:flutter"), isFalse, reason: f.path);
      expect(src.contains("dart:ui"), isFalse, reason: f.path);
    }
  });
}

class _Squared extends ScoringRule {
  const _Squared();

  @override
  int pointsFor(List<PoppedTile> popped, GameState before) =>
      popped.length * popped.length;
}
