/// Island Pop game engine: pure Dart, no Flutter imports, fully
/// deterministic for a given seed.
library;

import 'actions.dart';
import 'board.dart';
import 'config.dart';
import 'game_state.dart';
import 'modifiers.dart';
import 'pipeline.dart';
import 'progression.dart';
import 'rng.dart';
import 'row_generator.dart';
import 'scoring.dart';
import 'turn_result.dart';

export 'actions.dart';
export 'board.dart';
export 'config.dart';
export 'game_state.dart';
export 'island.dart' show WaveCell, findIsland;
export 'modifiers.dart';
export 'pipeline.dart' show TurnContext, TurnPhase, defaultPhases;
export 'progression.dart';
export 'replay.dart';
export 'rng.dart';
export 'scoring.dart';
export 'turn_result.dart';

/// The only thing that changes game state.
class GameEngine {
  const GameEngine({
    this.config = const GameConfig(),
    this.scoring = const OnePointPerTile(),
    this.phases = defaultPhases,
  });

  final GameConfig config;
  final ScoringRule scoring;
  final List<TurnPhase> phases;

  GameState newGame({required int seed, List<Modifier> modifiers = const []}) {
    final rng = Rng(seed);
    final active = activeColorsForTurn(config, 0);
    List<int> row() => generateRow(
          rng: rng,
          width: config.width,
          activeColors: active,
          turn: 0,
          modifiers: modifiers,
        );

    var nextId = 0;
    final columns = List.generate(config.width, (_) => <Tile>[]);
    for (var r = 0; r < config.startRows; r++) {
      final colors = row();
      for (var c = 0; c < config.width; c++) {
        columns[c].add(Tile(nextId++, colors[c]));
      }
    }
    final upcoming = [for (var i = 0; i < config.previewDepth; i++) row()];

    return GameState(
      seed: seed,
      board: Board(columns),
      upcomingRows: upcoming,
      score: 0,
      turn: 0,
      activeColors: active,
      rngState: rng.state,
      nextTileId: nextId,
      isOver: false,
      modifiers: modifiers,
    );
  }

  /// Apply one action. Ignored actions (an empty cell, a finished game)
  /// return [state] unchanged with [TurnResult.ignored].
  (GameState, TurnResult) apply(GameState state, GameAction action) {
    final ctx = TurnContext(
      before: state,
      action: action,
      config: config,
      scoring: scoring,
    );
    for (final phase in phases) {
      phase(ctx);
      if (ctx.halted) return (state, TurnResult.ignored);
    }
    return (ctx.toState(), ctx.toResult());
  }
}
