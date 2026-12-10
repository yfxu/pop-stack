// Records replay fixtures into test/engine/replays/.
//
//   dart run tool/record_replays.dart
//
// Re-run only when a rule change is intended to alter game outcomes; the
// diff of the fixture files then shows exactly what changed.
import 'dart:convert';
import 'dart:io';

import 'package:island_pop/engine/engine.dart';

void main() {
  const engine = GameEngine();
  const encoder = JsonEncoder.withIndent('  ');

  for (final seed in [1, 42, 1337, 90210]) {
    var state = engine.newGame(seed: seed);
    final picker = Rng(seed ^ 0x5eed);
    final actions = <GameAction>[];
    while (!state.isOver) {
      // Mostly sensible play (top of the tallest column), sometimes random,
      // so fixtures reach later colour unlocks and still end.
      final cells = [for (final (c, _) in state.board.tiles) c];
      var col = 0;
      for (var c = 1; c < 4; c++) {
        if (state.board.heightOf(c) > state.board.heightOf(col)) col = c;
      }
      final cell = picker.nextInt(10) < 8
          ? Cell(col, state.board.heightOf(col) - 1)
          : cells[picker.nextInt(cells.length)];
      final action = TapTile(cell);
      actions.add(action);
      (state, _) = engine.apply(state, action);
    }

    final file = File('test/engine/replays/seed_$seed.json');
    file.writeAsStringSync(
      encoder.convert({
        'replay': Replay(seed: seed, actions: actions).toJson(),
        'expected': {
          'score': state.score,
          'turn': state.turn,
          'activeColors': state.activeColors,
          'finalState': state.toJson(),
        },
      }),
    );
    stdout.writeln(
      '${file.path}: ${actions.length} taps, '
      'score ${state.score}, turns ${state.turn}, '
      'colours ${state.activeColors}',
    );
  }
}
