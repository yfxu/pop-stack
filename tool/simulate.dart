// ignore_for_file: avoid_print
// Balance simulator: plays many games with simple bot strategies and prints
// how long they survive. Use it to tune GameConfig before playtesting.
//
//   dart run tool/simulate.dart [games]
import 'package:island_pop/engine/engine.dart';

typedef Strategy = Cell Function(GameState s, Rng rng);

/// Random occupied cell.
Cell randomTap(GameState s, Rng rng) {
  final cells = [for (final (c, _) in s.board.tiles) c];
  return cells[rng.nextInt(cells.length)];
}

/// Biggest island on the board; ties go to the tallest column.
Cell greedy(GameState s, Rng rng) {
  final seen = <Cell>{};
  Cell? best;
  var bestScore = -1;
  for (final (cell, _) in s.board.tiles) {
    if (seen.contains(cell)) continue;
    final island = findIsland(s.board, cell);
    var top = 0;
    for (final w in island) {
      seen.add(w.cell);
      if (w.cell.row > top) top = w.cell.row;
    }
    final score = island.length * 100 + top;
    if (score > bestScore) {
      bestScore = score;
      best = cell;
    }
  }
  return best!;
}

void main(List<String> args) {
  final games = args.isEmpty ? 500 : int.parse(args.first);
  const engine = GameEngine();
  for (final (name, strategy) in [('random', randomTap), ('greedy', greedy)]) {
    final turns = <int>[];
    final colors = <int, int>{};
    for (var g = 0; g < games; g++) {
      var s = engine.newGame(seed: g);
      final rng = Rng(g + 1);
      while (!s.isOver && s.turn < 5000) {
        (s, _) = engine.apply(s, TapTile(strategy(s, rng)));
      }
      turns.add(s.turn);
      colors[s.activeColors] = (colors[s.activeColors] ?? 0) + 1;
    }
    turns.sort();
    int pct(double p) => turns[((turns.length - 1) * p).round()];
    print(
      '$name: median ${pct(.5)} turns, p10 ${pct(.1)}, p90 ${pct(.9)}, '
      'max ${turns.last}; final colours $colors',
    );
  }
}
