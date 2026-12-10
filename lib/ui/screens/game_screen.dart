import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/game_feedback.dart';
import '../board/board_geometry.dart';
import '../board/board_view.dart';
import '../themes/game_theme.dart';
import 'debug_sheet.dart';
import 'game_over_overlay.dart';
import 'score_counter.dart';

/// Board on the left filling the height; a narrow right column holds the
/// score (set vertically), turn count, controls, and space reserved for
/// future power-up buttons.
class GameScreen extends StatelessWidget {
  const GameScreen({
    super.key,
    required this.controller,
    this.theme = GameTheme.plain,
    this.feedback = const SilentFeedback(),
  });

  final GameController controller;
  final GameTheme theme;
  final GameFeedback feedback;

  static const _panelWidth = 64.0;
  static const _panelGap = 16.0;

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: theme.brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: ColoredBox(
        color: theme.background,
        child: SafeArea(
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              final state = controller.state;
              final config = controller.engine.config;
              return Stack(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
                    child: LayoutBuilder(
                      builder: (context, constraints) {
                        final geometry = BoardGeometry.fit(
                          Size(
                            constraints.maxWidth - _panelWidth - _panelGap,
                            constraints.maxHeight,
                          ),
                          columns: config.width,
                          rows: config.height,
                          devicePixelRatio: MediaQuery.devicePixelRatioOf(
                            context,
                          ),
                        );
                        // Board and side panel centred as one group; the panel
                        // matches the board's height.
                        return Center(
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              BoardView(
                                state: state,
                                geometry: geometry,
                                theme: theme,
                                onTurn: controller.tap,
                                feedback: feedback,
                              ),
                              const SizedBox(width: _panelGap),
                              SizedBox(
                                width: _panelWidth,
                                height: geometry.size.height,
                                child: _SidePanel(
                                  controller: controller,
                                  theme: theme,
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                  if (state.isOver)
                    GameOverOverlay(
                      key: ValueKey(state.seed),
                      score: state.score,
                      turns: state.turn,
                      isNewBest: controller.lastGameWasBest,
                      theme: theme,
                      onPlayAgain: () => controller.newGame(),
                    ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SidePanel extends StatelessWidget {
  const _SidePanel({required this.controller, required this.theme});

  final GameController controller;
  final GameTheme theme;

  @override
  Widget build(BuildContext context) {
    final state = controller.state;
    const tabular = [FontFeature.tabularFigures()];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Score set vertically, reading top to bottom, in a monospaced face
        // whose digits stay legible on their side.
        ScoreCounter(
          score: state.score,
          style: TextStyle(
            color: theme.text,
            fontFamily: 'JetBrainsMono',
            fontSize: 44,
            fontWeight: FontWeight.w800,
            height: 1,
            fontFeatures: tabular,
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'TURN',
          style: TextStyle(
            color: theme.textMuted,
            fontSize: 11,
            fontWeight: FontWeight.w600,
            letterSpacing: 1.2,
          ),
        ),
        Text(
          '${state.turn}',
          key: const Key('turn'),
          style: TextStyle(
            color: theme.text,
            fontFamily: 'JetBrainsMono',
            fontSize: 18,
            fontWeight: FontWeight.w800,
            fontFeatures: tabular,
          ),
        ),
        // Reserved for power-up buttons (not in v1).
        const Spacer(),
        if (!kReleaseMode) // debug and profile builds
          IconButton(
            tooltip: 'Debug',
            icon: Icon(Icons.bug_report_outlined, color: theme.textMuted),
            onPressed: () => showDebugSheet(context, controller),
          ),
        IconButton(
          tooltip: 'Restart',
          icon: Icon(Icons.refresh, color: theme.textMuted),
          onPressed: () => controller.newGame(),
        ),
      ],
    );
  }
}
