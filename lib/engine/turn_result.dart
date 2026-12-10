import 'board.dart';

/// A tile removed this turn, where it was, and which wave step it pops on.
class PoppedTile {
  const PoppedTile(this.tile, this.cell, this.step);

  final Tile tile;
  final Cell cell;
  final int step;
}

/// A surviving tile that fell during gravity (rows before the row push).
class TileMove {
  const TileMove(this.tileId, this.col, this.fromRow, this.toRow);

  final int tileId;
  final int col;
  final int fromRow;
  final int toRow;

  @override
  String toString() => 'Move#$tileId c$col $fromRow→$toRow';
}

/// Everything that happened in one turn, in the order the UI animates it:
/// pop (in wave steps), fall, rise (if [pushedRow] is set, every tile moves
/// up one row and [pushedRow] enters at row 0). The UI never re-derives
/// game logic from the boards.
class TurnResult {
  const TurnResult({
    required this.popped,
    required this.falls,
    required this.pushedRow,
    required this.points,
    required this.unlockedColors,
    required this.gameOver,
  }) : accepted = true;

  const TurnResult._ignored()
      : accepted = false,
        popped = const [],
        falls = const [],
        pushedRow = null,
        points = 0,
        unlockedColors = null,
        gameOver = false;

  /// Result for an input that changed nothing (empty cell, game over).
  static const ignored = TurnResult._ignored();

  /// False if the action was ignored and did not use a turn.
  final bool accepted;

  /// Popped tiles in wave order (ascending [PoppedTile.step]).
  final List<PoppedTile> popped;
  final List<TileMove> falls;

  /// The row pushed in at the bottom, or null if a modifier skipped it.
  final List<Tile>? pushedRow;
  final int points;

  /// The new colour count if a colour unlocked this turn.
  final int? unlockedColors;
  final bool gameOver;

  int get waveSteps => popped.isEmpty ? 0 : popped.last.step + 1;
}
