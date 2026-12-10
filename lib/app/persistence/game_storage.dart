import 'dart:async';
import 'dart:io';

import '../../engine/engine.dart';
import 'json_file.dart';
import 'stats.dart';

/// On-device storage for stats and the game in progress. Nothing leaves
/// the phone.
class GameStorage {
  GameStorage(Directory dir)
    : _stats = VersionedJsonFile(File('${dir.path}/stats.json'), version: 1),
      _game = VersionedJsonFile(
        File('${dir.path}/current_game.json'),
        version: 1,
      );

  final VersionedJsonFile _stats;
  final VersionedJsonFile _game;

  /// Writes run one at a time, in order; a newer pending save of the game
  /// replaces an older one that hasn't started.
  Future<void> _queue = Future.value();
  GameState? _pendingGame;

  Future<Stats> loadStats() async {
    final json = await _stats.read();
    return json == null ? const Stats() : Stats.fromJson(json);
  }

  Future<void> saveStats(Stats stats) =>
      _enqueue(() => _stats.write(stats.toJson()));

  Future<void> resetStats() => _enqueue(_stats.delete);

  /// The saved game, if a live one exists and is readable.
  Future<GameState?> loadGame() async {
    final json = await _game.read();
    if (json == null) return null;
    try {
      final state = GameState.fromJson(
        (json['state'] as Map).cast<String, Object?>(),
      );
      return state.isOver ? null : state;
    } catch (_) {
      return null;
    }
  }

  /// Saves [state] (coalescing rapid saves) or, for a finished game,
  /// deletes the save.
  Future<void> saveGame(GameState state) {
    if (state.isOver) {
      _pendingGame = null;
      return _enqueue(_game.delete);
    }
    final alreadyQueued = _pendingGame != null;
    _pendingGame = state;
    if (alreadyQueued) return _queue;
    return _enqueue(() async {
      final s = _pendingGame;
      _pendingGame = null;
      if (s != null) await _game.write({'state': s.toJson()});
    });
  }

  Future<void> deleteGame() {
    _pendingGame = null;
    return _enqueue(_game.delete);
  }

  /// Completes when every queued write has finished.
  Future<void> flush() => _queue;

  Future<void> _enqueue(Future<void> Function() op) {
    return _queue = _queue.then((_) => op()).catchError((Object e) {
      // A failed write must not block later ones; the next save retries.
    });
  }
}
