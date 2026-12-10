import '../engine/engine.dart';

/// State edits for the debug menu (debug builds only). They build states the
/// engine could reach, so play continues normally afterwards.

/// Jumps the turn counter, applying the colour ramp for that turn. The
/// queued preview keeps its colours, as it would in a real game.
GameState debugJumpToTurn(GameState s, GameConfig config, int turn) =>
    s.copyWith(turn: turn, activeColors: activeColorsForTurn(config, turn));

/// Tops every column up to [height] with random active colours.
GameState debugFillBoard(GameState s, int height) {
  final rng = Rng.fromState(s.rngState);
  var nextId = s.nextTileId;
  final columns = s.board.mutableCopy();
  for (final column in columns) {
    while (column.length < height) {
      column.add(Tile(nextId++, rng.nextInt(s.activeColors)));
    }
  }
  return s.copyWith(
    board: Board(columns),
    nextTileId: nextId,
    rngState: rng.state,
  );
}
