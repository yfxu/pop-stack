import 'dart:ui';

/// The flat drop shadow every tile casts: an unblurred copy of the square,
/// shifted down and right by a fixed fraction of a tile.
abstract final class TileShadow {
  /// Shadow offset as a fraction of the tile size.
  static const fraction = 0.08;

  /// The offset for [tile]-sized squares, snapped to whole device pixels so
  /// shadow edges stay crisp.
  static Offset offset(double tile, [double devicePixelRatio = 1]) {
    final px = (tile * fraction * devicePixelRatio).roundToDouble();
    final d = (px < 1 ? 1 : px) / devicePixelRatio;
    return Offset(d, d);
  }

  /// Draws the shadows of a set of tiles lying flat in one plane. They are
  /// painted opaque into a layer that is then made translucent as a whole,
  /// so overlapping shadows don't darken where they meet. [rects] yields
  /// each tile's rect and its opacity (fading tiles cast fading shadows).
  static void drawFlat(
    Canvas canvas,
    Rect bounds,
    Color shadow,
    Offset offset,
    Iterable<(Rect, double)> rects,
  ) {
    canvas.saveLayer(
      bounds.inflate(offset.dx),
      Paint()..color = Color.fromRGBO(0, 0, 0, shadow.a),
    );
    final paint = Paint()..isAntiAlias = false;
    final solid = shadow.withValues(alpha: 1);
    for (final (rect, alpha) in rects) {
      paint.color = solid.withValues(alpha: alpha);
      canvas.drawRect(rect.shift(offset), paint);
    }
    canvas.restore();
  }
}
