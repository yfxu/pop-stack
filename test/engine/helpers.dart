import 'package:island_pop/engine/engine.dart';

/// Builds a live state from column colour lists (bottom first). Tile ids are
/// assigned column by column from 0.
GameState stateFrom(
  List<List<int>> columnColors, {
  List<List<int>> upcoming = const [
    [0, 1, 2, 3],
  ],
  int turn = 0,
  int activeColors = 4,
  int score = 0,
  int seed = 1,
  List<Modifier> modifiers = const [],
}) {
  var id = 0;
  final columns = [
    for (final c in columnColors) [for (final color in c) Tile(id++, color)],
  ];
  return GameState(
    seed: seed,
    board: Board(columns),
    upcomingRows: upcoming,
    score: score,
    turn: turn,
    activeColors: activeColors,
    rngState: seed,
    nextTileId: id,
    isOver: false,
    modifiers: modifiers,
  );
}

List<List<int>> colorsOf(Board board) => [
      for (final c in board.columns) [for (final t in c) t.colorIndex],
    ];

TapTile tap(int col, int row) => TapTile(Cell(col, row));
