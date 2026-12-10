import 'package:material_ui/material_ui.dart';

import '../themes/game_theme.dart';
import '../widgets/flat_button.dart';

/// Pause menu over the board. There is no timer, so pausing only hides the
/// board behind the menu; the game waits as it always does.
class PauseOverlay extends StatelessWidget {
  const PauseOverlay({
    super.key,
    required this.theme,
    required this.onResume,
    required this.onRestart,
    required this.onHome,
  });

  final GameTheme theme;
  final VoidCallback onResume;
  final VoidCallback onRestart;
  final VoidCallback onHome;

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: ColoredBox(
        color: theme.background.withValues(alpha: 0.9),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'PAUSED',
                style: TextStyle(
                  fontFamily: 'JetBrainsMono',
                  color: theme.text,
                  fontSize: 32,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 4,
                ),
              ),
              const SizedBox(height: 36),
              FlatButton(
                key: const Key('resume'),
                label: 'RESUME',
                primary: true,
                theme: theme,
                onPressed: onResume,
              ),
              const SizedBox(height: 12),
              FlatButton(
                key: const Key('restart'),
                label: 'RESTART',
                theme: theme,
                onPressed: onRestart,
              ),
              const SizedBox(height: 12),
              FlatButton(
                key: const Key('home'),
                label: 'HOME',
                theme: theme,
                onPressed: onHome,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
