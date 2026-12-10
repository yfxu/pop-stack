import 'package:island_pop/engine/engine.dart';
import 'package:test/test.dart';

import 'helpers.dart';

Set<Cell> cellsOf(List<WaveCell> island) => {for (final w in island) w.cell};

void main() {
  test('single tile island', () {
    final board = stateFrom([
      [0, 1],
      [1, 0],
      [2],
      [3],
    ]).board;
    expect(cellsOf(findIsland(board, const Cell(0, 0))), {const Cell(0, 0)});
  });

  test('diagonals do not connect', () {
    // (0,0) and (1,1) are colour 0 but only touch diagonally.
    final board = stateFrom([
      [0, 1],
      [1, 0],
      [],
      [],
    ]).board;
    expect(findIsland(board, const Cell(0, 0)), hasLength(1));
    expect(findIsland(board, const Cell(1, 1)), hasLength(1));
  });

  test('L-shape', () {
    final board = stateFrom([
      [0, 0, 0],
      [0, 1, 1],
      [2, 2, 0],
      [3],
    ]).board;
    expect(cellsOf(findIsland(board, const Cell(0, 2))), {
      const Cell(0, 0),
      const Cell(0, 1),
      const Cell(0, 2),
      const Cell(1, 0),
    });
  });

  test('full column', () {
    final board = stateFrom([
      [5, 5, 5, 5, 5],
      [1],
      [],
      [],
    ]).board;
    expect(findIsland(board, const Cell(0, 2)), hasLength(5));
  });

  test('empty and off-board cells give an empty island', () {
    final board = stateFrom([
      [0],
      [],
      [],
      [],
    ]).board;
    expect(findIsland(board, const Cell(1, 0)), isEmpty);
    expect(findIsland(board, const Cell(0, 1)), isEmpty);
    expect(findIsland(board, const Cell(-1, 0)), isEmpty);
    expect(findIsland(board, const Cell(4, 0)), isEmpty);
  });

  test('wave steps are BFS distance from the tap, in order', () {
    final board = stateFrom([
      [0, 0, 0, 0],
      [0],
      [0],
      [1],
    ]).board;
    final island = findIsland(board, const Cell(0, 0));
    final steps = {for (final w in island) w.cell: w.step};
    expect(steps[const Cell(0, 0)], 0);
    expect(steps[const Cell(0, 1)], 1);
    expect(steps[const Cell(1, 0)], 1);
    expect(steps[const Cell(2, 0)], 2);
    expect(steps[const Cell(0, 3)], 3);
    final ordered = [for (final w in island) w.step];
    expect(ordered, [...ordered]..sort());
  });
}
