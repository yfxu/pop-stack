import 'package:island_pop/engine/engine.dart';
import 'package:test/test.dart';

/// Plays thousands of random seeded games, checking invariants every turn.
void main() {
  const engine = GameEngine();
  const games = 2000;

  test('invariants hold across $games random games', () {
    var totalTurns = 0;
    for (var g = 0; g < games; g++) {
      var state = engine.newGame(seed: g);
      final picker = Rng(g * 7919 + 1);
      var guard = 0;

      while (!state.isOver && guard++ < 5000) {
        final before = state;
        // Pick a random occupied cell (taps on empty cells are tested
        // separately and would only slow this down).
        final cells = [for (final (cell, _) in before.board.tiles) cell];
        final cell = cells[picker.nextInt(cells.length)];
        final (after, result) = engine.apply(before, TapTile(cell));
        final ctx = 'seed $g turn ${before.turn}';

        expect(result.accepted, isTrue, reason: ctx);
        expect(result.popped, isNotEmpty, reason: ctx);

        // Tile count: before − popped + one row.
        expect(
          after.board.tileCount,
          before.board.tileCount - result.popped.length + 4,
          reason: ctx,
        );

        // Columns never have gaps: implied by the column representation, so
        // check every popped tile is gone and every other tile survived.
        final poppedIds = {for (final p in result.popped) p.tile.id};
        final beforeIds = {for (final (_, t) in before.board.tiles) t.id};
        final afterIds = {for (final (_, t) in after.board.tiles) t.id};
        final pushedIds = {for (final t in result.pushedRow!) t.id};
        expect(
          afterIds,
          beforeIds.difference(poppedIds).union(pushedIds),
          reason: ctx,
        );

        // Every popped tile shares the tapped colour.
        final color = before.board.tileAt(cell)!.colorIndex;
        expect(
          result.popped.every((p) => p.tile.colorIndex == color),
          isTrue,
          reason: ctx,
        );

        // Colours stay within range.
        for (final (_, t) in after.board.tiles) {
          expect(
            t.colorIndex,
            inInclusiveRange(0, after.activeColors - 1),
            reason: ctx,
          );
        }

        // A live board never exceeds the height; a finished one does.
        if (after.isOver) {
          expect(after.board.maxHeight, greaterThan(20), reason: ctx);
          expect(after.turn, before.turn, reason: ctx);
        } else {
          expect(after.board.maxHeight, lessThanOrEqualTo(20), reason: ctx);
          expect(after.turn, before.turn + 1, reason: ctx);
        }

        expect(after.score, before.score + result.points, reason: ctx);
        expect(
          after.upcomingRows,
          hasLength(after.isOver ? 0 : 1),
          reason: ctx,
        );
        state = after;
      }
      expect(state.isOver, isTrue, reason: 'seed $g should end');
      totalTurns += state.turn;
    }
    // Sanity: random play survives for a while on average.
    expect(totalTurns / games, greaterThan(5));
  });
}
