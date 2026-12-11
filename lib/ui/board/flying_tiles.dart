import 'dart:math';
import 'dart:ui';

/// A popped tile tumbling off the screen: it launches with a random upward,
/// sideways and spinning kick, then gravity takes it below the screen edge.
///
/// Flying tiles live on the board's clock, independent of turns, so a fast
/// tap never cuts them short and several waves can be in the air at once.
class FlyingTile {
  FlyingTile({
    required this.origin,
    required this.colorIndex,
    required this.startMs,
    required this.tile,
    required double exitY,
    required int seed,
  }) {
    var s = (seed * 2654435761) & 0x7fffffff;
    double next() {
      s = (s * 1103515245 + 12345) & 0x7fffffff;
      return s / 0x7fffffff;
    }

    // Tile units per second; negative y is up.
    vx = (next() * 2 - 1) * maxSideSpeed;
    vy = -(minLaunch + next() * (maxLaunch - minLaunch));
    spin = (next() < 0.5 ? -1 : 1) * (minSpin + next() * (maxSpin - minSpin));

    // When the tile's top edge passes [exitY]: solve
    // origin.dy + (vy*t + g*t²/2) * tile = exitY + tile.
    final d = (exitY - origin.dy) / tile + 1;
    final t = (-vy + sqrt(vy * vy + 2 * gravity * max(d, 0))) / gravity;
    endMs = startMs + t * 1000;
  }

  static const gravity = 46.0; // tiles/s²
  static const minLaunch = 6.0, maxLaunch = 10.0; // upward kick, tiles/s
  static const maxSideSpeed = 3.2; // tiles/s
  static const minSpin = 2.0, maxSpin = 7.0; // rad/s

  /// Centre of the tile's cell when it launched.
  final Offset origin;
  final int colorIndex;
  final double startMs;
  final double tile;

  late final double vx, vy, spin, endMs;

  bool isDone(double nowMs) => nowMs >= endMs;

  /// Draws the tile at [nowMs]; before launch it sits in its cell.
  /// [decorate] draws extra detail (a tile symbol) in the tile's rect.
  void paint(
    Canvas canvas,
    double nowMs,
    double size,
    Paint paint, {
    void Function(Rect rect)? decorate,
    Paint? shadow,
    Offset shadowOffset = Offset.zero,
  }) {
    final t = max(0.0, (nowMs - startMs) / 1000);
    final dx = vx * t * tile;
    final dy = (vy * t + 0.5 * gravity * t * t) * tile;
    canvas.save();
    canvas.translate(origin.dx + dx, origin.dy + dy);
    final rect = Rect.fromCenter(
      center: Offset.zero,
      width: size,
      height: size,
    );
    if (shadow != null) {
      // The light doesn't turn with the tile: offset in screen space, then
      // rotate the shadow's square like the tile's.
      canvas.save();
      canvas.translate(shadowOffset.dx, shadowOffset.dy);
      if (t > 0) canvas.rotate(spin * t);
      canvas.drawRect(rect, shadow);
      canvas.restore();
    }
    if (t > 0) canvas.rotate(spin * t);
    canvas.drawRect(rect, paint);
    decorate?.call(rect);
    canvas.restore();
  }
}
