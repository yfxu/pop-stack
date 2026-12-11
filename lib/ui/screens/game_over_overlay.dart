import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../themes/game_theme.dart';
import '../widgets/flat_button.dart';

/// Shown over the board when a game ends. It waits for the final turn's
/// animation so the overflow is seen, then fades in. "Play again" stays
/// inert a little longer so a player tapping fast doesn't skip the result.
class GameOverOverlay extends StatefulWidget {
  const GameOverOverlay({
    super.key,
    required this.score,
    required this.turns,
    required this.isNewBest,
    required this.theme,
    required this.onPlayAgain,
    required this.onHome,
  });

  static const appearDelay = Duration(milliseconds: 450);
  static const fadeIn = Duration(milliseconds: 180);

  /// From the end of the game until Play again responds.
  static const inputDelay = Duration(milliseconds: 1000);

  final int score;
  final int turns;
  final bool isNewBest;
  final GameTheme theme;
  final VoidCallback onPlayAgain;
  final VoidCallback onHome;

  @override
  State<GameOverOverlay> createState() => _GameOverOverlayState();
}

class _GameOverOverlayState extends State<GameOverOverlay> {
  bool _visible = false;
  bool _armed = false;
  late final List<Timer> _timers = [
    Timer(GameOverOverlay.appearDelay, () {
      if (mounted) setState(() => _visible = true);
    }),
    Timer(GameOverOverlay.inputDelay, () {
      if (mounted) setState(() => _armed = true);
    }),
  ];

  @override
  void initState() {
    super.initState();
    _timers; // start them
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = widget.theme;
    return Positioned.fill(
      child: IgnorePointer(
        ignoring: !_visible,
        child: AnimatedOpacity(
          opacity: _visible ? 1 : 0,
          duration: GameOverOverlay.fadeIn,
          child: _content(t),
        ),
      ),
    );
  }

  Widget _content(GameTheme t) {
    return ColoredBox(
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
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  child: Text(
                    'NEW BEST!',
                    style: TextStyle(
                      color: t.tileColors[1].computeLuminance() > 0.35
                          ? const Color(0xFF000000)
                          : const Color(0xFFFFFFFF),
                      fontWeight: FontWeight.w800,
                      letterSpacing: 1,
                    ),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 32),
            FlatButton(
              key: const Key('playAgain'),
              label: 'PLAY AGAIN',
              primary: true,
              theme: t,
              onPressed: _armed ? widget.onPlayAgain : null,
            ),
            const SizedBox(height: 12),
            FlatButton(
              key: const Key('gameOverHome'),
              label: 'HOME',
              theme: t,
              onPressed: _armed ? widget.onHome : null,
            ),
          ],
        ),
      ),
    );
  }
}
