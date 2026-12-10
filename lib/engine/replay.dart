import 'engine.dart';

/// A seed plus the actions taken: enough to reproduce any game exactly,
/// for tests and bug reports.
class Replay {
  const Replay({required this.seed, required this.actions});

  final int seed;
  final List<GameAction> actions;

  Map<String, Object?> toJson() => {
        'seed': seed,
        'actions': [for (final a in actions) a.toJson()],
      };

  factory Replay.fromJson(Map<String, Object?> json) => Replay(
        seed: json['seed'] as int,
        actions: [
          for (final a in (json['actions'] as List).cast<Map>())
            GameAction.fromJson(a.cast<String, Object?>()),
        ],
      );

  GameState run(GameEngine engine) {
    var state = engine.newGame(seed: seed);
    for (final a in actions) {
      (state, _) = engine.apply(state, a);
    }
    return state;
  }
}
