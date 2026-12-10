import 'dart:convert';

import 'package:island_pop/engine/engine.dart';
import 'package:test/test.dart';

const engine = GameEngine();

/// Deterministic test player: taps the top tile of the tallest column.
TapTile _move(GameState s) {
  var col = 0;
  for (var c = 1; c < s.board.width; c++) {
    if (s.board.heightOf(c) > s.board.heightOf(col)) col = c;
  }
  return TapTile(Cell(col, s.board.heightOf(col) - 1));
}

void main() {
  test('a saved game resumes exactly where it left off', () {
    var straight = engine.newGame(seed: 2024);
    for (var i = 0; i < 25; i++) {
      (straight, _) = engine.apply(straight, _move(straight));
    }

    // Save, reload through real JSON text, keep playing both copies.
    var resumed = GameState.fromJson(
      jsonDecode(jsonEncode(straight.toJson())) as Map<String, Object?>,
    );
    expect(resumed.toJson(), straight.toJson());

    for (var i = 0; i < 100 && !straight.isOver; i++) {
      final move = _move(straight);
      (straight, _) = engine.apply(straight, move);
      (resumed, _) = engine.apply(resumed, move);
      expect(resumed.toJson(), straight.toJson());
    }
  });

  test('replays serialise and reproduce the game', () {
    var state = engine.newGame(seed: 77);
    final actions = <GameAction>[];
    for (var i = 0; i < 40 && !state.isOver; i++) {
      final a = _move(state);
      actions.add(a);
      (state, _) = engine.apply(state, a);
    }
    final replay = Replay.fromJson(
      jsonDecode(jsonEncode(Replay(seed: 77, actions: actions).toJson()))
          as Map<String, Object?>,
    );
    expect(replay.run(engine).toJson(), state.toJson());
  });
}
