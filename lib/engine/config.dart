/// Every tunable number in the rules lives here, not in game logic.
class GameConfig {
  const GameConfig({
    this.width = 4,
    this.height = 20,
    this.startRows = 6,
    this.previewDepth = 1,
    this.startColors = 4,
    this.colorUnlockTurns = const [40, 100, 180],
  })  : assert(width > 0),
        assert(startRows <= height),
        assert(previewDepth >= 1);

  final int width;
  final int height;

  /// Rows already on the board when a game starts.
  final int startRows;

  /// How many upcoming rows the engine keeps queued (and the UI may show).
  final int previewDepth;

  final int startColors;

  /// Turn numbers at which one more colour unlocks, in ascending order.
  final List<int> colorUnlockTurns;

  int get maxColors => startColors + colorUnlockTurns.length;
}
