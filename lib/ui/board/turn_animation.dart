import 'dart:math';

import 'package:flutter/animation.dart';

import '../../engine/engine.dart';
import 'board_geometry.dart';

/// Animation timings, in milliseconds. A full turn takes about 400 ms, and
/// a new tap always cuts it short, so these never slow a fast player.
abstract final class TurnTiming {
  /// Delay between wave steps, shrunk for huge islands so the wave never
  /// spreads over more than [maxWaveSpread].
  static const waveStep = 15.0;
  static const maxWaveSpread = 120.0;

  /// Popped tiles fly off (see FlyingTile); once the last one has launched,
  /// the tiles above wait this long, then fall into the gaps.
  static const fallDelay = 70.0;
  static const fall = 120.0;
  static const rise = 120.0;
}

/// Where a tile is drawn at one instant.
class TileFrame {
  const TileFrame(this.rect, this.colorIndex, this.alpha, this.finalCell);
  final Rect rect;
  final int colorIndex;
  final double alpha;

  /// Where the tile is in the engine's state (what a tap on it means).
  final Cell finalCell;
}

/// One turn's animation, from the board before the tap to [state]. Pure
/// function of time: no controllers, nothing to cancel.
class TurnAnimation {
  TurnAnimation({
    required this.state,
    required this.result,
    required this.startMs,
  }) {
    final lastStep = result.waveSteps - 1;
    stepMs = lastStep <= 0
        ? TurnTiming.waveStep
        : min(TurnTiming.waveStep, TurnTiming.maxWaveSpread / lastStep);
    final waveEnd = max(0, lastStep) * stepMs;
    fallStart = waveEnd + TurnTiming.fallDelay;
    riseStart = fallStart + (result.falls.isEmpty ? 0 : TurnTiming.fall);
    riseEnd = riseStart + (pushed ? TurnTiming.rise : 0);
    endMs = riseEnd;

    for (final m in result.falls) {
      _fallFrom[m.tileId] = m.fromRow;
    }
    if (pushed) {
      for (final t in result.pushedRow!) {
        _pushedIds.add(t.id);
      }
    }
  }

  final GameState state;
  final TurnResult result;

  /// Clock time (ms) the turn started.
  final double startMs;

  late final double stepMs;
  late final double fallStart, riseStart, riseEnd, endMs;
  final _fallFrom = <int, int>{};
  final _pushedIds = <int>{};

  bool get pushed => result.pushedRow != null;

  /// Relative time at which wave [step] pops.
  double popStart(int step) => step * stepMs;

  bool isDone(double nowMs) => nowMs - startMs >= endMs;

  double _fallP(double t) =>
      Curves.easeIn.transform(((t - fallStart) / TurnTiming.fall).clamp(0, 1));

  double riseProgress(double nowMs) => !pushed
      ? 1
      : Curves.easeOut.transform(
          ((nowMs - startMs - riseStart) / TurnTiming.rise).clamp(0, 1),
        );

  /// Every surviving and incoming tile at [nowMs].
  Iterable<TileFrame> tiles(
    double nowMs,
    BoardGeometry g,
    double previewAlpha,
  ) sync* {
    final t = nowMs - startMs;
    final fallP = _fallP(t);
    final riseP = riseProgress(nowMs);
    final lift = pushed ? 1 : 0;

    for (final (cell, tile) in state.board.tiles) {
      if (_pushedIds.contains(tile.id)) {
        // The previewed row slides up from the strip into row 0.
        final from = g.previewRect(cell.col);
        final to = g.cellRect(cell.col, 0);
        yield TileFrame(
          Rect.lerp(from, to, riseP)!,
          tile.colorIndex,
          previewAlpha + (1 - previewAlpha) * riseP,
          cell,
        );
        continue;
      }
      final settled = cell.row - lift; // row after gravity, before the push
      final start = _fallFrom[tile.id] ?? settled;
      final row = start + (settled - start) * fallP + riseP * lift;
      yield TileFrame(_rowRect(g, cell.col, row), tile.colorIndex, 1, cell);
    }
  }

  static Rect _rowRect(BoardGeometry g, int col, double row) => Rect.fromLTWH(
    col * g.tile,
    g.gridTop + (g.rows - 1 - row) * g.tile,
    g.tile,
    g.tile,
  );
}
