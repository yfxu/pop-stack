import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/persistence/settings.dart';
import '../themes/game_theme.dart';
import '../themes/mini_board.dart';
import '../widgets/flat_button.dart';

/// Pick a theme. Each card previews the theme on a mini board; the screen
/// itself switches the moment one is chosen.
class ThemesScreen extends StatelessWidget {
  const ThemesScreen({super.key, required this.settings});

  final Settings settings;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: settings,
      builder: (context, _) {
        final current = GameTheme.byId(settings.themeId);
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: current.brightness == Brightness.dark
              ? SystemUiOverlayStyle.light
              : SystemUiOverlayStyle.dark,
          child: Scaffold(
            backgroundColor: current.background,
            body: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  ScreenHeader(title: 'THEMES', theme: current),
                  Expanded(
                    child: CustomScrollView(
                      slivers: [
                        for (final tone in ThemeTone.values) ...[
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
                            sliver: SliverToBoxAdapter(
                              child: Text(
                                tone.name.toUpperCase(),
                                style: TextStyle(
                                  fontFamily: 'JetBrainsMono',
                                  color: current.textMuted,
                                  fontSize: 13,
                                  letterSpacing: 1.5,
                                ),
                              ),
                            ),
                          ),
                          SliverPadding(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                            sliver: SliverGrid.count(
                              crossAxisCount: 2,
                              mainAxisSpacing: 16,
                              crossAxisSpacing: 16,
                              childAspectRatio: 0.62,
                              children: [
                                for (final t in GameTheme.all)
                                  if (t.tone == tone)
                                    _ThemeCard(
                                      theme: t,
                                      selected: t.id == current.id,
                                      outline: current.text,
                                      symbols: settings.tileSymbols,
                                      onTap: () {
                                        HapticFeedback.selectionClick();
                                        settings.themeId = t.id;
                                      },
                                    ),
                              ],
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _ThemeCard extends StatelessWidget {
  const _ThemeCard({
    required this.theme,
    required this.selected,
    required this.outline,
    required this.symbols,
    required this.onTap,
  });

  final GameTheme theme;
  final bool selected;
  final Color outline;
  final bool symbols;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: '${theme.name} theme',
      child: GestureDetector(
        key: Key('theme-${theme.id}'),
        onTap: onTap,
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: theme.background,
            border: Border.all(
              color: selected ? outline : outline.withValues(alpha: 0.15),
              width: selected ? 3 : 1,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: MiniBoard(theme: theme, symbols: symbols),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        theme.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: theme.text,
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    if (selected)
                      Icon(Icons.check, size: 18, color: theme.text),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
