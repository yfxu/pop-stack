import 'game_state.dart';
import 'turn_result.dart';

/// How many points a clear is worth. Swap the rule to add combos or
/// multipliers without touching the turn pipeline.
abstract class ScoringRule {
  const ScoringRule();

  int pointsFor(List<PoppedTile> popped, GameState before);
}

/// v1 rule: one point per tile popped.
class OnePointPerTile extends ScoringRule {
  const OnePointPerTile();

  @override
  int pointsFor(List<PoppedTile> popped, GameState before) => popped.length;
}
