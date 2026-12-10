import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../themes/game_theme.dart';

/// Shown over the board when a game ends. "Play again" is briefly inert so
/// a player tapping fast when the board overflows doesn't skip the result.
class GameOverOverlay extends StatefulWidget {
  const GameOverOverlay({
    super.key,
    required this.score,
    required this.turns,
    required this.isNewBest,
    required this.theme,
    required this.onPlayAgain,
  });

  static const inputDelay = Duration(milliseconds: 600);

  final int score;
  final int turns;
  final bool isNewBest;
  final GameTheme theme;
  final VoidCallback onPlayAgain;

  @override
  State<GameOverOverlay> createState() => _GameOverOverlayState();
}

class _GameOverOverlayState extends State<GameOverOverlay> {
  bool _armed = false;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(GameOverOverlay.inputDelay, () {
      if (mounted) setState(() => _armed = true);
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.theme;
    return Positioned.fill(
      child: ColoredBox(
        color: t.background.withValues(alpha: 0.82),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'GAME OVER',
                style: TextStyle(
                  color: t.textMuted,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                '${widget.score}',
                key: const Key('finalScore'),
                style: TextStyle(
                  color: t.text,
                  fontSize: 72,
                  fontWeight: FontWeight.w800,
                  height: 1,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                '${widget.turns} turns survived',
                style: TextStyle(color: t.textMuted, fontSize: 16),
              ),
              if (widget.isNewBest) ...[
                const SizedBox(height: 16),
                DecoratedBox(
                  decoration: BoxDecoration(color: t.tileColors[1]),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                    child: Text(
                      'NEW BEST!',
                      style: TextStyle(
                        color: Color(0xFF17191D),
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                      ),
                    ),
                  ),
                ),
              ],
              const SizedBox(height: 32),
              FilledButton(
                key: const Key('playAgain'),
                style: FilledButton.styleFrom(
                  backgroundColor: t.text,
                  foregroundColor: t.background,
                  shape: const RoundedRectangleBorder(),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 32,
                    vertical: 16,
                  ),
                ),
                onPressed: _armed ? widget.onPlayAgain : null,
                child: const Text(
                  'Play again',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
