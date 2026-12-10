import 'dart:convert';

import 'package:island_pop/engine/engine.dart';
import 'package:test/test.dart';

import 'helpers.dart';

/// Proves the power-up seams with test-only modifiers. None ship in v1.

/// STOP: no new rows for [turnsLeft] turns.
class FreezeRows extends Modifier {
  const FreezeRows(this.turnsLeft);
  final int turnsLeft;

  @override
  String get type => 'freeze';
  @override
  Map<String, Object?> toJson() => {'turnsLeft': turnsLeft};
  @override
  bool shouldPushRow(TurnContext ctx) => false;
  @override
  Modifier? onTurnEnd(TurnContext ctx) =>
      turnsLeft > 1 ? FreezeRows(turnsLeft - 1) : null;
}

/// Crosshair-style: pop only the tapped tile, not its island.
class SingleTile extends Modifier {
  const SingleTile();
  @override
  String get type => 'single';
  @override
  List<WaveCell> selectCells(TurnContext ctx, List<WaveCell> proposed) =>
      proposed.take(1).toList();
  @override
  Modifier? onTurnEnd(TurnContext ctx) => null;
}

/// Monochrome rows and double points.
class Mono extends Modifier {
  const Mono();
  @override
  String get type => 'mono';
  @override
  List<int> generateRow(List<int> row, RowInfo info) =>
      List.filled(row.length, 0);
  @override
  int scorePoints(TurnContext ctx, int points) => points * 2;
}

const registry = ModifierRegistry({
  'freeze': _freeze,
  'single': _single,
  'mono': _mono,
});
Modifier _freeze(Map<String, Object?> j) => FreezeRows(j['turnsLeft'] as int);
Modifier _single(Map<String, Object?> j) => const SingleTile();
Modifier _mono(Map<String, Object?> j) => const Mono();

void main() {
  const engine = GameEngine();
  final board = [
    [0, 0, 1],
    [0, 2],
    [3],
    [1],
  ];

  test('shouldPushRow skips the push, then the modifier expires', () {
    var s = stateFrom(board, modifiers: [const FreezeRows(2)]);
    TurnResult r;

    (s, r) = engine.apply(s, tap(3, 0));
    expect(r.pushedRow, isNull);
    expect(s.board.tileCount, 6);
    expect((s.modifiers.single as FreezeRows).turnsLeft, 1);

    (s, r) = engine.apply(s, tap(2, 0));
    expect(r.pushedRow, isNull);
    expect(s.modifiers, isEmpty);

    (s, r) = engine.apply(s, tap(0, 0));
    expect(r.pushedRow, isNotNull);
  });

  test('selectCells narrows the pop', () {
    final s = stateFrom(board, modifiers: [const SingleTile()]);
    final (next, r) = engine.apply(s, tap(0, 0));
    expect(r.popped, hasLength(1));
    expect(next.modifiers, isEmpty);
  });

  test('generateRow and scorePoints hooks', () {
    final s = stateFrom(board, modifiers: [const Mono()]);
    final (next, r) = engine.apply(s, tap(0, 0));
    expect(r.points, 6);
    expect(next.nextRow, [0, 0, 0, 0]);
  });

  test('modifiers survive save and load', () {
    final s = stateFrom(board, modifiers: [const FreezeRows(3), const Mono()]);
    final loaded = GameState.fromJson(
      jsonDecode(jsonEncode(s.toJson(registry))) as Map<String, Object?>,
      registry,
    );
    expect(loaded.toJson(registry), s.toJson(registry));
    expect((loaded.modifiers.first as FreezeRows).turnsLeft, 3);
  });

  test('unknown modifier types fail loudly', () {
    final json = stateFrom(board, modifiers: [const Mono()]).toJson(registry);
    expect(() => GameState.fromJson(json), throwsFormatException);
  });
}
