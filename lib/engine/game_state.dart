import 'board.dart';
import 'modifiers.dart';

/// The complete, immutable state of one game. Everything needed to resume
/// it exactly, RNG included, is here.
class GameState {
  GameState({
    required this.seed,
    required this.board,
    required List<List<int>> upcomingRows,
    required this.score,
    required this.turn,
    required this.activeColors,
    required this.rngState,
    required this.nextTileId,
    required this.isOver,
    List<Modifier> modifiers = const [],
    this.tilesPopped = 0,
    this.biggestIsland = 0,
  }) : upcomingRows = List.unmodifiable([
         for (final r in upcomingRows) List<int>.unmodifiable(r),
       ]),
       modifiers = List.unmodifiable(modifiers);

  /// The seed this game started from (for replays and bug reports).
  final int seed;
  final Board board;

  /// Preview queue of colour indices; the front row is pushed next.
  final List<List<int>> upcomingRows;

  final int score;

  /// Turns survived so far.
  final int turn;
  final int activeColors;
  final int rngState;
  final int nextTileId;
  final bool isOver;
  final List<Modifier> modifiers;

  /// Per-game stats, folded into lifetime stats when the game ends.
  final int tilesPopped;
  final int biggestIsland;

  List<int> get nextRow => upcomingRows.first;

  /// For tools and tests (debug menu, fixtures). Game logic never calls it:
  /// only `GameEngine.apply` advances a game.
  GameState copyWith({
    Board? board,
    List<List<int>>? upcomingRows,
    int? score,
    int? turn,
    int? activeColors,
    int? rngState,
    int? nextTileId,
    bool? isOver,
    List<Modifier>? modifiers,
  }) => GameState(
    seed: seed,
    board: board ?? this.board,
    upcomingRows: upcomingRows ?? this.upcomingRows,
    score: score ?? this.score,
    turn: turn ?? this.turn,
    activeColors: activeColors ?? this.activeColors,
    rngState: rngState ?? this.rngState,
    nextTileId: nextTileId ?? this.nextTileId,
    isOver: isOver ?? this.isOver,
    modifiers: modifiers ?? this.modifiers,
    tilesPopped: tilesPopped,
    biggestIsland: biggestIsland,
  );

  Map<String, Object?> toJson([
    ModifierRegistry registry = const ModifierRegistry(),
  ]) => {
    'seed': seed,
    'columns': [
      for (final c in board.columns)
        [
          for (final t in c) [t.id, t.colorIndex],
        ],
    ],
    'upcomingRows': upcomingRows,
    'score': score,
    'turn': turn,
    'activeColors': activeColors,
    'rngState': rngState,
    'nextTileId': nextTileId,
    'isOver': isOver,
    'modifiers': [for (final m in modifiers) registry.encode(m)],
    'tilesPopped': tilesPopped,
    'biggestIsland': biggestIsland,
  };

  factory GameState.fromJson(
    Map<String, Object?> json, [
    ModifierRegistry registry = const ModifierRegistry(),
  ]) {
    List<T> list<T>(Object? v) => (v as List).cast<T>();
    return GameState(
      seed: json['seed'] as int,
      board: Board([
        for (final c in list<List>(json['columns']))
          [for (final t in c.cast<List>()) Tile(t[0] as int, t[1] as int)],
      ]),
      upcomingRows: [
        for (final r in list<List>(json['upcomingRows'])) r.cast<int>(),
      ],
      score: json['score'] as int,
      turn: json['turn'] as int,
      activeColors: json['activeColors'] as int,
      rngState: json['rngState'] as int,
      nextTileId: json['nextTileId'] as int,
      isOver: json['isOver'] as bool,
      modifiers: [
        for (final m in list<Map>(json['modifiers'] ?? const []))
          registry.decode(m.cast<String, Object?>()),
      ],
      tilesPopped: json['tilesPopped'] as int? ?? 0,
      biggestIsland: json['biggestIsland'] as int? ?? 0,
    );
  }
}
