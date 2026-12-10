import 'dart:math';
import 'dart:ui';

import '../../engine/engine.dart';

/// Where everything sits on the board canvas, shared by painting and hit
/// testing so they can never disagree.
///
/// Layout, top to bottom: a small headroom band (the danger line, and where
/// an overflowing tile pokes out at game over), the grid, a gap, and the
/// one-row preview strip.
class BoardGeometry {
  const BoardGeometry({
    required this.tile,
    required this.columns,
    required this.rows,
  });

  /// Fits the largest whole-pixel tile into [available].
  factory BoardGeometry.fit(
    Size available, {
    required int columns,
    required int rows,
    double devicePixelRatio = 1,
  }) {
    final raw = min(
      available.width / columns,
      available.height / (rows + headroomTiles + previewGapTiles + 1),
    );
    final tile = (raw * devicePixelRatio).floorToDouble() / devicePixelRatio;
    return BoardGeometry(tile: max(tile, 1), columns: columns, rows: rows);
  }

  static const headroomTiles = 0.5;
  static const previewGapTiles = 0.35;

  final double tile;
  final int columns;
  final int rows;

  double get gridTop => tile * headroomTiles;
  double get gridWidth => columns * tile;
  double get gridBottom => gridTop + rows * tile;
  double get previewTop => gridBottom + tile * previewGapTiles;
  Size get size => Size(gridWidth, previewTop + tile);
  Rect get gridRect => Rect.fromLTRB(0, gridTop, gridWidth, gridBottom);

  /// The square for [col], [row] (row 0 at the bottom). Rows at or above
  /// [rows] land in the headroom band.
  Rect cellRect(int col, int row) =>
      Rect.fromLTWH(col * tile, gridTop + (rows - 1 - row) * tile, tile, tile);

  Rect previewRect(int col) =>
      Rect.fromLTWH(col * tile, previewTop, tile, tile);

  /// The grid cell under [p], or null outside the grid.
  Cell? cellAt(Offset p) {
    if (p.dx < 0 || p.dx >= gridWidth) return null;
    if (p.dy < gridTop || p.dy >= gridBottom) return null;
    final col = (p.dx / tile).floor();
    final row = rows - 1 - ((p.dy - gridTop) / tile).floor();
    return Cell(col, row);
  }
}
