import 'dart:math';

import '../../engine/engine.dart';

/// One finished game in the top-10 list.
class ScoreEntry {
  const ScoreEntry({
    required this.score,
    required this.turns,
    required this.date,
  });

  final int score;
  final int turns;
  final DateTime date;

  Map<String, Object?> toJson() => {
    'score': score,
    'turns': turns,
    'date': date.toIso8601String(),
  };

  factory ScoreEntry.fromJson(Map<String, Object?> j) => ScoreEntry(
    score: j['score'] as int,
    turns: j['turns'] as int,
    date: DateTime.parse(j['date'] as String),
  );
}

/// Lifetime stats, updated once when each game ends.
class Stats {
  const Stats({
    this.gamesPlayed = 0,
    this.highScore = 0,
    this.topScores = const [],
    this.mostTurns = 0,
    this.totalTilesPopped = 0,
    this.totalTurns = 0,
    this.totalScore = 0,
    this.biggestIsland = 0,
    this.lastPlayed,
  });

  static const topCount = 10;

  final int gamesPlayed;
  final int highScore;

  /// Best first.
  final List<ScoreEntry> topScores;
  final int mostTurns;
  final int totalTilesPopped;
  final int totalTurns;
  final int totalScore;
  final int biggestIsland;
  final DateTime? lastPlayed;

  double get averageScore => gamesPlayed == 0 ? 0 : totalScore / gamesPlayed;

  /// Folds in a finished game.
  Stats record(GameState game, DateTime when) {
    final entry = ScoreEntry(score: game.score, turns: game.turn, date: when);
    final top = [...topScores, entry]
      // Higher score first; on a tie, the earlier game keeps its place.
      ..sort((a, b) => b.score.compareTo(a.score));
    return Stats(
      gamesPlayed: gamesPlayed + 1,
      highScore: max(highScore, game.score),
      topScores: top.take(topCount).toList(),
      mostTurns: max(mostTurns, game.turn),
      totalTilesPopped: totalTilesPopped + game.tilesPopped,
      totalTurns: totalTurns + game.turn,
      totalScore: totalScore + game.score,
      biggestIsland: max(biggestIsland, game.biggestIsland),
      lastPlayed: when,
    );
  }

  Map<String, Object?> toJson() => {
    'gamesPlayed': gamesPlayed,
    'highScore': highScore,
    'topScores': [for (final e in topScores) e.toJson()],
    'mostTurns': mostTurns,
    'totalTilesPopped': totalTilesPopped,
    'totalTurns': totalTurns,
    'totalScore': totalScore,
    'biggestIsland': biggestIsland,
    'lastPlayed': lastPlayed?.toIso8601String(),
  };

  factory Stats.fromJson(Map<String, Object?> j) => Stats(
    gamesPlayed: j['gamesPlayed'] as int? ?? 0,
    highScore: j['highScore'] as int? ?? 0,
    topScores: [
      for (final e in (j['topScores'] as List? ?? const []).cast<Map>())
        ScoreEntry.fromJson(e.cast<String, Object?>()),
    ],
    mostTurns: j['mostTurns'] as int? ?? 0,
    totalTilesPopped: j['totalTilesPopped'] as int? ?? 0,
    totalTurns: j['totalTurns'] as int? ?? 0,
    totalScore: j['totalScore'] as int? ?? 0,
    biggestIsland: j['biggestIsland'] as int? ?? 0,
    lastPlayed: j['lastPlayed'] == null
        ? null
        : DateTime.parse(j['lastPlayed'] as String),
  );
}
