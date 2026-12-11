import 'dart:math';
import 'dart:ui';

/// Optional shapes that tell tile colours apart without relying on colour
/// (Settings → Tile symbols). One shape per colour index, in every theme.
abstract final class TileSymbols {
  static const names = [
    'circle', 'triangle', 'diamond', 'plus', 'bar', 'ring', 'cross', //
  ];

  /// Draws the symbol for [colorIndex] centred in [rect]. Dark on light
  /// tiles, light on dark ones, so it shows on every colour.
  static void draw(
    Canvas canvas,
    Rect rect,
    int colorIndex,
    Color tile, {
    double opacity = 1,
  }) {
    final lightTile = tile.computeLuminance() > 0.4;
    final paint = Paint()
      ..isAntiAlias = true
      ..color = (lightTile ? const Color(0xFF000000) : const Color(0xFFFFFFFF))
          .withValues(alpha: 0.5 * opacity);
    final c = rect.center;
    final r = rect.shortestSide * 0.2; // symbol "radius"
    final stroke = max(1.5, rect.shortestSide * 0.08);

    switch (colorIndex) {
      case 0: // circle
        canvas.drawCircle(c, r, paint);
      case 1: // triangle
        canvas.drawPath(
          Path()
            ..moveTo(c.dx, c.dy - r * 1.1)
            ..lineTo(c.dx + r * 1.1, c.dy + r * 0.8)
            ..lineTo(c.dx - r * 1.1, c.dy + r * 0.8)
            ..close(),
          paint,
        );
      case 2: // diamond
        canvas.drawPath(
          Path()
            ..moveTo(c.dx, c.dy - r * 1.2)
            ..lineTo(c.dx + r * 1.2, c.dy)
            ..lineTo(c.dx, c.dy + r * 1.2)
            ..lineTo(c.dx - r * 1.2, c.dy)
            ..close(),
          paint,
        );
      case 3: // plus
        final w = stroke * 1.2;
        canvas.drawRect(
          Rect.fromCenter(center: c, width: r * 2.2, height: w),
          paint,
        );
        canvas.drawRect(
          Rect.fromCenter(center: c, width: w, height: r * 2.2),
          paint,
        );
      case 4: // bar
        canvas.drawRect(
          Rect.fromCenter(center: c, width: r * 2.4, height: stroke * 1.6),
          paint,
        );
      case 5: // ring
        canvas.drawCircle(
          c,
          r,
          paint
            ..style = PaintingStyle.stroke
            ..strokeWidth = stroke,
        );
      default: // cross
        paint
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke * 1.2
          ..strokeCap = StrokeCap.butt;
        final d = r * 0.95;
        canvas.drawLine(c + Offset(-d, -d), c + Offset(d, d), paint);
        canvas.drawLine(c + Offset(d, -d), c + Offset(-d, d), paint);
    }
  }
}
