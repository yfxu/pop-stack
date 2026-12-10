import 'dart:math';

import 'package:flutter/foundation.dart';

import '../engine/engine.dart';

/// Holds the current game and forwards input to the engine. The UI listens
/// to it; nothing else changes game state.
class GameController extends ChangeNotifier {
  GameController({this.engine = const GameEngine(), int? seed})
    : _state = engine.newGame(seed: seed ?? randomSeed());

  final GameEngine engine;

  GameState _state;
  TurnResult? _lastResult;
  int _bestScore = 0;
  bool _lastGameWasBest = false;

  GameState get state => _state;

  /// What the last accepted turn did (for animation from milestone 3).
  TurnResult? get lastResult => _lastResult;

  /// Best score this session (persisted stats arrive in milestone 4).
  int get bestScore => _bestScore;

  /// True when the finished game set a new best.
  bool get lastGameWasBest => _lastGameWasBest;

  static int randomSeed() => Random().nextInt(1 << 32);

  /// Plays a turn. Returns the new state and what happened, or null if the
  /// tap was ignored (empty cell, game over), without notifying listeners.
  (GameState, TurnResult)? tap(Cell cell) {
    final (next, result) = engine.apply(_state, TapTile(cell));
    if (!result.accepted) return null;
    _state = next;
    _lastResult = result;
    if (next.isOver) {
      _lastGameWasBest = next.score > _bestScore;
      if (_lastGameWasBest) _bestScore = next.score;
    }
    notifyListeners();
    return (next, result);
  }

  void newGame({int? seed}) {
    _state = engine.newGame(seed: seed ?? randomSeed());
    _lastResult = null;
    _lastGameWasBest = false;
    notifyListeners();
  }

  /// Debug tools only: swap in a hand-built state.
  void debugReplaceState(GameState state) {
    assert(kDebugMode || kProfileMode);
    _state = state;
    _lastResult = null;
    notifyListeners();
  }
}
