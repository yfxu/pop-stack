import 'board.dart';

/// Every player input is an action passed to `GameEngine.apply`. A future
/// power-up is just another subclass, e.g. `UsePowerUp(kind, target)`.
sealed class GameAction {
  const GameAction();

  Map<String, Object?> toJson();

  static GameAction fromJson(Map<String, Object?> json) {
    return switch (json['type']) {
      'tap' => TapTile(Cell(json['col'] as int, json['row'] as int)),
      final t => throw FormatException('Unknown action type "$t"'),
    };
  }
}

/// Tap a tile to pop its island.
final class TapTile extends GameAction {
  const TapTile(this.cell);

  final Cell cell;

  @override
  Map<String, Object?> toJson() => {
    'type': 'tap',
    'col': cell.col,
    'row': cell.row,
  };

  @override
  bool operator ==(Object other) => other is TapTile && other.cell == cell;

  @override
  int get hashCode => cell.hashCode;

  @override
  String toString() => 'TapTile$cell';
}
