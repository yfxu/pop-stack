import 'actions.dart';
import 'board.dart';
import 'config.dart';
import 'game_state.dart';
import 'island.dart';
import 'modifiers.dart';
import 'progression.dart';
import 'rng.dart';
import 'row_generator.dart';
import 'scoring.dart';
import 'turn_result.dart';

/// The working draft of one turn. Phases read and update it in order; the
/// engine then freezes it into a new [GameState] and a [TurnResult].
class TurnContext {
  TurnContext({
    required this.before,
    required this.action,
    required this.config,
    required this.scoring,
  })  : columns = before.board.mutableCopy(),
        upcoming = [...before.upcomingRows],
        rng = Rng.fromState(before.rngState),
        nextTileId = before.nextTileId,
        score = before.score,
        turn = before.turn,
        activeColors = before.activeColors,
        modifiers = [...before.modifiers];

  final GameState before;
  final GameAction action;
  final GameConfig config;
  final ScoringRule scoring;

  // Draft game state.
  List<List<Tile>> columns;
  List<List<int>> upcoming;
  final Rng rng;
  int nextTileId;
  int score;
  int turn;
  int activeColors;
  List<Modifier> modifiers;
  bool isOver = false;

  // What happened, for the TurnResult.
  /// Set by a phase when the action does nothing; the turn is discarded.
  bool halted = false;
  List<WaveCell> selection = const [];
  List<PoppedTile> popped = const [];
  int points = 0;
  List<TileMove> falls = const [];
  List<Tile>? pushedRow;
  int? unlockedColors;

  GameState toState() => GameState(
        seed: before.seed,
        board: Board(columns),
        upcomingRows: upcoming,
        score: score,
        turn: turn,
        activeColors: activeColors,
        rngState: rng.state,
        nextTileId: nextTileId,
        isOver: isOver,
        modifiers: modifiers,
        tilesPopped: before.tilesPopped + popped.length,
        biggestIsland: popped.length > before.biggestIsland
            ? popped.length
            : before.biggestIsland,
      );

  TurnResult toResult() => TurnResult(
        popped: List.unmodifiable(popped),
        falls: List.unmodifiable(falls),
        pushedRow: pushedRow == null ? null : List.unmodifiable(pushedRow!),
        points: points,
        unlockedColors: unlockedColors,
        gameOver: isOver,
      );
}

/// One named step of a turn.
typedef TurnPhase = void Function(TurnContext ctx);

/// The v1 turn, in order. Each phase is independent, so power-ups can
/// insert or replace phases without rewriting the others.
const List<TurnPhase> defaultPhases = [
  selectCellsPhase,
  popPhase,
  scorePhase,
  gravityPhase,
  pushRowPhase,
  overflowPhase,
  progressionPhase,
  modifierTurnEndPhase,
];

/// Decide which cells the action pops.
void selectCellsPhase(TurnContext ctx) {
  if (ctx.before.isOver) {
    ctx.halted = true;
    return;
  }
  var selection = switch (ctx.action) {
    TapTile(:final cell) => findIsland(ctx.before.board, cell),
  };
  for (final m in ctx.modifiers) {
    selection = m.selectCells(ctx, selection);
  }
  if (selection.isEmpty) ctx.halted = true;
  ctx.selection = selection;
}

/// Turn the selected cells into popped tiles, in wave order.
void popPhase(TurnContext ctx) {
  final board = ctx.before.board;
  final seen = <Cell>{};
  final popped = <PoppedTile>[];
  for (final wc in ctx.selection) {
    final tile = board.tileAt(wc.cell);
    if (tile == null || !seen.add(wc.cell)) continue;
    popped.add(PoppedTile(tile, wc.cell, wc.step));
  }
  popped.sort((a, b) => a.step.compareTo(b.step)); // stable in Dart
  if (popped.isEmpty) ctx.halted = true;
  ctx.popped = popped;
}

void scorePhase(TurnContext ctx) {
  var points = ctx.scoring.pointsFor(ctx.popped, ctx.before);
  for (final m in ctx.modifiers) {
    points = m.scorePoints(ctx, points);
  }
  ctx.points = points;
  ctx.score += points;
}

/// Remove popped tiles; the tiles above close the gaps.
void gravityPhase(TurnContext ctx) {
  final poppedIds = {for (final p in ctx.popped) p.tile.id};
  final falls = <TileMove>[];
  for (var c = 0; c < ctx.columns.length; c++) {
    final kept = <Tile>[];
    final column = ctx.columns[c];
    for (var r = 0; r < column.length; r++) {
      final tile = column[r];
      if (poppedIds.contains(tile.id)) continue;
      if (kept.length != r) falls.add(TileMove(tile.id, c, r, kept.length));
      kept.add(tile);
    }
    ctx.columns[c] = kept;
  }
  ctx.falls = falls;
}

/// Push the previewed row in at the bottom, lifting every column by one.
void pushRowPhase(TurnContext ctx) {
  if (ctx.upcoming.isEmpty) return;
  for (final m in ctx.modifiers) {
    if (!m.shouldPushRow(ctx)) return;
  }
  final colors = ctx.upcoming.removeAt(0);
  final row = [for (final color in colors) Tile(ctx.nextTileId++, color)];
  for (var c = 0; c < ctx.columns.length; c++) {
    ctx.columns[c].insert(0, row[c]);
  }
  ctx.pushedRow = row;
}

void overflowPhase(TurnContext ctx) {
  ctx.isOver = ctx.columns.any((c) => c.length > ctx.config.height);
}

/// Count the turn, unlock colours, and refill the preview queue.
void progressionPhase(TurnContext ctx) {
  if (ctx.isOver) return;
  ctx.turn++;
  final active = activeColorsForTurn(ctx.config, ctx.turn);
  if (active > ctx.activeColors) ctx.unlockedColors = active;
  ctx.activeColors = active;
  while (ctx.upcoming.length < ctx.config.previewDepth) {
    ctx.upcoming.add(generateRow(
      rng: ctx.rng,
      width: ctx.config.width,
      activeColors: ctx.activeColors,
      turn: ctx.turn,
      modifiers: ctx.modifiers,
    ));
  }
}

/// Let modifiers count down and expire.
void modifierTurnEndPhase(TurnContext ctx) {
  if (ctx.isOver || ctx.modifiers.isEmpty) return;
  ctx.modifiers = [
    for (final m in ctx.modifiers)
      ?m.onTurnEnd(ctx),
  ];
}
