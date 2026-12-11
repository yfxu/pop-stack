import 'package:clock/clock.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../../app/game_feedback.dart';
import '../../engine/engine.dart';
import '../themes/game_theme.dart';
import 'board_geometry.dart';
import 'flying_tiles.dart';
import 'tile_shadow.dart';
import 'tile_symbols.dart';
import 'turn_animation.dart';

/// Plays a turn for a tapped cell; returns the new state and result, or
/// null if the tap was ignored.
typedef TurnHandler = (GameState, TurnResult)? Function(Cell cell);

/// The board, preview strip and danger line, with turn animations.
///
/// Snappiness rules:
/// * Input fires on pointer-down, and the turn's animation, haptic and first
///   pop sound start inside that same event.
/// * A tap mid-animation hits the tile where it is drawn, then the old
///   animation jumps to its end and the new one starts at once.
/// * Frames repaint only the painter (no widget rebuilds), and the ticker
///   runs only while something is moving.
class BoardView extends StatefulWidget {
  const BoardView({
    super.key,
    required this.state,
    required this.geometry,
    required this.theme,
    required this.onTurn,
    this.feedback = const SilentFeedback(),
    this.symbols = false,
  });

  final GameState state;
  final BoardGeometry geometry;
  final GameTheme theme;
  final TurnHandler onTurn;
  final GameFeedback feedback;

  /// Draw a colour-blind symbol on each tile.
  final bool symbols;

  @override
  State<BoardView> createState() => _BoardViewState();
}

class _BoardViewState extends State<BoardView>
    with SingleTickerProviderStateMixin {
  // Real time on device; fake (controllable) time in widget tests.
  final _clock = clock.stopwatch()..start();
  final _frame = ValueNotifier<double>(0);
  late final Ticker _ticker = createTicker((_) => _onFrame());

  TurnAnimation? _anim;
  final List<FlyingTile> _flying = [];
  final List<(double, VoidCallback)> _events = [];

  double get _now => _clock.elapsedMicroseconds / 1000;

  @override
  void didUpdateWidget(BoardView old) {
    super.didUpdateWidget(old);
    // A state we didn't animate (new game, debug edits): show it as is.
    if (!identical(widget.state, _anim?.state) &&
        !identical(widget.state, old.state)) {
      _anim = null;
      _events.clear();
      _flying.clear();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _frame.dispose();
    super.dispose();
  }

  void _onPointerDown(PointerDownEvent e) {
    final now = _now;
    final cell = _hitTest(e.localPosition, now);
    if (cell == null) return;
    final turn = widget.onTurn(cell);
    if (turn == null) return;
    _startTurn(turn.$1, turn.$2, now);
  }

  /// The engine cell under [p], judged by where tiles are drawn right now.
  Cell? _hitTest(Offset p, double now) {
    final anim = _anim;
    if (anim == null || anim.isDone(now)) return widget.geometry.cellAt(p);
    for (final f in anim.tiles(
      now,
      widget.geometry,
      BoardPainter.previewAlpha,
    )) {
      if (f.rect.contains(p)) return f.finalCell;
    }
    return null; // empty space or a tile mid-pop
  }

  void _startTurn(GameState state, TurnResult result, double now) {
    final anim = TurnAnimation(state: state, result: result, startMs: now);
    _anim = anim;

    // Sounds still pending from a cut-short turn are dropped; its particles
    // tiles keep flying.
    _events.clear();
    final fb = widget.feedback;
    fb.turnStarted(result);
    fb.popStep(result, 0);
    for (var step = 1; step < result.waveSteps; step++) {
      final s = step;
      _events.add((now + anim.popStart(s), () => fb.popStep(result, s)));
    }
    if (result.gameOver) {
      _events.add((now + anim.riseStart, fb.gameOver));
    } else if (result.unlockedColors != null) {
      _events.add((now + anim.riseEnd, fb.colourUnlocked));
    }

    // Popped tiles launch in wave order and fall until they leave the
    // screen, so find the screen's bottom edge in board coordinates.
    final g = widget.geometry;
    final box = context.findRenderObject() as RenderBox?;
    final boardTop = box?.localToGlobal(Offset.zero).dy ?? 0;
    final exitY = MediaQuery.sizeOf(context).height - boardTop;
    for (final p in result.popped) {
      _flying.add(
        FlyingTile(
          origin: g.cellRect(p.cell.col, p.cell.row).center,
          colorIndex: p.tile.colorIndex,
          startMs: now + anim.popStart(p.step),
          tile: g.tile,
          exitY: exitY,
          seed: p.tile.id,
        ),
      );
    }

    _frame.value = now;
    if (!_ticker.isActive) _ticker.start();
  }

  void _onFrame() {
    final now = _now;
    if (_events.isNotEmpty) {
      final due = _events.where((e) => e.$1 <= now).toList();
      _events.removeWhere((e) => e.$1 <= now);
      for (final e in due) {
        e.$2();
      }
    }
    _flying.removeWhere((f) => f.isDone(now));
    _frame.value = now;
    final animating = _anim != null && !_anim!.isDone(now);
    if (!animating && _flying.isEmpty && _events.isEmpty) _ticker.stop();
  }

  @override
  Widget build(BuildContext context) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    final anim = identical(_anim?.state, widget.state) ? _anim : null;
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _onPointerDown,
      child: RepaintBoundary(
        child: CustomPaint(
          size: widget.geometry.size,
          painter: BoardPainter(
            state: widget.state,
            theme: widget.theme,
            geometry: widget.geometry,
            devicePixelRatio: dpr,
            animation: anim,
            flying: _flying,
            frame: _frame,
            symbols: widget.symbols,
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
    this.animation,
    this.flying = const [],
    this.symbols = false,
    ValueNotifier<double>? frame,
  }) : _frame = frame,
       super(repaint: frame);

  final GameState state;
  final GameTheme theme;
  final BoardGeometry geometry;
  final double devicePixelRatio;
  final TurnAnimation? animation;
  final List<FlyingTile> flying;
  final bool symbols;
  final ValueNotifier<double>? _frame;

  static const previewAlpha = 0.4;

  @override
  void paint(Canvas canvas, Size size) {
    final g = geometry;
    final now = _frame?.value ?? 0;
    final anim = animation;
    final paint = Paint()..isAntiAlias = false;

    // Board background (grid plus preview strip).
    paint.color = theme.boardBackground;
    canvas.drawRect(g.gridRect, paint);
    canvas.drawRect(Rect.fromLTWH(0, g.previewTop, g.gridWidth, g.tile), paint);

    final shadowOffset = TileShadow.offset(g.tile, devicePixelRatio);

    // Next preview row: fades in as the previous one rises into the board.
    if (state.upcomingRows.isNotEmpty) {
      final alpha = previewAlpha * (anim == null ? 1 : anim.riseProgress(now));
      final row = state.nextRow;
      TileShadow.drawFlat(
        canvas,
        Offset.zero & size,
        theme.tileShadow,
        shadowOffset,
        [for (var c = 0; c < row.length; c++) (g.previewRect(c), alpha)],
      );
      for (var c = 0; c < row.length; c++) {
        paint.color = theme.tileColors[row[c]].withValues(alpha: alpha);
        canvas.drawRect(g.previewRect(c), paint);
        _symbol(canvas, g.previewRect(c), row[c], opacity: alpha);
      }
    }

    // Tiles. An overflowing tile at game over pokes into the headroom band;
    // anything above the canvas is clipped. Shadows may spill past the
    // right and bottom edges.
    canvas.save();
    canvas.clipRect(
      Rect.fromLTRB(
        -shadowOffset.dx,
        0,
        size.width + shadowOffset.dx,
        size.height + shadowOffset.dy,
      ),
    );
    final frames = anim?.tiles(now, g, previewAlpha).toList();
    TileShadow.drawFlat(
      canvas,
      Offset.zero & size,
      theme.tileShadow,
      shadowOffset,
      frames == null
          ? [
              for (final (cell, _) in state.board.tiles)
                (g.cellRect(cell.col, cell.row), 1.0),
            ]
          : [for (final f in frames) (f.rect, f.alpha)],
    );
    if (frames == null) {
      for (final (cell, tile) in state.board.tiles) {
        paint.color = theme.tileColors[tile.colorIndex];
        canvas.drawRect(g.cellRect(cell.col, cell.row), paint);
        _symbol(canvas, g.cellRect(cell.col, cell.row), tile.colorIndex);
      }
    } else {
      for (final f in frames) {
        paint.color = theme.tileColors[f.colorIndex].withValues(alpha: f.alpha);
        canvas.drawRect(f.rect, paint);
        _symbol(canvas, f.rect, f.colorIndex, opacity: f.alpha);
      }
    }
    canvas.restore();

    _drawDangerLine(canvas, g);

    // Popped tiles tumble over everything, unclipped, until off screen.
    if (flying.isNotEmpty) {
      paint.isAntiAlias = true; // rotated edges
      final shadow = Paint()
        ..isAntiAlias = true
        ..color = theme.tileShadow;
      for (final f in flying) {
        paint.color = theme.tileColors[f.colorIndex];
        f.paint(
          canvas,
          now,
          g.tile,
          paint,
          decorate: symbols ? (r) => _symbol(canvas, r, f.colorIndex) : null,
          shadow: shadow,
          shadowOffset: shadowOffset,
        );
      }
    }
  }

  void _symbol(Canvas canvas, Rect rect, int color, {double opacity = 1}) {
    if (!symbols) return;
    TileSymbols.draw(
      canvas,
      rect,
      color,
      theme.tileColors[color],
      opacity: opacity,
    );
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
      !identical(old.animation, animation) ||
      old.theme != theme ||
      old.geometry.tile != geometry.tile ||
      old.devicePixelRatio != devicePixelRatio ||
      old.symbols != symbols;
}
