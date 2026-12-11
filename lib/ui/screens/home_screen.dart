import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/game_controller.dart';
import '../../app/game_feedback.dart';
import '../../app/persistence/settings.dart';
import '../board/tile_shadow.dart';
import '../themes/game_theme.dart';
import '../widgets/flat_button.dart';
import 'game_screen.dart';
import 'settings_screen.dart';
import 'stats_screen.dart';
import 'themes_screen.dart';

/// Title screen: logo, Play or Resume, best score, and links to the other
/// screens.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    required this.controller,
    required this.settings,
    this.feedback = const SilentFeedback(),
  });

  final GameController controller;
  final Settings settings;
  final GameFeedback feedback;

  void _openGame(BuildContext context, GameTheme theme, {bool fresh = false}) {
    if (fresh || controller.state.isOver) controller.newGame();
    Navigator.of(context).push(
      fadeRoute(
        GameScreen(
          controller: controller,
          theme: theme,
          feedback: feedback,
          symbols: settings.tileSymbols,
        ),
      ),
    );
  }

  void _open(BuildContext context, Widget screen) =>
      Navigator.of(context).push(fadeRoute(screen));

  @override
  Widget build(BuildContext context) {
    // The chosen theme applies to every screen opened from here.
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) =>
          _build(context, GameTheme.byId(settings.themeId)),
    );
  }

  Widget _build(BuildContext context, GameTheme theme) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: theme.brightness == Brightness.dark
          ? SystemUiOverlayStyle.light
          : SystemUiOverlayStyle.dark,
      child: Scaffold(
        backgroundColor: theme.background,
        body: SafeArea(
          child: ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              final resume = controller.hasGameInProgress;
              final best = controller.bestScore;
              return Column(
                children: [
                  const Spacer(flex: 3),
                  _Logo(theme: theme),
                  const Spacer(flex: 2),
                  if (best > 0) ...[
                    Text(
                      'BEST',
                      style: TextStyle(
                        color: theme.textMuted,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 2,
                      ),
                    ),
                    Text(
                      '$best',
                      key: const Key('homeBest'),
                      style: TextStyle(
                        fontFamily: 'JetBrainsMono',
                        color: theme.text,
                        fontSize: 32,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 28),
                  ],
                  FlatButton(
                    key: const Key('play'),
                    label: resume ? 'RESUME' : 'PLAY',
                    primary: true,
                    theme: theme,
                    onPressed: () => _openGame(context, theme),
                  ),
                  if (resume) ...[
                    const SizedBox(height: 4),
                    Text(
                      'Turn ${controller.state.turn} · ${controller.state.score} pts',
                      style: TextStyle(color: theme.textMuted, fontSize: 13),
                    ),
                    const SizedBox(height: 12),
                    FlatButton(
                      key: const Key('newGame'),
                      label: 'NEW GAME',
                      theme: theme,
                      onPressed: () => _openGame(context, theme, fresh: true),
                    ),
                  ],
                  const Spacer(flex: 3),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      _NavButton(
                        icon: Icons.bar_chart,
                        label: 'Stats',
                        theme: theme,
                        onTap: () => _open(
                          context,
                          StatsScreen(controller: controller, theme: theme),
                        ),
                      ),
                      const SizedBox(width: 24),
                      _NavButton(
                        icon: Icons.palette_outlined,
                        label: 'Themes',
                        theme: theme,
                        onTap: () =>
                            _open(context, ThemesScreen(settings: settings)),
                      ),
                      const SizedBox(width: 24),
                      _NavButton(
                        icon: Icons.tune,
                        label: 'Settings',
                        theme: theme,
                        onTap: () => _open(
                          context,
                          SettingsScreen(
                            controller: controller,
                            settings: settings,
                            theme: theme,
                            feedback: feedback,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

/// A small island of tiles above the name.
class _Logo extends StatelessWidget {
  const _Logo({required this.theme});

  final GameTheme theme;

  // Rows top to bottom; digits are colour indices, '.' is empty. The
  // colour-0 tiles form one island.
  static const _pattern = ['..1.', '.00.', '3022', '0012'];

  @override
  Widget build(BuildContext context) {
    const tile = 26.0;
    final title = TextStyle(
      fontFamily: 'JetBrainsMono',
      fontSize: 52,
      fontWeight: FontWeight.w800,
      height: 1,
      letterSpacing: 2,
      color: theme.text,
    );
    return Column(
      children: [
        SizedBox(
          width: tile * 4,
          height: tile * _pattern.length,
          child: CustomPaint(painter: _LogoPainter(theme, tile)),
        ),
        const SizedBox(height: 28),
        Text('POP', style: title.copyWith(color: theme.tileColors[0])),
        const SizedBox(height: 4),
        Text('STACK', style: title),
      ],
    );
  }
}

class _LogoPainter extends CustomPainter {
  _LogoPainter(this.theme, this.tile);
  final GameTheme theme;
  final double tile;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..isAntiAlias = false;
    TileShadow.drawFlat(
      canvas,
      Offset.zero & size,
      theme.tileShadow,
      TileShadow.offset(tile),
      [
        for (var r = 0; r < _Logo._pattern.length; r++)
          for (var c = 0; c < _Logo._pattern[r].length; c++)
            if (_Logo._pattern[r][c] != '.')
              (Rect.fromLTWH(c * tile, r * tile, tile, tile), 1.0),
      ],
    );
    for (var r = 0; r < _Logo._pattern.length; r++) {
      final row = _Logo._pattern[r];
      for (var c = 0; c < row.length; c++) {
        final i = int.tryParse(row[c]);
        if (i == null) continue;
        paint.color = theme.tileColors[i];
        canvas.drawRect(Rect.fromLTWH(c * tile, r * tile, tile, tile), paint);
      }
    }
  }

  @override
  bool shouldRepaint(_LogoPainter old) =>
      old.theme != theme || old.tile != tile;
}

class _NavButton extends StatelessWidget {
  const _NavButton({
    required this.icon,
    required this.label,
    required this.theme,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final GameTheme theme;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkResponse(
      onTap: onTap,
      radius: 40,
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: theme.text, size: 28),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                color: theme.textMuted,
                fontSize: 12,
                fontWeight: FontWeight.w600,
                letterSpacing: 1,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
