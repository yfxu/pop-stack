import 'dart:math';

import 'package:clock/clock.dart';
import 'package:flutter/foundation.dart';

import '../engine/engine.dart';
import 'persistence/game_storage.dart';
import 'persistence/stats.dart';

/// Holds the current game and lifetime stats, forwards input to the engine,
/// and saves in the background. Nothing else changes game state.
class GameController extends ChangeNotifier {
  GameController({
    this.engine = const GameEngine(),
    int? seed,
    GameState? resume,
    Stats stats = const Stats(),
    this.storage,
  }) : _state = resume ?? engine.newGame(seed: seed ?? randomSeed()),
       // ignore: prefer_initializing_formals
       _stats = stats;

  final GameEngine engine;

  /// Null in tests that don't need saving.
  final GameStorage? storage;

  GameState _state;
  TurnResult? _lastResult;
  Stats _stats;
  bool _lastGameWasBest = false;

  GameState get state => _state;

  /// What the last accepted turn did.
  TurnResult? get lastResult => _lastResult;

  Stats get stats => _stats;
  int get bestScore => _stats.highScore;

  /// True when the finished game set a new best.
  bool get lastGameWasBest => _lastGameWasBest;

  /// A game worth resuming: started and not over.
  bool get hasGameInProgress => !_state.isOver && _state.turn > 0;

  static int randomSeed() => Random().nextInt(1 << 32);

  /// Plays a turn. Returns the new state and what happened, or null if the
  /// tap was ignored (empty cell, game over), without notifying listeners.
  (GameState, TurnResult)? tap(Cell cell) {
    final (next, result) = engine.apply(_state, TapTile(cell));
    if (!result.accepted) return null;
    _state = next;
    _lastResult = result;
    if (next.isOver) {
      _lastGameWasBest = next.score > _stats.highScore;
      _stats = _stats.record(next, clock.now());
      storage?.saveStats(_stats);
    }
    storage?.saveGame(next); // a finished game deletes the save
    notifyListeners();
    return (next, result);
  }

  void newGame({int? seed}) {
    _state = engine.newGame(seed: seed ?? randomSeed());
    _lastResult = null;
    _lastGameWasBest = false;
    storage?.deleteGame();
    notifyListeners();
  }

  void resetStats() {
    _stats = const Stats();
    storage?.resetStats();
    notifyListeners();
  }

  /// Saves the game now and waits for the write (when the app is
  /// backgrounded).
  Future<void> saveNow() async {
    final s = storage;
    if (s == null) return;
    if (_state.turn > 0) s.saveGame(_state);
    await s.flush();
  }

  /// Debug tools only: swap in a hand-built state.
  void debugReplaceState(GameState state) {
    assert(kDebugMode || kProfileMode);
    _state = state;
    _lastResult = null;
    notifyListeners();
  }
}
