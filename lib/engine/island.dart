import 'board.dart';

/// A cell to pop, with its distance (in steps) from the tapped tile. The UI
/// pops cells with the same [step] together, so the clear spreads like a wave.
class WaveCell {
  const WaveCell(this.cell, this.step);

  final Cell cell;
  final int step;

  @override
  String toString() => '$cell@$step';
}

/// The island containing [start]: every tile of the same colour connected
/// to it orthogonally. Breadth-first, so cells come back in wave order.
/// Returns an empty list if [start] is empty or off the board.
List<WaveCell> findIsland(Board board, Cell start) {
  final origin = board.tileAt(start);
  if (origin == null) return const [];
  final color = origin.colorIndex;

  final result = <WaveCell>[WaveCell(start, 0)];
  final seen = <Cell>{start};
  for (var i = 0; i < result.length; i++) {
    final current = result[i];
    final c = current.cell;
    for (final next in [
      Cell(c.col, c.row + 1),
      Cell(c.col, c.row - 1),
      Cell(c.col - 1, c.row),
      Cell(c.col + 1, c.row),
    ]) {
      if (seen.contains(next)) continue;
      if (board.tileAt(next)?.colorIndex != color) continue;
      seen.add(next);
      result.add(WaveCell(next, current.step + 1));
    }
  }
  return result;
}
