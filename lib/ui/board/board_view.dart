import 'package:flutter/widgets.dart';

import '../../engine/engine.dart';
import '../themes/game_theme.dart';
import 'board_geometry.dart';

/// The board, preview strip and danger line, drawn by one painter at the
/// size [geometry] gives.
class BoardView extends StatelessWidget {
  const BoardView({
    super.key,
    required this.state,
    required this.geometry,
    required this.theme,
    required this.onTapCell,
  });

  final GameState state;
  final BoardGeometry geometry;
  final GameTheme theme;
  final ValueChanged<Cell> onTapCell;

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    // Pointer-down, not tap-up: the turn starts the instant a finger lands.
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: (e) {
        final cell = geometry.cellAt(e.localPosition);
        if (cell != null) onTapCell(cell);
      },
      child: RepaintBoundary(
        child: CustomPaint(
          size: geometry.size,
          painter: BoardPainter(
            state: state,
            theme: theme,
            geometry: geometry,
            devicePixelRatio: dpr,
          ),
        ),
      ),
    );
  }
}

class BoardPainter extends CustomPainter {
  BoardPainter({
    required this.state,
    required this.theme,
    required this.geometry,
    required this.devicePixelRatio,
  });

  final GameState state;
  final GameTheme theme;
  final BoardGeometry geometry;
  final double devicePixelRatio;

  /// Gap between tiles: about 1.5 logical px, snapped to whole pixels.
  double get _inset =>
      (0.75 * devicePixelRatio).roundToDouble().clamp(1, 4) / devicePixelRatio;

  static const previewAlpha = 0.4;

  @override
  void paint(Canvas canvas, Size size) {
    final g = geometry;
    final paint = Paint()..isAntiAlias = false;

    // Board background (grid plus preview strip).
    paint.color = theme.boardBackground;
    canvas.drawRect(g.gridRect, paint);
    canvas.drawRect(Rect.fromLTWH(0, g.previewTop, g.gridWidth, g.tile), paint);

    // Tiles. An overflowing tile at game over pokes into the headroom band.
    final inset = _inset;
    canvas.save();
    canvas.clipRect(Rect.fromLTRB(0, 0, g.gridWidth, g.gridBottom));
    for (final (cell, tile) in state.board.tiles) {
      paint.color = theme.tileColors[tile.colorIndex];
      canvas.drawRect(g.cellRect(cell.col, cell.row).deflate(inset), paint);
    }
    canvas.restore();

    // Preview strip: the exact next row, dimmed.
    if (state.upcomingRows.isNotEmpty) {
      final row = state.nextRow;
      for (var c = 0; c < row.length; c++) {
        paint.color = theme.tileColors[row[c]].withValues(alpha: previewAlpha);
        canvas.drawRect(g.previewRect(c).deflate(inset), paint);
      }
    }

    _drawDangerLine(canvas, g);
  }

  void _drawDangerLine(Canvas canvas, BoardGeometry g) {
    final stroke = (2 * devicePixelRatio).roundToDouble() / devicePixelRatio;
    final paint = Paint()
      ..color = theme.dangerLine
      ..isAntiAlias = false;
    final y = g.gridTop - stroke;
    final dash = g.tile / 4;
    for (var x = 0.0; x < g.gridWidth; x += dash * 2) {
      canvas.drawRect(Rect.fromLTWH(x, y, dash, stroke), paint);
    }
  }

  @override
  bool shouldRepaint(BoardPainter old) =>
      !identical(old.state, state) ||
      old.theme != theme ||
      old.geometry.tile != geometry.tile ||
      old.devicePixelRatio != devicePixelRatio;
}
