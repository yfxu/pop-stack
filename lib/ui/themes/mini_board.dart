import 'package:flutter/widgets.dart';

import '../board/tile_shadow.dart';
import '../board/tile_symbols.dart';
import 'game_theme.dart';

/// A small sample board in [theme]: every tile colour, a few islands, the
/// danger line and a preview row, so a theme can be judged at a glance.
class MiniBoard extends StatelessWidget {
  const MiniBoard({super.key, required this.theme, this.symbols = false});

  final GameTheme theme;
  final bool symbols;

  /// Rows top to bottom; digits are colour indices, '.' is empty. The last
  /// row is the dimmed preview.
  static const pattern = [
    '....',
    '....',
    '5...',
    '56.4',
    '0624',
    '0011',
    '3021',
    '2331',
    '-',
    '1302',
  ];

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 4 / (pattern.length - 0.6),
      child: CustomPaint(painter: _MiniBoardPainter(theme, symbols)),
    );
  }
}

class _MiniBoardPainter extends CustomPainter {
  _MiniBoardPainter(this.theme, this.symbols);
  final GameTheme theme;
  final bool symbols;

  @override
  void paint(Canvas canvas, Size size) {
    final tile = size.width / 4;
    final paint = Paint()..isAntiAlias = false;
    final gridRows = MiniBoard.pattern.indexOf('-');
    paint.color = theme.boardBackground;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, gridRows * tile), paint);
    // Shadows first, all in one flat layer.
    final rects = <(Rect, double)>[];
    var y = 0.0;
    for (final row in MiniBoard.pattern) {
      if (row == '-') {
        y += tile * 0.4;
        continue;
      }
      final preview = y > gridRows * tile;
      for (var c = 0; c < row.length; c++) {
        if (int.tryParse(row[c]) == null) continue;
        rects.add((Rect.fromLTWH(c * tile, y, tile, tile), preview ? 0.4 : 1));
      }
      y += tile;
    }
    TileShadow.drawFlat(
      canvas,
      Offset.zero & size,
      theme.tileShadow,
      TileShadow.offset(tile),
      rects,
    );
    y = 0.0;
    for (final row in MiniBoard.pattern) {
      if (row == '-') {
        y += tile * 0.4;
        continue;
      }
      final preview = y > gridRows * tile;
      for (var c = 0; c < row.length; c++) {
        final i = int.tryParse(row[c]);
        if (i == null) continue;
        final color = theme.tileColors[i];
        final rect = Rect.fromLTWH(c * tile, y, tile, tile);
        paint.color = preview ? color.withValues(alpha: 0.4) : color;
        canvas.drawRect(rect, paint);
        if (symbols) {
          TileSymbols.draw(canvas, rect, i, color, opacity: preview ? 0.4 : 1);
        }
      }
      y += tile;
    }
    // Danger line along the top.
    paint.color = theme.dangerLine;
    final dash = tile / 4;
    for (var x = 0.0; x < size.width; x += dash * 2) {
      canvas.drawRect(Rect.fromLTWH(x, 0, dash, 2), paint);
    }
  }

  @override
  bool shouldRepaint(_MiniBoardPainter old) =>
      old.theme != theme || old.symbols != symbols;
}
