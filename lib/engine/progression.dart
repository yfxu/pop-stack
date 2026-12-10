import 'config.dart';

/// Number of colours active after [turn] turns have been survived.
int activeColorsForTurn(GameConfig config, int turn) {
  var n = config.startColors;
  for (final t in config.colorUnlockTurns) {
    if (turn >= t) n++;
  }
  return n;
}
