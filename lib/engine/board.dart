/// One coloured tile. [id] is unique within a game, so the UI can follow the
/// same tile as it falls and rises.
class Tile {
  const Tile(this.id, this.colorIndex);

  final int id;

  /// Index into the active theme's palette (0..6), never a real colour.
  final int colorIndex;

  @override
  bool operator ==(Object other) =>
      other is Tile && other.id == id && other.colorIndex == colorIndex;

  @override
  int get hashCode => Object.hash(id, colorIndex);

  @override
  String toString() => 'Tile#$id(c$colorIndex)';
}

/// A board position. Row 0 is the bottom.
class Cell {
  const Cell(this.col, this.row);

  final int col;
  final int row;

  @override
  bool operator ==(Object other) =>
      other is Cell && other.col == col && other.row == row;

  @override
  int get hashCode => Object.hash(col, row);

  @override
  String toString() => '($col,$row)';
}

/// The board as column stacks: `columns[c][0]` is the bottom tile of column
/// c. Gravity always holds, so a column never has gaps.
class Board {
  Board(List<List<Tile>> columns)
    : columns = List.unmodifiable([
        for (final c in columns) List<Tile>.unmodifiable(c),
      ]);

  final List<List<Tile>> columns;

  int get width => columns.length;

  int heightOf(int col) => columns[col].length;

  int get maxHeight {
    var m = 0;
    for (final c in columns) {
      if (c.length > m) m = c.length;
    }
    return m;
  }

  int get tileCount {
    var n = 0;
    for (final c in columns) {
      n += c.length;
    }
    return n;
  }

  Tile? tileAt(Cell cell) {
    if (cell.col < 0 || cell.col >= columns.length || cell.row < 0) return null;
    final column = columns[cell.col];
    return cell.row < column.length ? column[cell.row] : null;
  }

  /// Every tile with its cell, column by column, bottom to top.
  Iterable<(Cell, Tile)> get tiles sync* {
    for (var c = 0; c < columns.length; c++) {
      for (var r = 0; r < columns[c].length; r++) {
        yield (Cell(c, r), columns[c][r]);
      }
    }
  }

  List<List<Tile>> mutableCopy() => [
    for (final c in columns) [...c],
  ];
}
